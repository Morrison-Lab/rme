# Causal Inference

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Estimating causal effects from regression models

Published

Last modified: 2027-01-02: 14:40:00 (UTC)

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

# Acknowledgements

This chapter is adapted from [\[1, Ch. 9\]](#ref-vittinghoff2e) and draws on the companion causal inference notes available at <https://d-morrison.github.io/cie/>.

See also Hernán and Robins [\[2\]](#ref-hernan2020causal) for a comprehensive treatment of causal inference from observational data.

# 1 Introduction

[Regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) describe statistical associations between variables. But in many research settings, the goal is not merely to describe associations but to estimate **causal effects**: what would happen if we intervened to change a variable?

“No causes in, no causes out.” [\[3\]](#ref-holland1986statistics)

A statistical model alone cannot tell us whether an observed association is causal or spurious. Causal inference requires additional assumptions — about the data-generating process — that must be justified using subject-matter knowledge.

The causal inference framework covered in this chapter is based on the **[potential outcomes](#def-potential-outcomes)** model [\[3\]](#ref-holland1986statistics), [\[4\]](#ref-rubin1974estimating). This framework provides:

- A precise language for defining causal effects
- Explicit assumptions required to identify causal effects from data
- Estimation methods that target specific [causal estimands](#sec-causal-estimands)

For more resources on causal inference, including additional courses and books, see <https://d-morrison.github.io/cie/>.

## 1.1 Descriptive versus causal questions

Before turning to causal questions, it helps to separate them from descriptive ones:

- A descriptive question asks how an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) varies among the people or animals that we [observe](https://morrison-lab.github.io/pds/random-variables.html#def-realization).
- A causal question asks what the outcome would be if we intervened to change a variable.

> **NOTE:**
>
> **Example 1.1 (Two questions about cows that eat grass)**
>
> Some cows in a herd eat grass all summer, and others eat hay. Let $X$ be a cow’s diet, and let $Y$ be its weight at the end of the summer.
>
> **Descriptive question.** How heavy will a cow be if it eats grass all summer? The answer is the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) of weight among the cows that eat grass:
>
> $${{\mathbb{p}\mathopen{}\left(Y= y \mid X= \text{grass}\right)\mathclose{}}}
> \tag{1.1}$$
>
> We can [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) this [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), because we can weigh the cows that eat grass.
>
> **Causal question.** How heavy would a cow be if we made it eat grass all summer? [Equation 1.1](#eq-descriptive-cow-weight) does not answer this question. We can weigh the cows that eat grass and the cows that eat hay, but we cannot see what the first group would have weighed on a diet of hay. They might not have weighed the same as the cows that we found eating hay:
>
> - The two groups might be of different breeds.
> - The way that each cow came to its diet might matter. Perhaps the bigger cows chased the smaller ones off the grass.

We can answer causal questions, but we generally need to answer the descriptive questions first. Descriptive questions do not require [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) that we *could* intervene on. They only require covariates that we can observe. The [potential outcomes](#def-potential-outcomes) framework of this chapter makes this distinction precise.

The same distinction arises with [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var), where the descriptive summary is often a [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD): the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of two groups who experience the outcome.

> **NOTE:**
>
> **Example 1.2 (A crude risk difference that reverses within age groups)** Consider a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of 1000 adults, with a binary [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ ($A= 1$ for treated), a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $Y$ ($Y= 1$ for death within a year), and a [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) $L$ ($L= 1$ for age 65 or older). Older adults are more likely to be treated, and older adults are also more likely to die, whether or not they are treated. [Table 1.1](#tbl-crude-vs-stratified-rd) has the numbers.
>
> > **NOTE:**
> >
> > | $L$ | treated | untreated | ${{\Pr\mathopen{}\left(Y= 1 \mid A= 1, L\right)\mathclose{}}}$ | ${{\Pr\mathopen{}\left(Y= 1 \mid A= 0, L\right)\mathclose{}}}$ |
> > |:--:|:--:|:--:|:--:|:--:|
> > | 0 (younger) | 100 | 500 | 0.05 | 0.10 |
> > | 1 (older) | 300 | 100 | 0.30 | 0.40 |
> >
> > Table 1.1: Numbers of treated and untreated adults in a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of 1000, and their [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of death within a year, by age group.
>
> Within each age group, the treated have less [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) than the untreated, as the age-specific [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) show:
>
> $$\begin{aligned}
> \operatorname{RD}_{L= 0}
> &\stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Y= 1 \mid A= 1, L= 0\right)\mathclose{}}} - {{\Pr\mathopen{}\left(Y= 1 \mid A= 0, L= 0\right)\mathclose{}}}
> \\ &\quad \text{(define)} \\
> &= 0.05 - 0.10
> \\ &\quad \text{(substitute)} \\
> &= -0.05
> \\ &\quad \text{(subtract)} \\
> \operatorname{RD}_{L= 1}
> &\stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Y= 1 \mid A= 1, L= 1\right)\mathclose{}}} - {{\Pr\mathopen{}\left(Y= 1 \mid A= 0, L= 1\right)\mathclose{}}}
> \\ &\quad \text{(define)} \\
> &= 0.30 - 0.40
> \\ &\quad \text{(substitute)} \\
> &= -0.10
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.2}$$
>
> Ignoring age, the risk in each [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) averages the age-specific risks in proportion to that group’s own age distribution:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y= 1 \mid A= 1\right)\mathclose{}}}
> &= \frac{100 \cdot 0.05 + 300 \cdot 0.30}{400}
> \\ &\quad \text{(average)} \\
> &= \frac{5 + 90}{400}
> \\ &\quad \text{(multiply)} \\
> &= \frac{95}{400}
> \\ &\quad \text{(add)} \\
> &= 0.2375
> \\ &\quad \text{(divide)} \\
> {{\Pr\mathopen{}\left(Y= 1 \mid A= 0\right)\mathclose{}}}
> &= \frac{500 \cdot 0.10 + 100 \cdot 0.40}{600}
> \\ &\quad \text{(average)} \\
> &= \frac{50 + 40}{600}
> \\ &\quad \text{(multiply)} \\
> &= \frac{90}{600}
> \\ &\quad \text{(add)} \\
> &= 0.15
> \\ &\quad \text{(divide)} \\
> \operatorname{RD}_{\text{crude}}
> &\stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(Y= 1 \mid A= 1\right)\mathclose{}}} - {{\Pr\mathopen{}\left(Y= 1 \mid A= 0\right)\mathclose{}}}
> \\ &\quad \text{(define)} \\
> &= 0.2375 - 0.15
> \\ &\quad \text{(substitute)} \\
> &= 0.0875
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{1.3}$$
>
> [Figure 1.1](#fig-crude-vs-stratified-rd) shows the reversal.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_levels <- c("Younger", "Older", "Everyone")
> > death_risks <- tibble::tribble(
> >   ~age,       ~group,      ~people, ~deaths,
> >   "Younger",  "Treated",   100,     5,
> >   "Younger",  "Untreated", 500,     50,
> >   "Older",    "Treated",   300,     90,
> >   "Older",    "Untreated", 100,     40,
> >   "Everyone", "Treated",   400,     95,
> >   "Everyone", "Untreated", 600,     90
> > ) |>
> >   dplyr::mutate(risk = deaths / people, age = factor(age, age_levels))
> > ggplot2::ggplot(death_risks) +
> >   ggplot2::aes(x = group, y = risk) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::geom_text(ggplot2::aes(label = risk), vjust = -0.4) +
> >   ggplot2::facet_wrap(ggplot2::vars(age)) +
> >   ggplot2::expand_limits(y = 0.45) +
> >   ggplot2::labs(x = "", y = "Risk of death within a year")
> > ```
> >
> > [![Bar chart of the risk of death for treated and untreated adults in three panels. The bar for the treated is lower among younger adults, 0.05 against 0.10, and among older adults, 0.30 against 0.40. For everyone together, the bar for the treated is higher, 0.2375 against 0.15.](causal-inference_files/figure-revealjs/crude-vs-stratified-rd-plot-1.png)](causal-inference_files/figure-revealjs/crude-vs-stratified-rd-plot-1.png "Figure 1.1: Risk of death by treatment in the population of Example 1.2. The treated have less risk within each age group and more risk when the two groups are combined.")
> >
> > Figure 1.1: [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of death by [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 1.2](#exm-crude-vs-stratified-rd). The treated have less risk within each age group and more risk when the two groups are combined.
>
> The crude risk difference of $+0.0875$ is a correct *descriptive* answer: in this population, treated adults really did die more often than untreated adults. It is a misleading answer to the *causal* question “would treating someone raise or lower their risk?”, because 75% of the treated group is older, compared with about 17% of the untreated group. If age were the only factor that influenced both who was treated and who died, the age-specific risk differences ($-0.05$ and $-0.10$) would compare like with like, and they say that treatment lowers risk. The rest of this chapter makes precise when a comparison of this kind has a causal interpretation.

## 1.2 Potential Outcomes

Causal inference is about estimating the effect of interventions — what would happen if we changed something? Statistical associations alone do not answer causal questions.

> **NOTE:**
>
> **Definition 1.1 (Potential outcomes (counterfactual outcomes))**
>
> For a binary treatment $A\in \{0, 1\}$, the **potential outcomes** for unit $i$ are:
>
> - $Y_i(1)$: the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) that unit $i$ would have if it received the treatment in the version that the study question specifies
> - $Y_i(0)$: the outcome that unit $i$ would have if it received the alternative to that treatment that the study question specifies
>
> These potential outcomes are also called **counterfactual outcomes**, because for each unit, at least one of them is counterfactual: it corresponds to a treatment that the unit did not receive.

> **NOTE:**
>
> **Definition 1.2 (Observed outcome)**
>
> The **observed outcome** $Y_i$ for unit $i$ is the value of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) that is recorded for that unit after it receives treatment $A_i$ [\[5\]](#ref-wiktionary_observed), [\[6\]](#ref-wiktionary_outcome).

> **NOTE:**
>
> *Remark 1.1* (Observed and potential outcomes: the consistency assumption). [Definition 1.2](#def-observed-outcome) does not say how the recorded value relates to the [potential outcomes](#def-potential-outcomes). That relationship is the **[consistency](#def-consistency)** assumption: the observed outcome under the observed treatment equals the potential outcome under that treatment.

> **NOTE:**
>
> **Definition 1.3 (Fundamental problem of causal inference)**
>
> The **fundamental problem of causal inference** is that at most one of a unit’s two [potential outcomes](#def-potential-outcomes) can be [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation): the one for the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that the unit received [\[2, p. 4\]](#ref-hernan2020causal), [\[3\]](#ref-holland1986statistics), [\[7\]](#ref-wikipedia_rubin_causal_model).

> **NOTE:**
>
> **Example 1.3 (The potential outcomes that HERS could not record)**
>
> In the Heart and Estrogen/progestin Replacement Study (HERS), each woman was assigned to hormone therapy or to placebo, and her low-density lipoprotein (LDL) cholesterol was measured one year later [\[8\]](#ref-HulleyStephen1998RToE). [Table 1.2](#tbl-fundamental-problem) shows six of the women. Each woman was assigned only one [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), so by the [fundamental problem of causal inference](#def-fundamental-problem), one of her two LDL values was not [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > not_observed <- "not observed"
> > hers_first_six <- rmb::hers |>
> >   haven::zap_labels() |>
> >   tibble::as_tibble() |>
> >   dplyr::filter(!is.na(LDL1)) |>
> >   dplyr::slice_head(n = 6) |>
> >   dplyr::mutate(
> >     woman = dplyr::row_number(),
> >     recorded = sprintf("%.0f", LDL1),
> >     ldl_ht = dplyr::if_else(HT == 1, recorded, not_observed),
> >     ldl_placebo = dplyr::if_else(HT == 0, recorded, not_observed),
> >     assigned = dplyr::if_else(HT == 1, "Hormone therapy", "Placebo")
> >   ) |>
> >   dplyr::select(woman, assigned, ldl_ht, ldl_placebo)
> >
> > column_titles <- c(
> >   "Woman",
> >   "Assigned treatment",
> >   "LDL with hormone therapy (mg/dL)",
> >   "LDL with placebo (mg/dL)"
> > )
> > hers_first_six |>
> >   knitr::kable(col.names = column_titles, align = "llrr")
> > ```
> >
> > | Woman | Assigned treatment | LDL with hormone therapy (mg/dL) | LDL with placebo (mg/dL) |
> > |:---|:---|---:|---:|
> > | 1 | Placebo | not observed | 138 |
> > | 2 | Placebo | not observed | 151 |
> > | 3 | Hormone therapy | 156 | not observed |
> > | 4 | Placebo | not observed | 123 |
> > | 5 | Placebo | not observed | 172 |
> > | 6 | Hormone therapy | 127 | not observed |
> >
> > Table 1.2: LDL cholesterol after one year with each [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), for the first six women in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) who have a year 1 value.

> **NOTE:**
>
> **Definition 1.4 (Individual causal effect)**
>
> The **individual causal effect** $\tau_i$ for unit $i$ is that unit’s [potential outcome](#def-potential-outcomes) with the treatment minus its potential outcome without the treatment:
>
> $$\tau_i \stackrel{\text{def}}{=}Y_i(1) - Y_i(0) \tag{1.4}$$

> **NOTE:**
>
> **Example 1.4 (Potential outcomes and observed outcomes in a toy sample)** Consider a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of three individuals being evaluated for a medication ($A\in \{0, 1\}$) where the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ is blood pressure reduction (mmHg). [Table 1.3](#tbl-potential-outcomes-toy) has both [potential outcomes](#def-potential-outcomes) and the [individual causal effect](#def-individual-causal-effect) for each person.
>
> > **NOTE:**
> >
> > | Unit $i$ | $Y_i(0)$ | $Y_i(1)$ | $\tau_i = Y_i(1) - Y_i(0)$ | [Observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $A_i$ | Observed $Y_i$ |
> > |:--:|:--:|:--:|:--:|:--:|:--:|
> > | 1 | 5 | 15 | +10 | 1 | 15 |
> > | 2 | 2 | 8 | +6 | 0 | 2 |
> > | 3 | 10 | 12 | +2 | 1 | 12 |
> >
> > Table 1.3: [Potential outcomes](#def-potential-outcomes), [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), and [observed outcome](#def-observed-outcome) for three hypothetical people. The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is the reduction in blood pressure (mmHg).
>
> Unit 1 took the medication ($A_1 = 1$), so we observe $Y_1(1) = 15$, while $Y_1(0) = 5$ is unobserved (counterfactual). Unit 2 did not ($A_2 = 0$), so we observe $Y_2(0) = 2$, while $Y_2(1) = 8$ is counterfactual. [Figure 1.2](#fig-potential-outcomes-toy) marks which one we observe. Because only one potential outcome is observed per unit, we cannot directly calculate $\tau_i$ for any individual in real data.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > toy_outcomes <- tibble::tribble(
> >   ~unit,    ~medication, ~reduction, ~status,
> >   "Unit 1", "No",        5,          "Counterfactual",
> >   "Unit 1", "Yes",       15,         "Observed",
> >   "Unit 2", "No",        2,          "Observed",
> >   "Unit 2", "Yes",       8,          "Counterfactual",
> >   "Unit 3", "No",        10,         "Counterfactual",
> >   "Unit 3", "Yes",       12,         "Observed"
> > )
> > status_shapes <- c(Counterfactual = 1, Observed = 16)
> > ggplot2::ggplot(toy_outcomes) +
> >   ggplot2::aes(x = reduction, y = unit) +
> >   ggplot2::geom_line(ggplot2::aes(group = unit), colour = "grey60") +
> >   ggplot2::geom_point(
> >     ggplot2::aes(shape = status, colour = medication),
> >     size = 3
> >   ) +
> >   ggplot2::scale_shape_manual(values = status_shapes) +
> >   ggplot2::scale_colour_viridis_d(end = 0.7) +
> >   ggplot2::labs(
> >     x = "Reduction in blood pressure (mmHg)",
> >     y = "",
> >     shape = "",
> >     colour = "Medication"
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two dots for each of three people, joined by a line. The dots are at 5 and 15 for unit 1, at 2 and 8 for unit 2, and at 10 and 12 for unit 3. The observed dot is the one with the medication for units 1 and 3 and the one without it for unit 2.](causal-inference_files/figure-revealjs/potential-outcomes-toy-plot-1.png)](causal-inference_files/figure-revealjs/potential-outcomes-toy-plot-1.png "Figure 1.2: The two potential outcomes of each person in Example 1.4. The length of each line is the size of the individual causal effect.")
> >
> > Figure 1.2: The two [potential outcomes](#def-potential-outcomes) of each person in [Example 1.4](#exm-potential-outcomes-toy). The length of each line is the size of the [individual causal effect](#def-individual-causal-effect).

> **NOTE:**
>
> **Definition 1.5 (Identified)**
>
> A causal quantity is **identified** under a set of assumptions if only one value of that quantity is compatible with both the assumptions and the [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[2, p. 29\]](#ref-hernan2020causal), [\[9\]](#ref-wikipedia_identifiability).

> **NOTE:**
>
> **Example 1.5 (One identified potential outcome in HERS)**
>
> Assume that the LDL recorded for each woman in [Table 1.2](#tbl-fundamental-problem) is her [potential outcome](#def-potential-outcomes) with the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that she was assigned. Woman 1 was assigned placebo, and her recorded LDL was 138 mg/dL.
>
> - Her LDL with placebo is [identified](#def-identified): only 138 mg/dL is compatible with her record.
> - Her LDL with hormone therapy is not identified: her record is compatible with 100 mg/dL, and it is also compatible with 150 mg/dL.

> **NOTE:**
>
> **Theorem 1.1 (A unit’s observed outcome is compatible with every individual causal effect)** Suppose that the only assumption about unit $i$ is that its [observed outcome](#def-observed-outcome) equals its [potential outcome](#def-potential-outcomes) under the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that it received. Suppose also that potential outcomes can be any [real numbers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers). Then for every real number $d$, the observed outcome of unit $i$ is compatible with an [individual causal effect](#def-individual-causal-effect) equal to $d$: $$\tau_i = d \tag{1.5}$$
>
> In particular, $\tau_i$ is not [identified](#def-identified) [\[2, p. 4\]](#ref-hernan2020causal).

> **NOTE:**
>
> *Proof*. Let $d$ be any [real number](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers). By the [fundamental problem of causal inference](#def-fundamental-problem), at most one [potential outcome](#def-potential-outcomes) of unit $i$ is [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).
>
> - **If unit** $i$ was [treated](https://morrison-lab.github.io/pds/distributions.html#def-exposure): the [observed outcome](#def-observed-outcome) is $Y_i(1) = Y_i$, and nothing restricts $Y_i(0)$. One possible value is $Y_i(0) = Y_i - d$, which gives:
>
>   $$\begin{aligned}
>   \tau_i
>   &= Y_i(1) - Y_i(0)
>   \\ &\quad \text{(individual causal effect)} \\
>   &= Y_i - Y_i(0)
>   \\ &\quad \text{(} Y_i(1) = Y_i \text{)} \\
>   &= Y_i - \mathopen{}\left(Y_i - d\right)\mathclose{} % <!-- check-macro-expansions: allow: the chosen potential outcome is a number minus d, not a deviation -->
>   \\ &\quad \text{(chosen value of } Y_i(0) \text{)} \\
>   &= Y_i - Y_i + d
>   \\ &\quad \text{(distribute the minus sign)} \\
>   &= d
>   \\ &\quad \text{(} Y_i - Y_i = 0 \text{)}
>   \end{aligned}
>   \tag{1.6}$$
>
> - **If unit** $i$ was not treated: the observed outcome is $Y_i(0) = Y_i$, and nothing restricts $Y_i(1)$. One possible value is $Y_i(1) = Y_i + d$, which gives:
>
>   $$\begin{aligned}
>   \tau_i
>   &= Y_i(1) - Y_i(0)
>   \\ &\quad \text{(individual causal effect)} \\
>   &= Y_i(1) - Y_i
>   \\ &\quad \text{(} Y_i(0) = Y_i \text{)} \\
>   &= \mathopen{}\left(Y_i + d\right)\mathclose{} - Y_i
>   \\ &\quad \text{(chosen value of } Y_i(1) \text{)} \\
>   &= d
>   \\ &\quad \text{(} Y_i - Y_i = 0 \text{)}
>   \end{aligned}
>   \tag{1.7}$$
>
> Whether or not unit $i$ was treated, its [observed outcome](#def-observed-outcome) is compatible with $\tau_i = d$. The number $d$ was arbitrary, so more than one value of $\tau_i$ is possible, and $\tau_i$ is not [identified](#def-identified).

> **NOTE:**
>
> **Example 1.6 (Three effects that fit the same recorded outcome)** Unit 1 in [Example 1.4](#exm-potential-outcomes-toy) received the medication, and the recorded blood pressure reduction was 15 mmHg. Outside a made-up [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), $Y_1(0)$ would be unknown, and only this relationship would be known: $$\tau_1 = 15 - Y_1(0) \tag{1.8}$$
>
> [Theorem 1.1](#thm-individual-effect-not-identified) says that the record then fits every [individual causal effect](#def-individual-causal-effect), such as these three:
>
> - If $Y_1(0) = 5$, then $\tau_1 = 10$ mmHg.
> - If $Y_1(0) = 15$, then $\tau_1 = 0$ mmHg.
> - If $Y_1(0) = 20$, then $\tau_1 = -5$ mmHg.
>
> [Figure 1.3](#fig-individual-effect-not-identified) shows these three effects among the others that fit the record.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > marked_values <- c(5, 15, 20)
> > unknown_limits <- c(0, 25)
> > effect_limits <- c(-10, 15)
> > unit_1_effects <- tibble::tibble(
> >   without_medication = marked_values,
> >   effect = 15 - without_medication
> > )
> >
> > ggplot2::ggplot(unit_1_effects) +
> >   ggplot2::aes(x = without_medication, y = effect) +
> >   ggplot2::geom_hline(yintercept = 0, linetype = "dashed") +
> >   ggplot2::geom_abline(intercept = 15, slope = -1) +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::coord_cartesian(xlim = unknown_limits, ylim = effect_limits) +
> >   ggplot2::labs(
> >     x = "Unknown reduction without medication (mmHg)",
> >     y = "Individual causal effect (mmHg)"
> >   )
> > ```
> >
> > [![Line graph of the individual causal effect of unit 1 against its unknown reduction without medication. The line falls from 15 to minus 10 as the unknown value goes from 0 to 25. Three dots mark effects of 10, 0 and minus 5.](causal-inference_files/figure-revealjs/individual-effect-not-identified-plot-1.png)](causal-inference_files/figure-revealjs/individual-effect-not-identified-plot-1.png "Figure 1.3: Individual causal effect of unit 1 in Example 1.4, for each possible value of its unknown blood pressure reduction without medication. The dots mark the three values in the text.")
> >
> > Figure 1.3: [Individual causal effect](#def-individual-causal-effect) of unit 1 in [Example 1.4](#exm-potential-outcomes-toy), for each possible value of its unknown blood pressure reduction without medication. The dots mark the three values in the text.

Counterparts in the lab’s other notes:

- [Potential outcomes](#def-potential-outcomes): [potential outcome in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-potential-outcome), [counterfactual outcome in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-counterfactual), and [counterfactual outcome in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-counterfactual-outcome). In cie, a [counterfactual outcome](#def-potential-outcomes) is only a potential outcome of an action that was not taken. Here, as in win, the two terms are synonyms. The definitions in cie cover any action, not only a binary treatment, and the one in win is for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) as well as a binary treatment.

- [Observed outcome](#def-observed-outcome): [factual outcome in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-factual-outcome). In cie, that term refers to the potential outcome of the action that was taken. Here, the observed outcome equals that potential outcome only under the [consistency](#def-consistency) assumption.

- [Fundamental problem of causal inference](#def-fundamental-problem): [fundamental problem of causal inference in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-fund-causal-problem).

- [Individual causal effect](#def-individual-causal-effect): [effect in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-effect) and [individual causal effect in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-individual-causal-effect). The definition in cie allows any two actions, and allows contrasts other than subtraction.

## 1.3 Causal Estimands

Since [individual causal effects](#def-individual-causal-effect) are not [identified](#def-identified), causal inference focuses on **population-level causal [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand)**: averages of [potential outcomes](#def-potential-outcomes) over a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population).

> **NOTE:**
>
> **Definition 1.6 (Average Treatment Effect (ATE))** The **Average Treatment Effect** $\operatorname{ATE}$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [individual causal effects](#def-individual-causal-effect) in the study [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [\[10\]](#ref-wikipedia_average_treatment_effect):
>
> $$\operatorname{ATE}\stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y(1) - Y(0)\right]\mathclose{}} \tag{1.9}$$

> **NOTE:**
>
> *Remark 1.2* (Interpretation of the ATE). The ATE represents the average causal effect of treatment compared with control, averaged over all units in the population (both those who would and would not actually receive treatment).

> **NOTE:**
>
> **Definition 1.7 (Average Treatment Effect on the Treated (ATT))**
>
> The **Average Treatment Effect on the Treated** $\operatorname{ATT}$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [individual causal effects](#def-individual-causal-effect) among the units that received the treatment, $A= 1$:
>
> $$\operatorname{ATT}\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid A= 1\right]\mathclose{}}} \tag{1.10}$$

> **NOTE:**
>
> *Remark 1.3* (Interpretation of the ATT). The ATT answers the question: “On average, how much did treatment help the people who received it?”

> **NOTE:**
>
> **Definition 1.8 (Average Treatment Effect on the Untreated (ATU))**
>
> The **Average Treatment Effect on the Untreated** $\operatorname{ATU}$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [individual causal effects](#def-individual-causal-effect) among the units that did not receive the treatment, $A= 0$:
>
> $$\operatorname{ATU}\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid A= 0\right]\mathclose{}}} \tag{1.11}$$

> **NOTE:**
>
> *Remark 1.4* (Interpretation of the ATU). The ATU answers the question: “On average, how much would treatment have helped the people who did not receive it?”

> **NOTE:**
>
> **Example 1.7 (Calculating population-level causal estimands in a toy population)** Revisiting the three-unit population from [Example 1.4](#exm-potential-outcomes-toy):
>
> - Individual 1 ($A_1 = 1$): $Y_1(0) = 5$, $Y_1(1) = 15$, $\tau_1 = +10$.
> - Individual 2 ($A_2 = 0$): $Y_2(0) = 2$, $Y_2(1) = 8$, $\tau_2 = +6$.
> - Individual 3 ($A_3 = 1$): $Y_3(0) = 10$, $Y_3(1) = 12$, $\tau_3 = +2$.
>
> We calculate the population-level estimands across all three units:
>
> 1.  **ATE**: $\frac{\tau_1 + \tau_2 + \tau_3}{3} = \frac{10 + 6 + 2}{3} = +6.0$.
> 2.  **ATT**: Average over treated units ($i = 1, 3$): $\frac{\tau_1 + \tau_3}{2} = \frac{10 + 2}{2} = +6.0$.
> 3.  **ATU**: Average over untreated units ($i = 2$): $\frac{\tau_2}{1} = +6.0$.
>
> In this toy population, treatment effect heterogeneity exists ($\tau_i$ varies across units), but because average gains happen to balance across treatment groups, ATE = ATT = ATU.

> **NOTE:**
>
> **Theorem 1.2 (An average effect is a difference of two mean potential outcomes)** Let $B$ be a group of units with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(B\right)\mathclose{}} > 0$ in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). If the [potential outcomes](#def-potential-outcomes) have [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${{\mathbb{E}\mathopen{}\left[Y(1) \mid B\right]\mathclose{}}}$ and ${{\mathbb{E}\mathopen{}\left[Y(0) \mid B\right]\mathclose{}}}$ in that group, then the [individual causal effects](#def-individual-causal-effect) in the group have the mean ${{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid B\right]\mathclose{}}}$, which is the first of those two means minus the second:
>
> $${{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid B\right]\mathclose{}}}
> = {{\mathbb{E}\mathopen{}\left[Y(1) \mid B\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y(0) \mid B\right]\mathclose{}}}
> \tag{1.12}$$
>
> The group $B$ is everyone for the [ATE](#def-ate), the treated units for the [ATT](#def-att), and the untreated units for the [ATU](#def-atu).

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid B\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[Y(1) + (-1) \cdot Y(0) \mid B\right]\mathclose{}}}
> \\ &\quad \text{(rewriting the subtraction)}
> \\ &= {{\mathbb{E}\mathopen{}\left[Y(1) \mid B\right]\mathclose{}}} + (-1) \cdot {{\mathbb{E}\mathopen{}\left[Y(0) \mid B\right]\mathclose{}}}
> \\ &\quad \text{(linearity of conditional expectation)}
> \\ &= {{\mathbb{E}\mathopen{}\left[Y(1) \mid B\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y(0) \mid B\right]\mathclose{}}}
> \\ &\quad \text{(multiplication by } -1 \text{)}
> \end{aligned}
> \tag{1.13}$$
>
> The second step is the [linearity of conditional expectation](https://morrison-lab.github.io/pds/conditional-expectation.html#thm-cond-linearity).

> **NOTE:**
>
> **Example 1.8 (The ATT of the toy population from two means)**
>
> In [Example 1.7](#exm-causal-estimands-toy), individuals 1 and 3 received the treatment. Their [potential outcomes](#def-potential-outcomes) with the treatment average $(15 + 12) / 2 = 13.5$ mmHg, and those without it average $(5 + 10) / 2 = 7.5$ mmHg. By [Theorem 1.2](#thm-average-effect-difference), the [ATT](#def-att) is $13.5 - 7.5 = 6$ mmHg, which is also the mean of their two [individual causal effects](#def-individual-causal-effect), $(10 + 2) / 2$.

> **NOTE:**
>
> **Theorem 1.3 (The ATE is a weighted average of the ATT and the ATU)** If the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of treatment ${\mathbb{P}\mathopen{}\left(A= 1\right)\mathclose{}}$ is strictly between 0 and 1, then the [ATE](#def-ate) is the average of the [ATT](#def-att) and the [ATU](#def-atu), weighted by the shares of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) that are treated and untreated: $$\operatorname{ATE}= {\mathbb{P}\mathopen{}\left(A= 1\right)\mathclose{}} \cdot \operatorname{ATT}+ {\mathbb{P}\mathopen{}\left(A= 0\right)\mathclose{}} \cdot \operatorname{ATU} \tag{1.14}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \operatorname{ATE}
> &\stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y(1) - Y(0)\right]\mathclose{}}
> \\ &\quad \text{(definition of ATE)} \\
> &= {\mathbb{P}\mathopen{}\left(A= 1\right)\mathclose{}} \cdot {{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid A= 1\right]\mathclose{}}}
> \\&\quad + {\mathbb{P}\mathopen{}\left(A= 0\right)\mathclose{}} \cdot {{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid A= 0\right]\mathclose{}}}
> \\ &\quad \text{(law of total expectation over } A\text{)} \\
> &= {\mathbb{P}\mathopen{}\left(A= 1\right)\mathclose{}} \cdot \operatorname{ATT}+ {\mathbb{P}\mathopen{}\left(A= 0\right)\mathclose{}} \cdot \operatorname{ATU}
> \\ &\quad \text{(definitions of ATT and ATU)}
> \end{aligned}
> \tag{1.15}$$

> **NOTE:**
>
> **Example 1.9 (A treatment given mostly to those it helps most)** Suppose that a medication reduces blood pressure more in severe than in mild hypertension, and that doctors prescribe it more often to patients with severe hypertension. Suppose also that among patients with the same severity, the average effect is the same for the treated and the untreated:
>
> Show R code
>
> ``` downlit
> estimand_groups <- tibble::tribble(
>   ~severity, ~people, ~treated, ~effect,
>   "Mild",    600,     120,      4,
>   "Severe",  400,     280,      12
> ) |>
>   dplyr::mutate(untreated = people - treated)
>
> knitr::kable(
>   estimand_groups[c("severity", "treated", "untreated", "effect")],
>   col.names = c(
>     "Hypertension",
>     "Treated patients",
>     "Untreated patients",
>     "Average effect (mmHg)"
>   )
> )
> ```
>
> | Hypertension | Treated patients | Untreated patients | Average effect (mmHg) |
> |:-------------|-----------------:|-------------------:|----------------------:|
> | Mild         |              120 |                480 |                     4 |
> | Severe       |              280 |                120 |                    12 |
>
> Show R code
>
> ``` downlit
> estimand_ate <- with(estimand_groups, weighted.mean(effect, people))
> estimand_att <- with(estimand_groups, weighted.mean(effect, treated))
> estimand_atu <- with(estimand_groups, weighted.mean(effect, untreated))
> share_treated <- with(estimand_groups, sum(treated) / sum(people))
> ```
>
> Each causal [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) is a different [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the two effects, as [Figure 1.4](#fig-estimands-differ) shows:
>
> - The [ATE](#def-ate) is over all patients: $(600 \cdot 4 + 400 \cdot 12) / 1000 = 7.2$ mmHg.
> - The [ATT](#def-att) is over the treated patients: $(120 \cdot 4 + 280 \cdot 12) / 400 = 9.6$ mmHg.
> - The [ATU](#def-atu) is over the untreated patients: $(480 \cdot 4 + 120 \cdot 12) / 600 = 5.6$ mmHg.
>
> The three differ because severity affects both who is treated and how much the treatment helps. As [Theorem 1.3](#thm-ate-weighted) says, $0.4 \cdot 9.6 + 0.6 \cdot 5.6 = 7.2$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > estimand_values <- data.frame(
> >   estimand = factor(
> >     c("ATU (untreated)", "ATE (everyone)", "ATT (treated)"),
> >     levels = c("ATU (untreated)", "ATE (everyone)", "ATT (treated)")
> >   ),
> >   value = c(estimand_atu, estimand_ate, estimand_att)
> > )
> >
> > ggplot2::ggplot(estimand_values) +
> >   ggplot2::aes(x = value, y = estimand) +
> >   ggplot2::geom_vline(
> >     xintercept = estimand_groups$effect,
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::labs(x = "Average effect (mmHg)", y = NULL)
> > ```
> >
> > [![Dot plot of three average effects between dashed lines at 4 mmHg for mild and 12 mmHg for severe hypertension. The effect on the untreated is 5.6, the effect on everyone is 7.2, and the effect on the treated is 9.6 mmHg.](causal-inference_files/figure-revealjs/estimands-differ-plot-1.png)](causal-inference_files/figure-revealjs/estimands-differ-plot-1.png "Figure 1.4: Average effect of the medication in three groups of patients, in Example 1.9. Dashed lines mark the effects in mild (4 mmHg) and severe (12 mmHg) hypertension.")
> >
> > Figure 1.4: Average effect of the medication in three groups of patients, in [Example 1.9](#exm-estimands-differ). Dashed lines mark the effects in mild (4 mmHg) and severe (12 mmHg) hypertension.

> **NOTE:**
>
> **Theorem 1.4 (The ATE, ATT, and ATU are equal when treatment is independent of the potential outcomes)** If the treatment is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [potential outcomes](#def-potential-outcomes), $A\perp\!\!\!\perp(Y(0), Y(1))$, and the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of treatment ${\mathbb{P}\mathopen{}\left(A= 1\right)\mathclose{}}$ is strictly between 0 and 1, then the [ATE](#def-ate), the [ATT](#def-att), and the [ATU](#def-atu) are equal:
>
> $$\begin{aligned}
> \operatorname{ATE}&= \operatorname{ATT}\\
> \operatorname{ATT}&= \operatorname{ATU}
> \end{aligned}
> \tag{1.16}$$

> **NOTE:**
>
> *Proof*. For the [ATT](#def-att): $$\begin{aligned}
> \operatorname{ATT}
> &\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid A= 1\right]\mathclose{}}}
> \\ &\quad \text{(definition of ATT)} \\
> &= {\mathbb{E}\mathopen{}\left[Y(1) - Y(0)\right]\mathclose{}}
> \\ &\quad \text{(} A\perp\!\!\!\perp(Y(0), Y(1)) \text{, so } A\perp\!\!\!\perp Y(1) - Y(0) \text{)} \\
> &= \operatorname{ATE}
> \\ &\quad \text{(definition of ATE)}
> \end{aligned}
> \tag{1.17}$$
>
> For the [ATU](#def-atu): $$\begin{aligned}
> \operatorname{ATU}
> &\stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y(1) - Y(0) \mid A= 0\right]\mathclose{}}}
> \\ &\quad \text{(definition of ATU)} \\
> &= {\mathbb{E}\mathopen{}\left[Y(1) - Y(0)\right]\mathclose{}}
> \\ &\quad \text{(} A\perp\!\!\!\perp(Y(0), Y(1)) \text{, so } A\perp\!\!\!\perp Y(1) - Y(0) \text{)} \\
> &= \operatorname{ATE}
> \\ &\quad \text{(definition of ATE)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Example 1.10 (The same patients, with treatment chosen by lottery)** Suppose instead that half of the patients with each severity in [Example 1.9](#exm-estimands-differ) get the medication, and that a lottery picks them. Every patient has the same chance of treatment, so the treatment is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [potential outcomes](#def-potential-outcomes), and [Theorem 1.4](#thm-estimands-equal) says that the [ATE](#def-ate), [ATT](#def-att), and [ATU](#def-atu) are equal.
>
> The ATE, ATT, and ATU agree. The treated and the untreated each have 300 patients with mild hypertension and 200 with severe hypertension, so the average effect in both groups is the ATE: $(300 \cdot 4 + 200 \cdot 12) / 500 = 7.2$ mmHg.

[Theorem 1.4](#thm-estimands-equal) applies to a perfectly conducted [randomized trial](#sec-causal-rct). In observational studies, the [ATE](#def-ate), [ATT](#def-att), and [ATU](#def-atu) can differ, as [Example 1.9](#exm-estimands-differ) shows. The choice of estimand depends on the research question.

Counterparts in the lab’s other notes:

- [Average Treatment Effect](#def-ate): [average causal effect in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-ace), which compares any two exposure levels, and [average causal effect in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-average-causal-effect).

- [Average Treatment Effect on the Treated](#def-att): [average treatment effect on the treated in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-att) and [causal effect in the treated in win](https://morrison-lab.github.io/win/chapters/04-effect-modification.html#def-effect-in-treated), which is for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) and also gives the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR).

- [Average Treatment Effect on the Untreated](#def-atu): [average treatment effect on the untreated in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-atu) and [causal effect in the untreated in win](https://morrison-lab.github.io/win/chapters/04-effect-modification.html#def-effect-in-treated), which is for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) and also gives the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR).

## 1.4 Effect Measure Modification

A treatment can have a larger effect in some groups of people than in others. Whether it does depends on how we compare the groups.

The examples in this section compare observed [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi). Such comparisons [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) causal effects only under the [assumptions](#sec-causal-assumptions) that this chapter covers next.

> **NOTE:**
>
> **Definition 1.9 (Effect measure modification, effect modification)**
>
> Let $A$ be a binary treatment, $Y$ an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and $Z$ a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors). Choose an effect measure, such as the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) or the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR). Let $\theta(z)$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) its value when it compares $A = 1$ with $A = 0$ among people with $Z = z$.
>
> **Effect measure modification**, also called **effect modification**, by $Z$ is present when two values $z$ and $z'$ of the covariate have different values of $\theta$ [\[11\]](#ref-wiktionary_effect), [\[12\]](#ref-wiktionary_measure), [\[13\]](#ref-wiktionary_modification):
>
> $$\theta(z) \ne \theta(z')
> \tag{1.19}$$

Counterparts in the lab’s other notes: [effect modifier in win](https://morrison-lab.github.io/win/chapters/04-effect-modification.html#def-effect-modification), [additive effect modification in cie](https://morrison-lab.github.io/cie/effect-modification.html#def-additive-effect-modification), and [multiplicative effect modification in cie](https://morrison-lab.github.io/cie/effect-modification.html#def-multiplicative-effect-modification). All three compare average causal effects instead of [observed outcomes](#def-observed-outcome).

> **NOTE:**
>
> **Example 1.11 (Smoking, age, and coronary heart disease)** Investigators in the Western Collaborative Group Study (WCGS) followed middle-aged men for coronary heart disease (CHD) [\[14\]](#ref-rosenman1975coronary). We compare smokers with nonsmokers in two age groups:
>
> Show R code
>
> ``` downlit
> here::here() |>
>   fs::path("Data/wcgs.rda") |>
>   load()
> emm_wcgs <- wcgs |>
>   dplyr::mutate(
>     chd = as.numeric(chd69 == "Yes"),
>     age_group = ifelse(age < 45, "Under 45", "45 or older") |>
>       factor(levels = c("Under 45", "45 or older")),
>     smoker = ifelse(smoke == "Yes", "Smokers", "Nonsmokers")
>   )
> emm_risks <- emm_wcgs |>
>   dplyr::summarize(risk = mean(chd), .by = c(age_group, smoker)) |>
>   tidyr::pivot_wider(names_from = smoker, values_from = risk) |>
>   dplyr::arrange(age_group) |>
>   dplyr::mutate(
>     rr = Smokers / Nonsmokers,
>     dplyr::across(c(Smokers, Nonsmokers), \(x) round(x, 3)),
>     rd = Smokers - Nonsmokers
>   )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > emm_risks |>
> >   dplyr::select(age_group, Smokers, Nonsmokers, rd, rr) |>
> >   dplyr::mutate(rr = sprintf("%.2f", rr)) |>
> >   knitr::kable(
> >     col.names = c(
> >       "Age", "Smokers", "Nonsmokers", "Risk difference", "Risk ratio"
> >     ),
> >     align = "lrrrr"
> >   )
> > ```
> >
> > | Age         | Smokers | Nonsmokers | Risk difference | Risk ratio |
> > |:------------|--------:|-----------:|----------------:|-----------:|
> > | Under 45    |   0.068 |      0.036 |           0.032 |       1.88 |
> > | 45 or older |   0.137 |      0.080 |           0.057 |       1.72 |
> >
> > Table 1.4: [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of CHD by age and smoking in the WCGS.
>
> The [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) for smoking is 0.032 in the younger men and 0.057 in the older men, so age modifies the risk difference in this [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample). Age also modifies the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR), but in the opposite direction: the risk ratio is 1.88 in the younger men and 1.72 in the older men.

> **NOTE:**
>
> *Remark 1.5* (Effect modification, interaction, and interaction terms).
>
> A claim such as “age modifies the effect of smoking” is incomplete until it names the effect measure. In [Example 1.11](#exm-emm-wcgs), smoking adds more [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in the older men, yet it multiplies their risk by less.
>
> Knol and VanderWeele [\[15\]](#ref-knol2012recommendations) separate two questions. *[Effect modification](#def-effect-measure-modification)* asks how the causal effect of one exposure varies across strata of another factor. *[Interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction)* asks about the causal effect of intervening on two exposures. For either question, they recommend reporting both additive comparisons, such as [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD), and multiplicative comparisons, such as [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR).
>
> Neither question is the same as asking for an [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term), which is a product of [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) in a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

> **NOTE:**
>
> **Exercise 1.1 (A constant risk ratio)** A treatment doubles the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) in two groups, so its [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 2 in both. The untreated risks are 0.1 in the first group and 0.2 in the second group.
>
> Find the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) in each group.

> **NOTE:**
>
> *Solution 1.1* (A constant risk ratio). Doubling the untreated [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) gives treated risks of $2 \cdot 0.1 = 0.2$ in the first group and $2 \cdot 0.2 = 0.4$ in the second group. The [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) are:
>
> - $0.2 - 0.1 = 0.1$ in the first group
> - $0.4 - 0.2 = 0.2$ in the second group
>
> The groups have the same [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) but different risk differences, so the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that defines them modifies the risk difference only.

> **NOTE:**
>
> **Theorem 1.5 (A constant nonzero risk difference implies that the risk ratio varies with the baseline risk)** Let $\pi(a, z)$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) among people with $A = a$ and $Z = z$. Suppose that the untreated risks $\pi(0, z)$ and $\pi(0, z')$ are positive and different, and that both groups have the same nonzero [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) $d$. Then the two groups have different [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR):
>
> $$\frac{\pi(1, z)}{\pi(0, z)} \ne \frac{\pi(1, z')}{\pi(0, z')}
> \tag{1.20}$$

> **NOTE:**
>
> *Proof*. For either group,
>
> $$\begin{aligned}
> \frac{\pi(1, z)}{\pi(0, z)}
> &= \frac{\pi(0, z) + d}{\pi(0, z)}
> \\ &\quad \text{(definition of } d \text{)}
> \\
> &= \frac{\pi(0, z)}{\pi(0, z)} + \frac{d}{\pi(0, z)}
> \\ &\quad \text{(split the fraction)}
> \\
> &= 1 + \frac{d}{\pi(0, z)}
> \\ &\quad \text{(divide } \pi(0, z) \text{ by itself)}
> \end{aligned}
> \tag{1.21}$$
>
> Subtracting one [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) from the other gives:
>
> $$\begin{aligned}
> \frac{\pi(1, z)}{\pi(0, z)} - \frac{\pi(1, z')}{\pi(0, z')}
> &= \mathopen{}\left(1 + \frac{d}{\pi(0, z)}\right)\mathclose{} - \mathopen{}\left(1 + \frac{d}{\pi(0, z')}\right)\mathclose{}
> \\ &\quad \text{(substitute)}
> \\
> &= 1 + \frac{d}{\pi(0, z)} - 1 - \frac{d}{\pi(0, z')}
> \\ &\quad \text{(distribute the minus sign)}
> \\
> &= \frac{d}{\pi(0, z)} - \frac{d}{\pi(0, z')}
> \\ &\quad \text{(} 1 - 1 = 0 \text{)}
> \\
> &= d \cdot \mathopen{}\left(\frac{1}{\pi(0, z)} - \frac{1}{\pi(0, z')}\right)\mathclose{}
> \\ &\quad \text{(factor out } d \text{)}
> \end{aligned}
> \tag{1.22}$$
>
> The first factor is not 0 by assumption. The second factor is not 0, because the untreated [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) differ. So the product is not 0, and the risk ratios differ.

> **NOTE:**
>
> **Example 1.12 (The same added risk in two groups)** Suppose that a treatment adds 0.05 to the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in two groups, whose untreated risks are 0.05 and 0.20. The [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) that defines the groups does not modify the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD). By [Theorem 1.5](#thm-emm-scale), it does modify the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR):
>
> - $0.1 / 0.05 = 2$ in the low-risk group
> - $0.25 / 0.20 = 1.25$ in the high-risk group

> **NOTE:**
>
> **Example 1.13 (A logistic model without an interaction term)** We fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for CHD in the WCGS, with smoking and age as [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) and no [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term):
>
> Show R code
>
> ``` downlit
> emm_fit <- glm(chd ~ smoker + age, data = emm_wcgs, family = binomial)
> stopifnot(emm_fit$converged)
> emm_grid <- expand.grid(
>   smoker = c("Nonsmokers", "Smokers"),
>   age = 39:59
> )
> emm_grid$risk <- predict(emm_fit, emm_grid, type = "response")
>
> # 95% limits: computed on the log-odds scale, then converted to risks
> emm_link <- predict(emm_fit, emm_grid, type = "link", se.fit = TRUE)
> emm_margin <- qnorm(0.975) * emm_link$se.fit
> emm_grid$lower <- plogis(emm_link$fit - emm_margin)
> emm_grid$upper <- plogis(emm_link$fit + emm_margin)
> ```
>
> In this model, smoking multiplies the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of CHD by the same [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) factor at every age, 1.89. So age does not modify the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR). The [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) behave differently. Between ages 39 and 59, the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) rises from 0.027 to 0.091, and the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) falls from 1.84 to 1.69. [Figure 1.5](#fig-emm-logistic) shows the widening gap.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(emm_grid) +
> >   ggplot2::aes(x = age, y = risk, color = smoker) +
> >   ggplot2::geom_ribbon(
> >     ggplot2::aes(ymin = lower, ymax = upper, fill = smoker),
> >     alpha = 0.2,
> >     color = NA
> >   ) +
> >   ggplot2::geom_line(linewidth = 1) +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Age (years)", y = "Fitted risk of CHD",
> >     color = "", fill = ""
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Fitted risk of coronary heart disease against age, from 39 to 59 years. Both curves rise with age, and the curve for smokers rises faster: the gap between the curves is about 0.03 at age 39 and about 0.09 at age 59. Each curve has a shaded confidence band that widens with age.](causal-inference_files/figure-revealjs/emm-logistic-plot-1.png)](causal-inference_files/figure-revealjs/emm-logistic-plot-1.png "Figure 1.5: The fitted risks for smokers and nonsmokers move apart as age increases, although the logistic model has no interaction term. The shaded regions are pointwise 95% confidence bands.")
> >
> > Figure 1.5: The [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) for smokers and nonsmokers move apart as age increases, although the [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) has no [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term). The shaded regions are [pointwise 95% confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

## 1.5 Confounding

> **NOTE:**
>
> **Definition 1.10 (Confounder)**
>
> A **confounder** of the relationship between a [treatment or other exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ and an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ is a variable that is a common cause of both $A$ and $Y$ [\[2, Sec. 7.1\]](#ref-hernan2020causal), [\[16\]](#ref-wiktionary_confounder).

Counterparts in the lab’s other notes: [confounder in cie](https://morrison-lab.github.io/cie/confounding.html#def-confounder), which has the same meaning, and [confounder in win](https://morrison-lab.github.io/win/chapters/07-confounding.html#def-confounder-ch7), which does not. In win, a variable is a [confounder](#def-confounder) if treated and untreated people are [exchangeable](#def-exchangeability) given that variable but not without it. A variable that is not a common cause can meet that definition, for example one that lies between the common cause and the treatment. A common cause can also fail it, for example when another common cause is left out.

> **NOTE:**
>
> **Definition 1.11 (Confounding)**
>
> **Confounding** happens when the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ have a common cause [\[2, Sec. 7.1\]](#ref-hernan2020causal), [\[17\]](#ref-wiktionary_confounding). This common cause is called a [confounder](#def-confounder).

Counterparts in the lab’s other notes: [confounding in win](https://morrison-lab.github.io/win/chapters/07-confounding.html#def-confounding), which also names the [systematic bias](https://morrison-lab.github.io/win/chapters/06-graphical-representation.html#def-systematic-bias) that this structure produces.

> **NOTE:**
>
> *Remark 1.6* (Confounding in the potential outcomes framework). In the [potential outcomes](#def-potential-outcomes) framework, confounding means that treatment assignment is not [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of potential outcomes: $$A \not\perp\!\!\!\perp (Y(0), Y(1))$$
>
> As a result, the observed association between $A$ and $Y$ does not equal the causal effect of $A$ on $Y$.

> **NOTE:**
>
> **Example 1.14 (Confounding of coffee and lung cancer by smoking)** Consider a hypothetical cohort of 1000 adults, with coffee drinking $A$ ($A= 1$ for daily coffee), lung cancer $Y$ ($Y= 1$ for diagnosis during [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up)), and smoking $L$ ($L= 1$ for smokers). Suppose coffee has **no** effect on lung cancer, so that $Y_i(1) = Y_i(0)$ for every individual $i$, but smokers are both more likely to drink coffee and more likely to develop lung cancer. [Table 1.5](#tbl-confounding-coffee) has the numbers.
>
> > **NOTE:**
> >
> > | $L$ | coffee | no coffee | ${{\Pr\mathopen{}\left(Y= 1 \mid A= 1, L\right)\mathclose{}}}$ | ${{\Pr\mathopen{}\left(Y= 1 \mid A= 0, L\right)\mathclose{}}}$ |
> > |:--:|:--:|:--:|:--:|:--:|
> > | 0 (nonsmokers) | 200 | 500 | 0.01 | 0.01 |
> > | 1 (smokers) | 200 | 100 | 0.10 | 0.10 |
> >
> > Table 1.5: Numbers of coffee drinkers and non-drinkers in a hypothetical cohort of 1000 adults, and their [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of lung cancer, by smoking status.
>
> Within each smoking stratum, the risk difference is $0$, matching the true (null) causal effect. Ignoring smoking:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y= 1 \mid A= 1\right)\mathclose{}}}
> &= \frac{200 \cdot 0.01 + 200 \cdot 0.10}{400}
> && \text{(average)} \\
> &= \frac{2 + 20}{400}
> && \text{(multiply)} \\
> &= \frac{22}{400}
> && \text{(add)} \\
> &= 0.055
> && \text{(divide)} \\
> {{\Pr\mathopen{}\left(Y= 1 \mid A= 0\right)\mathclose{}}}
> &= \frac{500 \cdot 0.01 + 100 \cdot 0.10}{600}
> && \text{(average)} \\
> &= \frac{5 + 10}{600}
> && \text{(multiply)} \\
> &= \frac{15}{600}
> && \text{(add)} \\
> &= 0.025
> && \text{(divide)}
> \end{aligned}
> \tag{1.23}$$
>
> So the crude risk difference is:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y= 1 \mid A= 1\right)\mathclose{}}} - {{\Pr\mathopen{}\left(Y= 1 \mid A= 0\right)\mathclose{}}}
> &= 0.055 - 0.025
> && \text{(substitute)} \\
> &= 0.03
> && \text{(subtract)}
> \end{aligned}
> \tag{1.24}$$
>
> The crude risk difference of $0.03$ suggests that coffee is harmful, even though coffee has no effect in this cohort. Coffee changes nobody’s [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) here, so the crude [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) are also the [mean potential outcomes](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) under no coffee in each group: ${{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 1\right]\mathclose{}}} = 0.055$ and ${{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 0\right]\mathclose{}}} = 0.025$. So $A\not\perp\!\!\!\perp Y(0)$, which is the dependence described in [Remark 1.6](#rem-confounding-potential-outcomes). Smoking $L$ is a [confounder](#def-confounder): it is a common cause of $A$ and $Y$.
>
> [Figure 1.6](#fig-confounding-coffee) shows the risks within each smoking group and for everyone together.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > coffee_risks <- tibble::tribble(
> >   ~group,       ~coffee,     ~people, ~cases,
> >   "Nonsmokers", "Coffee",    200,     2,
> >   "Nonsmokers", "No coffee", 500,     5,
> >   "Smokers",    "Coffee",    200,     20,
> >   "Smokers",    "No coffee", 100,     10,
> >   "Everyone",   "Coffee",    400,     22,
> >   "Everyone",   "No coffee", 600,     15
> > ) |>
> >   dplyr::mutate(
> >     risk = cases / people,
> >     group = factor(group, c("Nonsmokers", "Smokers", "Everyone"))
> >   )
> > ggplot2::ggplot(coffee_risks) +
> >   ggplot2::aes(x = coffee, y = risk) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::geom_text(ggplot2::aes(label = risk), vjust = -0.4) +
> >   ggplot2::facet_wrap(ggplot2::vars(group)) +
> >   ggplot2::expand_limits(y = 0.11) +
> >   ggplot2::labs(x = NULL, y = "Risk of lung cancer")
> > ```
> >
> > [![Bar chart of lung cancer risk for coffee drinkers and non-drinkers in three panels. The two bars are equal among nonsmokers, at 0.01, and among smokers, at 0.10. For everyone together, the bar for coffee drinkers is 0.055 and the bar for non-drinkers is 0.025.](causal-inference_files/figure-revealjs/confounding-coffee-plot-1.png)](causal-inference_files/figure-revealjs/confounding-coffee-plot-1.png "Figure 1.6: Risk of lung cancer by coffee drinking in the cohort of Example 1.14. Coffee drinkers and non-drinkers have the same risk within each smoking group, but not when the two groups are combined.")
> >
> > Figure 1.6: [Risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of lung cancer by coffee drinking in the cohort of [Example 1.14](#exm-confounding-coffee). Coffee drinkers and non-drinkers have the same risk within each smoking group, but not when the two groups are combined.

# 2 Causal Assumptions

Three key assumptions together let us identify causal effects from [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) by adjusting for measured [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) [\[2, p. 28\]](#ref-hernan2020causal): [consistency](#def-consistency), [exchangeability](#def-exchangeability), and [positivity](#def-positivity). They are [sufficient](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-sufficient-condition) but not [necessary](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-necessary-condition): other methods, such as those that use an [instrumental variable](../chapters/predictor-selection.llms.md#def-instrumental-variable), rely on a different set of assumptions. This section also covers [interference](#def-interference), which we assume is absent.

## 2.1 Consistency

> **NOTE:**
>
> **Definition 2.1 (Consistency)**
>
> The **consistency** assumption states that the [observed outcome](#def-observed-outcome) for a treated unit equals that unit’s [potential outcome](#def-potential-outcomes) under treatment, and similarly for control: $$Y_i = Y_i(A_i) \tag{2.1}$$

[Equation 2.1](#eq-consistency) has a plain equals sign because it is an assumption, not a definition. It can be false, as [Example 2.2](#exm-consistency-violation) shows.

> **NOTE:**
>
> **Theorem 2.1 (The observed outcome is the potential outcome that the treatment selects)** If [consistency](#def-consistency) holds and $A_i \in \{0, 1\}$, then the treatment that unit $i$ receives selects which of its two [potential outcomes](#def-potential-outcomes) is observed: $$Y_i = A_i \cdot Y_i(1) + (1 - A_i) \cdot Y_i(0) \tag{2.2}$$

> **NOTE:**
>
> *Proof*. If $A_i = 1$, then: $$\begin{aligned}
> A_i \cdot Y_i(1) + (1 - A_i) \cdot Y_i(0)
> &= 1 \cdot Y_i(1) + (1 - 1) \cdot Y_i(0)
> \\ &\quad \text{(substitute } A_i = 1 \text{)} \\
> &= 1 \cdot Y_i(1) + 0 \cdot Y_i(0)
> \\ &\quad \text{(subtract)} \\
> &= Y_i(1) + 0
> \\ &\quad \text{(multiply)} \\
> &= Y_i(1)
> \\ &\quad \text{(add zero)} \\
> &= Y_i(A_i)
> \\ &\quad \text{(} A_i = 1 \text{)} \\
> &= Y_i
> \\ &\quad \text{(consistency)}
> \end{aligned}
> \tag{2.3}$$
>
> If $A_i = 0$, then: $$\begin{aligned}
> A_i \cdot Y_i(1) + (1 - A_i) \cdot Y_i(0)
> &= 0 \cdot Y_i(1) + (1 - 0) \cdot Y_i(0)
> \\ &\quad \text{(substitute } A_i = 0 \text{)} \\
> &= 0 \cdot Y_i(1) + 1 \cdot Y_i(0)
> \\ &\quad \text{(subtract)} \\
> &= 0 + Y_i(0)
> \\ &\quad \text{(multiply)} \\
> &= Y_i(0)
> \\ &\quad \text{(add zero)} \\
> &= Y_i(A_i)
> \\ &\quad \text{(} A_i = 0 \text{)} \\
> &= Y_i
> \\ &\quad \text{(consistency)}
> \end{aligned}
> \tag{2.4}$$

> **NOTE:**
>
> **Example 2.1 (Consistency in the toy sample)** In [Example 1.4](#exm-potential-outcomes-toy), each unit’s recorded blood pressure reduction equals its [potential outcome](#def-potential-outcomes) under the treatment that it received, as [Figure 2.1](#fig-consistency) shows. So [consistency](#def-consistency) holds there.
>
> For unit 1, which received the medication, [Equation 2.2](#eq-consistency-binary) gives $Y_1 = 1 \cdot 15 + (1 - 1) \cdot 5 = 15$ mmHg. For unit 2, which did not, it gives $Y_2 = 0 \cdot 8 + (1 - 0) \cdot 2 = 2$ mmHg.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > toy_units <- data.frame(
> >   unit = factor(rep(1:3, times = 2)),
> >   arm = rep(c("Without medication", "With medication"), each = 3),
> >   potential = c(5, 2, 10, 15, 8, 12),
> >   received = c(FALSE, TRUE, FALSE, TRUE, FALSE, TRUE)
> > )
> >
> > ggplot2::ggplot(toy_units) +
> >   ggplot2::aes(x = potential, y = unit) +
> >   ggplot2::geom_point(ggplot2::aes(colour = arm), size = 3) +
> >   ggplot2::geom_point(
> >     data = toy_units[toy_units$received, ],
> >     shape = 1,
> >     size = 7
> >   ) +
> >   ggplot2::labs(
> >     x = "Blood pressure reduction (mmHg)",
> >     y = "Unit",
> >     colour = "Potential outcome"
> >   )
> > ```
> >
> > [![Dot plot of two potential outcomes for each of three units. The recorded value, drawn as a ring, surrounds the outcome with medication for units 1 and 3 and the outcome without medication for unit 2.](causal-inference_files/figure-revealjs/consistency-toy-plot-1.png)](causal-inference_files/figure-revealjs/consistency-toy-plot-1.png "Figure 2.1: Blood pressure reduction of each unit with and without medication (colored dots), and its recorded value (rings), in Example 1.4.")
> >
> > Figure 2.1: Blood pressure reduction of each unit with and without medication (colored dots), and its recorded value (rings), in [Example 1.4](#exm-potential-outcomes-toy).

> **NOTE:**
>
> **Example 2.2 (Two doses recorded as one treatment)** Suppose that the study question is about one 20 mg tablet each day. Then $Y_i(1)$ is the blood pressure reduction (mmHg) that patient $i$ would have on that dose. Four patients are all recorded as treated ($A_i = 1$), because the study did not record the dose, but two of them took 10 mg tablets:
>
> Show R code
>
> ``` downlit
> two_doses <- tibble::tribble(
>   ~patient, ~y1, ~dose,   ~recorded,
>   1,        15,  "20 mg", 15,
>   2,        11,  "20 mg", 11,
>   3,        14,  "10 mg", 9,
>   4,        10,  "10 mg", 6
> )
> ```
>
> | Patient | Reduction on 20 mg | Dose taken | Recorded reduction |
> |:-------:|:------------------:|:----------:|:------------------:|
> |    1    |         15         |   20 mg    |         15         |
> |    2    |         11         |   20 mg    |         11         |
> |    3    |         14         |   10 mg    |         9          |
> |    4    |         10         |   10 mg    |         6          |
>
> For patients 3 and 4, the [observed outcome](#def-observed-outcome) is not $Y_i(1)$, as [Figure 2.2](#fig-consistency-violation) shows, so [consistency](#def-consistency) fails. The [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) observed outcome of the treated patients is 10.25 mmHg, which is smaller than the mean of their $Y_i(1)$, 12.5 mmHg.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(two_doses) +
> >   ggplot2::aes(y = factor(patient)) +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(x = recorded, xend = y1, yend = factor(patient)),
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_point(ggplot2::aes(x = y1), size = 3) +
> >   ggplot2::geom_point(
> >     ggplot2::aes(x = recorded, colour = dose),
> >     shape = 1,
> >     size = 7,
> >     stroke = 1
> >   ) +
> >   ggplot2::labs(
> >     x = "Blood pressure reduction (mmHg)",
> >     y = "Patient",
> >     colour = "Dose taken"
> >   )
> > ```
> >
> > [![Dot plot for four treated patients. The recorded reduction, drawn as a ring, surrounds the reduction on 20 mg for patients 1 and 2. It is 5 mmHg smaller for patient 3 and 4 mmHg smaller for patient 4, who both took 10 mg. Dashed lines join the two values.](causal-inference_files/figure-revealjs/consistency-doses-plot-1.png)](causal-inference_files/figure-revealjs/consistency-doses-plot-1.png "Figure 2.2: Reduction that each patient would have on 20 mg (dots) and recorded reduction (rings) in Example 2.2. Dashed lines join the two values.")
> >
> > Figure 2.2: Reduction that each patient would have on 20 mg (dots) and recorded reduction (rings) in [Example 2.2](#exm-consistency-violation). Dashed lines join the two values.

> **NOTE:**
>
> *Remark 2.1* (Well-defined treatment and violations of consistency). Consistency requires that the treatment is well-defined: there is only one version of treatment, or different versions have the same effect on the outcome. Violations of consistency (e.g., different doses of a drug being lumped together as “treated”) can introduce [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias).

## 2.2 Exchangeability (No Unmeasured Confounding)

> **NOTE:**
>
> **Definition 2.2 (Exchangeability, no unmeasured confounding, ignorability)**
>
> **Exchangeability**, also called **no unmeasured [confounding](#def-confounding-obs)** or **ignorability**, says that the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ is [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of the [potential outcomes](#def-potential-outcomes), given the measured [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ [\[2, Sec. 3.2\]](#ref-hernan2020causal), [\[2, Sec. 8.2\]](#ref-hernan2020causal):
>
> $$A\perp\!\!\!\perp\mathopen{}\left(Y(0), Y(1)\right)\mathclose{} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}} \tag{2.5}$$

> **NOTE:**
>
> *Remark 2.2* (Interpretation of exchangeability). Intuitively, exchangeability means that among individuals with the same covariate values, treatment was assigned as if at random — there are no unmeasured common causes of treatment and outcome.

> **NOTE:**
>
> **Definition 2.3 (Unconditional exchangeability)**
>
> **Unconditional exchangeability** says that the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [potential outcomes](#def-potential-outcomes), without conditioning on any [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[2, Sec. 2.1\]](#ref-hernan2020causal):
>
> $$A\perp\!\!\!\perp\mathopen{}\left(Y(0), Y(1)\right)\mathclose{} \tag{2.6}$$
>
> It holds in perfectly [randomized trials](#sec-causal-rct). [Exchangeability](#def-exchangeability) given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ requires adjusting for $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ instead.

> **NOTE:**
>
> **Example 2.3 (A population where exchangeability holds only within strata)** Consider a large [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of 1000 patients, with a [binary covariate](https://morrison-lab.github.io/sds/data.html#def-binary-var) $L$ (disease severity: $L= 1$ for severe) and [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$. Severe patients are more likely to be treated, and both [potential outcomes](#def-potential-outcomes) are higher for severe patients. [Table 2.1](#tbl-exchangeability-strata) treats [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability).
>
> > **NOTE:**
> >
> > | $L$ | patients | ${{\Pr\mathopen{}\left(A= 1 \mid L\right)\mathclose{}}}$ | treated | untreated | ${{\mathbb{E}\mathopen{}\left[Y(1) \mid L\right]\mathclose{}}}$ | ${{\mathbb{E}\mathopen{}\left[Y(0) \mid L\right]\mathclose{}}}$ |
> > |:--:|:--:|:--:|:--:|:--:|:--:|:--:|
> > | 0 | 600 | 0.2 | 120 | 480 | 10 | 8 |
> > | 1 | 400 | 0.7 | 280 | 120 | 20 | 18 |
> >
> > Table 2.1: [Treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and [mean potential outcomes](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) in a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of 1000 patients, by disease severity ($L= 1$ for severe).
>
> Within each severity [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum), suppose treatment was assigned as if at random, so that $A\perp\!\!\!\perp\mathopen{}\left(Y(0), Y(1)\right)\mathclose{} \mid L$: [conditional exchangeability](#def-exchangeability) holds with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= L$.
>
> [Unconditional exchangeability](#def-unconditional-exchangeability) fails, though. We average $Y(0)$ over the strata in proportion to the members of each [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 1\right]\mathclose{}}}
> &= \frac{120 \cdot 8 + 280 \cdot 18}{400}
> \\ &\quad \text{(average over the 400 treated)} \\
> &= \frac{960 + 5040}{400}
> \\ &\quad \text{(multiply)} \\
> &= \frac{6000}{400}
> \\ &\quad \text{(add)} \\
> &= 15
> \\ &\quad \text{(divide)} \\
> {{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 0\right]\mathclose{}}}
> &= \frac{480 \cdot 8 + 120 \cdot 18}{600}
> \\ &\quad \text{(average over the 600 untreated)} \\
> &= \frac{3840 + 2160}{600}
> \\ &\quad \text{(multiply)} \\
> &= \frac{6000}{600}
> \\ &\quad \text{(add)} \\
> &= 10
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{2.7}$$
>
> The treated group would have had a higher mean outcome even without treatment, because it contains more severe patients, so $A$ is not [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $Y(0)$. [Figure 2.3](#fig-exchangeability-strata) shows both comparisons.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > severity_levels <- c("Non-severe", "Severe", "Everyone")
> > untreated_means <- tibble::tribble(
> >   ~severity,    ~group,      ~mean_untreated,
> >   "Non-severe", "Treated",   8,
> >   "Non-severe", "Untreated", 8,
> >   "Severe",     "Treated",   18,
> >   "Severe",     "Untreated", 18,
> >   "Everyone",   "Treated",   15,
> >   "Everyone",   "Untreated", 10
> > ) |>
> >   dplyr::mutate(severity = factor(severity, severity_levels))
> > ggplot2::ggplot(untreated_means) +
> >   ggplot2::aes(x = group, y = mean_untreated) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::geom_text(ggplot2::aes(label = mean_untreated), vjust = -0.4) +
> >   ggplot2::facet_wrap(ggplot2::vars(severity)) +
> >   ggplot2::expand_limits(y = 20) +
> >   ggplot2::labs(x = "", y = "Mean outcome without treatment")
> > ```
> >
> > [![Bar chart of the mean outcome without treatment, for treated and untreated patients, in three panels. The two bars are equal among non-severe patients, at 8, and among severe patients, at 18. For everyone together, the bar for treated patients is 15 and the bar for untreated patients is 10.](causal-inference_files/figure-revealjs/exchangeability-strata-plot-1.png)](causal-inference_files/figure-revealjs/exchangeability-strata-plot-1.png "Figure 2.3: Mean outcome that the patients of Example 2.3 would have without treatment. The treated and the untreated patients have the same mean within each severity stratum, but not when the strata are combined.")
> >
> > Figure 2.3: Mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) that the patients of [Example 2.3](#exm-exchangeability-strata) would have without [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure). The treated and the untreated patients have the same mean within each severity [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum), but not when the strata are combined.

## 2.3 Positivity

> **NOTE:**
>
> **Definition 2.4 (Positivity)**
>
> **Positivity** is the assumption that at every value $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$ in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, some people receive the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and some do not [\[2, Sec. 3.3\]](#ref-hernan2020causal):
>
> $${{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}} \in \mathopen{}\left(0, 1\right)\mathclose{} \tag{2.8}$$
>
> So at every such value, a person can receive the treatment or go without it.

> **NOTE:**
>
> **Example 2.4 (Checking positivity)**
>
> [Table 2.1](#tbl-exchangeability-strata) gives the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) in each severity [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum):
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A= 1 \mid L= 0\right)\mathclose{}}} &= 0.2
> \\
> {{\Pr\mathopen{}\left(A= 1 \mid L= 1\right)\mathclose{}}} &= 0.7
> \end{aligned}
> \tag{2.9}$$
>
> Neither probability is 0 or 1, so [positivity](#def-positivity) holds: each severity stratum contains both treated and untreated patients.

> **NOTE:**
>
> *Remark 2.3* (Why positivity is needed). Without positivity, some subgroups have no treated (or untreated) members, making it impossible to estimate the [counterfactual outcome](#def-potential-outcomes) for those subgroups.

> **NOTE:**
>
> **Definition 2.5 (Positivity violation)**
>
> A **positivity violation** is a failure of [positivity](#def-positivity): at some value $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$ in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, either nobody or everybody receives the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
>
> $${{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}} \in \mathopen{}\left\{0, 1\right\}\mathclose{} \tag{2.10}$$

> **NOTE:**
>
> **Example 2.5 (Treating every severe patient)**
>
> Suppose that every severe patient in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata) were [treated](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
>
> $${{\Pr\mathopen{}\left(A= 1 \mid L= 1\right)\mathclose{}}} = 1
> \tag{2.11}$$
>
> This population has a [positivity violation](#def-positivity-violation). It would contain no untreated severe patients, so its [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) could not tell us the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) ${{\mathbb{E}\mathopen{}\left[Y(0) \mid L= 1\right]\mathclose{}}}$.

> **NOTE:**
>
> **Definition 2.6 (Practical positivity violation)**
>
> A **practical positivity violation** happens when a small [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ has a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}}$ of [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) near 0 or near 1. The [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) can then hold no treated people, or no untreated people, in that stratum, even though [positivity](#def-positivity) holds in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population).

> **NOTE:**
>
> **Example 2.6 (A stratum that will probably hold no treated people)**
>
> Suppose a [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) of a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) holds 20 people, and each of them [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt)ly receives the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.02. Then [positivity](#def-positivity) holds in this stratum, because 0.02 is above 0 and below 1. Each person goes untreated with probability $1 - 0.02$, and the people are independent, so the probability that none of them receives the treatment is 20 of these probabilities multiplied together:
>
> $$\begin{aligned}
> \prod_{i=1}^{20} (1 - 0.02)
> &= (1 - 0.02)^{20}
> && \text{(20 equal factors)}
> \\ &= 0.98^{20}
> && \text{(subtraction)}
> \\ &\approx 0.668
> && \text{(power)}
> \end{aligned}
> \tag{2.12}$$
>
> So about two samples in three would hold no treated person in this stratum, which is a [practical positivity violation](#def-practical-positivity-violation).

## 2.4 No Interference

> **NOTE:**
>
> **Definition 2.7 (Interference)**
>
> There is **interference** between units when the treatment of one unit affects the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of another unit [\[2, Ch. 1\]](#ref-hernan2020causal).

Writing a [potential outcome](#def-potential-outcomes) as $Y_i(a)$ already assumes that there is no [interference](#def-interference), because $Y_i(a)$ mentions the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) of unit $i$ only. The absence of interference is a further condition, beyond [consistency](#def-consistency), [exchangeability](#def-exchangeability), and [positivity](#def-positivity).

> **NOTE:**
>
> **Example 2.7 (Vaccination in a household)** Suppose that two people share a home, and that vaccinating one of them against influenza makes the other less likely to be exposed to the virus. Each person’s [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) can then depend on both people’s vaccination, as the crossing arrows in [Figure 2.4](#fig-interference) show, so there is [interference](#def-interference). “Person 2’s outcome without a vaccine” is not a single value here, because it can differ according to whether person 1 is vaccinated.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > household_dag <- dagitty::dagitty(
> >   'dag {
> >     "Vaccine, person 1" [pos="0,0"]
> >     "Vaccine, person 2" [pos="0,1"]
> >     "Influenza, person 1" [pos="2,0"]
> >     "Influenza, person 2" [pos="2,1"]
> >
> >     "Vaccine, person 1" -> "Influenza, person 1"
> >     "Vaccine, person 1" -> "Influenza, person 2"
> >     "Vaccine, person 2" -> "Influenza, person 1"
> >     "Vaccine, person 2" -> "Influenza, person 2"
> >   }'
> > )
> > plot(household_dag)
> > ```
> >
> > [![Diagram with two vaccination nodes on the left and two influenza nodes on the right. An arrow goes from each person's vaccination to that person's influenza and to the other person's influenza.](causal-inference_files/figure-revealjs/interference-dag-1.png)](causal-inference_files/figure-revealjs/interference-dag-1.png "Figure 2.4: Effects of vaccination on influenza for the two people in Example 2.7.")
> >
> > Figure 2.4: Effects of vaccination on influenza for the two people in [Example 2.7](#exm-interference).

These three assumptions — consistency, exchangeability, and positivity — are collectively sufficient to identify causal effects from observed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), when there is no [interference](#def-interference).

The observed data alone cannot show that [consistency](#def-consistency) or [exchangeability](#def-exchangeability) holds. These two assumptions must be justified using subject-matter knowledge. [Positivity](#def-positivity) can be checked in part, by counting the treated and the untreated units at each [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) value. A small study can still have no treated units at some value by chance.

Counterparts in the lab’s other notes:

- [Consistency](#def-consistency): [consistency in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-consistency) and [consistency in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-consistency-ch1).

- [Exchangeability](#def-exchangeability): [conditional exchangeability in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-cond-exch) and [conditional exchangeability in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-conditional-exchangeability). Both ask only that the treatment be [independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of each [potential outcome](#def-potential-outcomes) separately. The definition here asks that it be independent of the two jointly. In cie and win, “exchangeability” without a qualifier is the unconditional version. In win, [ignorability](https://morrison-lab.github.io/win/chapters/03-observational-studies.html#def-ignorability) also requires [positivity](#def-positivity).

- [Unconditional exchangeability](#def-unconditional-exchangeability): [full exchangeability in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-full-exchangeability). The definitions of [exchangeability in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-exch) and [exchangeability in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-exchangeability) ask for less: the treatment must be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of each [potential outcome](#def-potential-outcomes) separately.

- [Positivity](#def-positivity): [positivity in cie](https://morrison-lab.github.io/cie/intro-causal.html#def-positivity) and [positivity in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-positivity-ch2), which also cover treatments with more than two levels.

- [Interference](#def-interference): [no interference in win](https://morrison-lab.github.io/win/chapters/01-introduction.html#def-no-interference), which defines its absence.

# 3 Randomized Experiments

In a **randomized controlled trial** (RCT), treatment is assigned by the investigator using a random mechanism, [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of any characteristics of the participants. Randomization makes the treatment groups **[exchangeable](#def-exchangeability)**: the distribution of [potential outcomes](#def-potential-outcomes) is the same in treated and untreated groups.

As a result, in a perfectly randomized trial, the observed group means identify the mean potential outcomes:

> **NOTE:**
>
> **Theorem 3.1 (Identification of the ATE under randomization)** Suppose that [consistency](#def-consistency) and [unconditional exchangeability](#def-unconditional-exchangeability) hold, and that both treatment levels can [occur](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs):
>
> $${\mathbb{P}\mathopen{}\left(A= 1\right)\mathclose{}} \in (0, 1) \tag{3.1}$$
>
> Then for each treatment level $a\in \mathopen{}\left\{0, 1\right\}\mathclose{}$, the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of the participants who had that treatment level:
>
> $${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}} = {{\mathbb{E}\mathopen{}\left[Y \mid A= a\right]\mathclose{}}} \tag{3.2}$$
>
> The [ATE](#def-ate) is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two groups’ mean outcomes:
>
> $$\operatorname{ATE}= {{\mathbb{E}\mathopen{}\left[Y \mid A= 1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid A= 0\right]\mathclose{}}} \tag{3.3}$$

> **NOTE:**
>
> *Proof*. For treatment level $a$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[Y(a) \mid A= a\right]\mathclose{}}}
> && \text{(unconditional exchangeability: } Y(a) \perp\!\!\!\perp A\text{)} \\
> &= {{\mathbb{E}\mathopen{}\left[Y \mid A= a\right]\mathclose{}}}
> && \text{(consistency: } Y= Y(a) \text{ when } A= a\text{)}
> \end{aligned}
> \tag{3.4}$$
>
> where [Equation 3.1](#eq-rct-positive) makes both conditioning [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) $\mathopen{}\left\{A= 1\right\}\mathclose{}$ and $\mathopen{}\left\{A= 0\right\}\mathclose{}$ have positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability). Substituting into the [ATE](#def-ate):
>
> $$\begin{aligned}
> \operatorname{ATE}
> &= {\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}
> \\ &\quad \text{(definition of ATE)} \\
> &= {{\mathbb{E}\mathopen{}\left[Y \mid A= 1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid A= 0\right]\mathclose{}}}
> \\ &\quad \text{(apply the first result with } a= 1 \text{ and } a= 0 \text{)}
> \end{aligned}
> \tag{3.5}$$

> **NOTE:**
>
> **Example 3.1 (Randomizing the severity example)** Suppose the 1000 patients of [Example 2.3](#exm-exchangeability-strata) had instead been randomized, each treated with probability 0.5 regardless of severity. Then each treatment group has the population’s severity mix, 60% non-severe and 40% severe (treating [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as probabilities). By [consistency](#def-consistency), the two groups’ mean [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid A= 1\right]\mathclose{}}}
> &= 0.6 \cdot 10 + 0.4 \cdot 20
> \\ &\quad \text{(average } {{\mathbb{E}\mathopen{}\left[Y(1) \mid L\right]\mathclose{}}} \text{ over severity)} \\
> &= 6 + 8
> \\ &\quad \text{(multiply)} \\
> &= 14
> \\ &\quad \text{(add)} \\
> {{\mathbb{E}\mathopen{}\left[Y \mid A= 0\right]\mathclose{}}}
> &= 0.6 \cdot 8 + 0.4 \cdot 18
> \\ &\quad \text{(average } {{\mathbb{E}\mathopen{}\left[Y(0) \mid L\right]\mathclose{}}} \text{ over severity)} \\
> &= 4.8 + 7.2
> \\ &\quad \text{(multiply)} \\
> &= 12
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{3.6}$$
>
> By [Equation 3.3](#eq-rct-ate), the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in [Equation 3.6](#eq-rct-severity-means) is the [ATE](#def-ate). It is also the treatment’s effect in every [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum):
>
> $$\begin{aligned}
> \operatorname{ATE}
> &= 14 - 12
> \\ &\quad \text{(the two group means)} \\
> &= 2
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{3.7}$$
>
> [Figure 3.1](#fig-rct-severity-mix) compares the two populations.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > severity_mix <- tibble::tribble(
> >   ~assignment, ~treatment, ~severity, ~percent,
> >   "Not randomized", "Untreated", "Mild", 80,
> >   "Not randomized", "Untreated", "Severe", 20,
> >   "Not randomized", "Treated", "Mild", 30,
> >   "Not randomized", "Treated", "Severe", 70,
> >   "Randomized", "Untreated", "Mild", 60,
> >   "Randomized", "Untreated", "Severe", 40,
> >   "Randomized", "Treated", "Mild", 60,
> >   "Randomized", "Treated", "Severe", 40
> > ) |>
> >   labelled::set_variable_labels(
> >     treatment = "Treatment group",
> >     severity = "Severity",
> >     percent = "Percent of the group"
> >   )
> >
> > severity_mix |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = .data$treatment,
> >     y = .data$percent,
> >     fill = .data$severity
> >   ) +
> >   ggplot2::geom_col(width = 0.6, color = "black") +
> >   ggplot2::facet_wrap("assignment") +
> >   ggplot2::scale_fill_grey(start = 1, end = 0.5)
> > ```
> >
> > [![Two panels of stacked bars that show the severity mix of the untreated and the treated patients. In the panel without randomization, 20% of the untreated and 70% of the treated patients are severe. In the panel with randomization, 40% of both groups are severe.](causal-inference_files/figure-revealjs/rct-severity-mix-plot-1.png)](causal-inference_files/figure-revealjs/rct-severity-mix-plot-1.png "Figure 3.1: Severity mix of the treatment group and the control group, in the population of Example 2.3 and after randomization. Randomization gives both groups the same mix.")
> >
> > Figure 3.1: Severity mix of the [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) and the [control group](../chapters/binary-outcome-associations.llms.md#def-control-group), in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata) and after randomization. Randomization gives both groups the same mix.

> **NOTE:**
>
> **Example 3.2 (Without exchangeability, the naive contrast is biased)**
>
> In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata), [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) was not randomized, so [Theorem 3.1](#thm-rct-identification) does not apply. [Consistency](#def-consistency) gives the two groups’ [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). [Equation 2.7](#eq-exchangeability-strata) already has the value for the untreated group:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid A= 1\right]\mathclose{}}}
> &= \frac{120 \cdot 10 + 280 \cdot 20}{400}
> \\ &\quad \text{(average over the 400 treated)} \\
> &= \frac{1200 + 5600}{400}
> \\ &\quad \text{(multiply)} \\
> &= \frac{6800}{400}
> \\ &\quad \text{(add)} \\
> &= 17
> \\ &\quad \text{(divide)} \\
> {{\mathbb{E}\mathopen{}\left[Y \mid A= 0\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 0\right]\mathclose{}}}
> \\ &\quad \text{(consistency)} \\
> &= 10
> \\ &\quad \text{(already worked out)}
> \end{aligned}
> \tag{3.8}$$
>
> The naive contrast in [Equation 3.3](#eq-rct-ate) would give:
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid A= 1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y \mid A= 0\right]\mathclose{}}}
> &= 17 - 10
> \\ &\quad \text{(the two group means)} \\
> &= 7
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{3.9}$$
>
> But the treatment raises the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) by 2 in both [strata](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum):
>
> $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y(1) \mid L= 0\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y(0) \mid L= 0\right]\mathclose{}}}
> &= 10 - 8
> \\ &\quad \text{(non-severe patients)} \\
> &= 2
> \\ &\quad \text{(subtract)} \\
> {{\mathbb{E}\mathopen{}\left[Y(1) \mid L= 1\right]\mathclose{}}} - {{\mathbb{E}\mathopen{}\left[Y(0) \mid L= 1\right]\mathclose{}}}
> &= 20 - 18
> \\ &\quad \text{(severe patients)} \\
> &= 2
> \\ &\quad \text{(subtract)}
> \end{aligned}
> \tag{3.10}$$
>
> The [ATE](#def-ate) is therefore 2. The other 5 units come from severity: severe patients make up a larger share of the [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) than of the [control group](../chapters/binary-outcome-associations.llms.md#def-control-group). This [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) is [confounding](#def-confounding-obs) by $L$.

In a randomized trial, therefore, the observed mean difference between treatment groups is an [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) estimate of the [ATE](#def-ate):

$$\widehat{\operatorname{ATE}}= {{\bar{Y}}_{A= 1}} - {{\bar{Y}}_{A= 0}} \tag{3.11}$$

Randomization achieves unconditional exchangeability: $A \perp\!\!\!\perp (Y(0), Y(1))$. Because there are no common causes of treatment assignment and the outcome, there is no [confounding](#def-confounding-obs). The observed association between $A$ and $Y$ in the data is a direct measure of the causal effect.

## 3.1 The HERS study: a randomized trial example

The “heart and estrogen/progestin study” (HERS) was a clinical trial of hormone therapy for prevention of recurrent heart attacks and death among 2,763 post-menopausal women with existing coronary heart disease (CHD) [\[8\]](#ref-HulleyStephen1998RToE).

The trial was conducted at 20 US clinical centers. Participants were randomized to receive either conjugated equine estrogens (0.625 mg/day) plus medroxyprogesterone acetate (2.5 mg/day) or a matching placebo [\[8\]](#ref-HulleyStephen1998RToE). Women were followed for a sample mean of 4.1 years [\[8\]](#ref-HulleyStephen1998RToE).

The primary outcome was nonfatal myocardial infarction or CHD death [\[8\]](#ref-HulleyStephen1998RToE).

In HERS, hormone therapy (HT) was randomized, so the treatment groups were [exchangeable](#def-exchangeability) at baseline. The observed difference in CHD event rates between the HT and placebo groups estimates the causal effect of HT.

Despite [observational studies](#sec-causal-observational) suggesting up to 35–80% fewer recurrent CHD events among hormone users than non-users, [\[8\]](#ref-HulleyStephen1998RToE), HERS found **no [significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) difference** in CHD event rates between the hormone therapy (HT) and placebo groups ([relative hazard](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) 0.99; 95% [CI](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval): 0.80–1.22) [\[8\]](#ref-HulleyStephen1998RToE).

The HERS investigators noted a statistically significant time trend: more CHD events occurred in the HT group in year 1, while fewer occurred in years 4 and 5, suggesting that HT may have early harmful effects that are later reversed.

A key finding was that HT significantly altered lipid profiles:

- LDL cholesterol: 11% lower in the HT group [\[8\]](#ref-HulleyStephen1998RToE).
- HDL cholesterol: 10% higher in the HT group [\[8\]](#ref-HulleyStephen1998RToE).

Yet these favorable lipid changes did not translate into fewer CHD events overall. One explanation consistent with the DAG in [Figure 4.5](#fig-hers-dag) is that the effects of HT on lipids (a [mediator](#def-mediator) pathway) were offset by other, harmful pathways — possibly thrombotic — that are not captured in the lipid mediators.

Hulley et al. [\[8\]](#ref-HulleyStephen1998RToE) also noted that HT increased the rate of venous thromboembolic events (relative hazard 2.89; 95% CI: 1.50–5.58) and gallbladder disease (relative hazard 1.38; 95% CI: 1.00–1.92).

The HERS result illustrates the gap between observational evidence and causal evidence: earlier observational studies had suggested large benefits of HT. [Confounding](#def-confounding-obs) is one possible reason. In the “healthy user” effect, women who choose to use HT tend to be healthier overall, which may have exaggerated the apparent benefit [\[18\]](#ref-garbe2004hormone). Randomization in HERS removed this confounding.

Confounding is not the only possible reason. Hernán et al. [\[19\]](#ref-hernan2008observational) reanalyzed a large observational study in the way that one would analyze a randomized trial, and their [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) were similar to those of a later trial, the Women’s Health Initiative. They suggest that the time since menopause and the length of [follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) could explain most of the remaining [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two studies.

## 3.2 Covariate adjustment in RCTs

Although randomization ensures no [confounding](#def-confounding-obs), adjusting for baseline [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) in an RCT can still be useful:

- **Improved [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision)**: Adjusting for strong predictors of the outcome reduces residual variance and narrows [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
- **Covariate imbalance**: When randomization produces chance imbalances in small trials, adjustment can correct for these baseline differences.

However, in an RCT, covariates that are **[mediators](#def-mediator)** of the treatment effect (i.e., variables affected by treatment) should generally **not** be adjusted for when estimating the **total** causal effect of treatment. Adjusting for a mediator removes the part of the effect that acts through it. What is left is the direct effect, the part that does not act through the mediator, only if nothing that we leave out affects both the mediator and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) [\[20\]](#ref-cole2002fallibility). Randomizing the treatment does not ensure that condition, because the mediator is not randomized. [Example 3.3](#exm-rct-mediator) shows what can go wrong.

Two complications can remain even when we adjust for the variables that affect both. If the treatment works differently at different values of the [mediator](#def-mediator), there is one direct effect for each value, so the model needs an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction). If the treatment itself affects one of those other variables, adjusting removes part of the direct effect too.

> **NOTE:**
>
> **Example 3.3 (Adjusting for a mediator in a randomized trial)** Consider a hypothetical trial that gives a diet program to half of 400 adults, picked by lottery. The program helps people lose 5 kg, and losing 5 kg reduces their blood pressure. Regular exercise also helps people lose 5 kg, and reduces their blood pressure in other ways too. Half of each group exercises:
>
> Show R code
>
> ``` downlit
> diet_trial <- tibble::tribble(
>   ~program, ~exercise, ~people, ~lost,
>   "Yes",    "Yes",     100,     90,
>   "Yes",    "No",      100,     50,
>   "No",     "Yes",     100,     50,
>   "No",     "No",      100,     10
> )
>
> knitr::kable(
>   diet_trial,
>   col.names = c("Program", "Exercises", "People", "Lost 5 kg")
> )
> ```
>
> | Program | Exercises | People | Lost 5 kg |
> |:--------|:----------|-------:|----------:|
> | Yes     | Yes       |    100 |        90 |
> | Yes     | No        |    100 |        50 |
> | No      | Yes       |    100 |        50 |
> | No      | No        |    100 |        10 |
>
> Suppose that losing 5 kg reduces a person’s blood pressure by 5 mmHg, that exercise reduces it by another 10 mmHg, and that the program does nothing else. The program then has no direct effect. It acts only by helping people lose 5 kg. [Figure 3.2](#fig-rct-mediator) compares the mean reductions:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > diet_groups <-
> >   diet_trial |>
> >   dplyr::mutate(stayed = people - lost) |>
> >   tidyr::pivot_longer(c(lost, stayed), names_to = "result", values_to = "n") |>
> >   dplyr::mutate(
> >     reduction = 5 * (result == "lost") + 10 * (exercise == "Yes")
> >   )
> >
> > diet_means <-
> >   dplyr::bind_rows(
> >     "Everyone" = diet_groups,
> >     "Lost 5 kg" = diet_groups[diet_groups$result == "lost", ],
> >     "Did not lose 5 kg" = diet_groups[diet_groups$result == "stayed", ],
> >     .id = "panel"
> >   ) |>
> >   dplyr::summarize(
> >     exercisers = sum(n[exercise == "Yes"]) / sum(n),
> >     reduction = weighted.mean(reduction, n),
> >     .by = c(panel, program)
> >   )
> >
> > diet_means |>
> >   dplyr::mutate(panel = factor(panel, levels = unique(panel))) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = program, y = reduction) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::facet_wrap(ggplot2::vars(panel)) +
> >   ggplot2::labs(
> >     x = "Diet program",
> >     y = "Mean reduction (mmHg)"
> >   )
> > ```
> >
> > [![Bar charts of the mean blood pressure reduction by group, in three panels. Among everyone, the program group has the larger reduction, 8.5 against 6.5 mmHg. Among people who lost 5 kg, and among people who did not, the program group has the smaller reduction: 11.4 against 13.3 mmHg, and 1.7 against 3.6 mmHg.](causal-inference_files/figure-revealjs/rct-mediator-plot-1.png)](causal-inference_files/figure-revealjs/rct-mediator-plot-1.png "Figure 3.2: Mean blood pressure reduction with and without the diet program in Example 3.3, among everyone, among people who lost 5 kg, and among people who did not.")
> >
> > Figure 3.2: Mean blood pressure reduction with and without the diet program in [Example 3.3](#exm-rct-mediator), among everyone, among people who lost 5 kg, and among people who did not.
>
> - Among everyone, the program group’s [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) reduction is 2 mmHg larger. That benefit is the whole effect of the program.
> - Among the people who lost 5 kg, the program group’s mean reduction is 1.9 mmHg *smaller*.
> - Among the people who did not, that reduction is also 1.9 mmHg smaller.
>
> So adjusting for whether people lost 5 kg makes the program look harmful. The reason is that exercise is more common among people who lose 5 kg without the program than among people who lose it with the program. Among those who lost 5 kg, 83% of the people without the program exercise, compared with 64% of the people with it. Among those who did not lose 5 kg, the shares are 36% and 17%. Losing 5 kg is a [mediator](#def-mediator), but it is also a [collider](#def-collider), because both the program and exercise affect it.
>
> If we also adjust for exercise, the problem goes away. Among people who exercise alike and who all lost 5 kg (or all did not), blood pressure falls by the same amount with and without the program, so the comparison gives 0, which is the direct effect.

# 4 Observational Studies

> **TIP:**
>
> Richard McElreath’s [*Elemental Confounds I*](https://www.youtube.com/watch?v=lGR7D45Ww38) (Statistical Rethinking 2026, Lecture A06) accompanies Chapter 6 of McElreath [\[21\]](#ref-statrethink2e), which uses [directed acyclic graphs (DAGs)](#sec-pred-sel-dag) to describe [confounding](#def-confounding-obs) [\[22\]](#ref-mcelreath2026rethinking).

In an **observational study**, treatment is not assigned by the investigator. Instead, individuals self-select into treatment, or treatment is assigned based on clinical or administrative criteria. As a result, treatment groups may differ systematically in ways that also affect the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) — this systematic difference is called **[confounding](#def-confounding-obs)**.

## 4.1 Why observational studies are harder than randomized trials

In a [randomized experiment](#sec-causal-rct), the investigator controls treatment assignment, so the identification assumptions hold by design [\[2, Ch. 3\]](#ref-hernan2020causal):

- randomization makes the groups [exchangeable](#def-exchangeability) without conditioning on any covariates ([Definition 2.3](#def-unconditional-exchangeability));
- the randomization probabilities are strictly between 0 and 1, so [positivity](#def-positivity) holds;
- the protocol specifies the treatment, which supports [consistency](#def-consistency).

In an observational study, none of these assumptions is guaranteed by design [\[2, Ch. 3\]](#ref-hernan2020causal):

- [exchangeability](#def-exchangeability) can hold at best conditionally on measured covariates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, so we must measure and adjust for a sufficient set of confounders, and we cannot check from the data that no confounder is missing;
- positivity ([Definition 2.4](#def-positivity)) can fail when some covariate patterns, such as the most severe patients, are always (or never) treated;
- consistency ([Definition 2.1](#def-consistency)) requires a well-defined treatment, which is harder to ensure when “treatment” is a self-chosen exposure, such as “drinks coffee” in [Example 1.14](#exm-confounding-coffee), that people can take up in many different ways.

[Directed Acyclic Graphs (DAGs)](#sec-pred-sel-dag) help with the first of these difficulties, by showing which covariates must be in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$. More generally, DAGs provide a formal graphical tool for representing causal assumptions and identifying [confounders](#def-confounder), [mediators](#def-mediator), [colliders](#def-collider), and sufficient adjustment sets.

## 4.2 Directed Acyclic Graphs (DAGs)

A **Directed Acyclic Graph (DAG)** is a graphical model that encodes assumed causal relationships among variables.

In a DAG:

- **Nodes** represent variables.
- **Directed edges** (arrows) represent direct causal effects.
- The graph is **acyclic**: there are no directed cycles (a variable cannot cause itself, even indirectly).

DAGs are used in causal inference to:

- Identify **[confounders](#def-confounder)** that must be adjusted for.
- Identify **[mediators](#def-mediator)** that should generally *not* be adjusted for when estimating the total causal effect.
- Identify **[colliders](#def-collider)** that should *not* be adjusted for (adjusting for a collider opens a non-causal path).

## 4.3 Key concepts from DAG theory

> **NOTE:**
>
> *Remark 4.1* (Confounders compared with mediators). Unlike a confounder ([Definition 1.10](#def-confounder)), a [mediator](#def-mediator) lies on the causal path from $X$ to $Y$ and is not a common cause of $X$ and $Y$.
>
> Adjusting for confounders removes [confounding](#def-confounding-obs) bias.

> **NOTE:**
>
> **Definition 4.1 (Mediator)**
>
> A **mediator** $M$ is a variable that lies on a [causal path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-causal-path) from the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $X$ to the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ [\[23\]](#ref-wikipedia_mediation_statistics):
>
> $$X\to M \to Y \tag{4.1}$$

> **NOTE:**
>
> *Remark 4.2* (Adjusting for a mediator).
>
> Adjusting for a mediator blocks the indirect causal pathway through $M$.
>
> Whether to adjust for mediators depends on the research question:
>
> - If you want the **total causal effect** of $X$ on $Y$, do **not** adjust for $M$.
> - If you want the **direct effect** of $X$ on $Y$ not through $M$, adjust for $M$, and also for every variable that affects both $M$ and $Y$ [\[20\]](#ref-cole2002fallibility). If such a variable is left out, the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the direct effect is [biased](https://morrison-lab.github.io/sds/estimation.html#def-bias).

> **NOTE:**
>
> **Definition 4.2 (Collider)**
>
> A **collider** $L$ on a [path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-path) is a variable that two arrows of the path lead into, so two variables on the path cause it [\[24\]](#ref-wiktionary_collider). On the shortest such path from the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $X$ to the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, it is the only variable between them:
>
> $$X\to L \leftarrow Y \tag{4.2}$$

> **NOTE:**
>
> **Example 4.1 (Hospital admission as a collider)** Locomotor disease and respiratory disease both send people to the hospital. If neither disease causes the other, hospital admission is a [collider](#def-collider) on the path between them, as [Figure 4.1](#fig-collider-admission) shows.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > admission_nodes <- tibble::tribble(
> >   ~x, ~y, ~label,
> >   0, 1, "Locomotor\ndisease",
> >   2, 1, "Respiratory\ndisease",
> >   1, 0, "Hospital\nadmission"
> > )
> > ggplot2::ggplot(admission_nodes) +
> >   ggplot2::aes(x = x, y = y) +
> >   ggplot2::annotate(
> >     "segment",
> >     x = c(0.2, 1.8), y = c(0.75, 0.75),
> >     xend = c(0.75, 1.25), yend = c(0.2, 0.2),
> >     arrow = grid::arrow(length = grid::unit(0.1, "inches"))
> >   ) +
> >   ggplot2::geom_text(ggplot2::aes(label = label)) +
> >   ggplot2::expand_limits(x = c(-0.4, 2.4), y = c(-0.3, 1.3)) +
> >   ggplot2::theme_void()
> > ```
> >
> > [![Diagram with three nodes. One arrow goes from locomotor disease to hospital admission, and one arrow goes from respiratory disease to hospital admission. No arrow joins the two diseases.](causal-inference_files/figure-revealjs/collider-admission-dag-1.png)](causal-inference_files/figure-revealjs/collider-admission-dag-1.png "Figure 4.1: DAG for two diseases that each lead to hospital admission. The two arrows meet at hospital admission.")
> >
> > Figure 4.1: [DAG](#sec-pred-sel-dag) for two diseases that each lead to hospital admission. The two arrows meet at hospital admission.

> **NOTE:**
>
> *Remark 4.3* (Adjusting for a collider). Adjusting for a [collider](#def-collider) opens a non-causal path between $X$ and $Y$.

> **NOTE:**
>
> **Definition 4.3 (Collider bias)**
>
> **Collider bias** is the [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) from the noncausal [path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-path) that adjusting for a [collider](#def-collider) opens between the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $X$ and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ [\[25\]](#ref-catalogofbias_collider), [\[26\]](#ref-wikipedia_berksons_paradox).

> **NOTE:**
>
> **Example 4.2 (A regression coefficient that comes only from collider bias)** Let the [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $X$, the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, and a third variable $U$ be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variables. Then $X$ has no effect on $Y$. Their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation), $L \stackrel{\text{def}}{=}X+ Y+ U$, is a [collider](#def-collider), because $X$ and $Y$ both affect it.
>
> A regression of $Y$ on $X$ alone has [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) 0, because the mean of $Y$ is 0 at every value of $X$.
>
> Now adjust for the collider. Given $X= x$ and $L = l$, $Y+ U$ equals $l - x$:
>
> $$\begin{aligned}{{\mathbb{E}\mathopen{}\left[Y \mid X= x, L = l\right]\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[Y \mid X= x, Y+ U = l - x\right]\mathclose{}}}
> && \text{(subtract } x\text{)}
> \\
> &= {{\mathbb{E}\mathopen{}\left[Y \mid Y+ U = l - x\right]\mathclose{}}}
> && \text{(independence)}
> \\
> &= \frac{l - x}{2}
> && \text{(symmetry)}
> \\
> &= -\frac{1}{2} x+ \frac{1}{2} l
> && \text{(distribute)}
> \end{aligned}
> \tag{4.3}$$
>
> The symmetry step holds because $Y$ and $U$ are independent with the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution), so they have the same [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) given their sum. Those two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) add up to the sum, so each is half of it.
>
> In the adjusted regression, the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of $X$ is therefore $-1/2$ ([Equation 4.3](#eq-collider-bias-slope)), although $X$ has no effect on $Y$. All of that coefficient is [collider bias](#def-collider-bias). [Figure 4.2](#fig-collider-bias) shows both regressions in a simulated [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(343)
> > collider_data <-
> >   tibble::tibble(
> >     exposure = rnorm(1500),
> >     outcome = rnorm(1500),
> >     collider = exposure + outcome + rnorm(1500)
> >   )
> > collider_crude <- lm(outcome ~ exposure, data = collider_data)
> > collider_adjusted <- lm(outcome ~ exposure + collider, data = collider_data)
> >
> > collider_grid <- tidyr::expand_grid(
> >   exposure = range(collider_data$exposure),
> >   collider = c(-2, 0, 2)
> > )
> > collider_grid$outcome <- predict(collider_adjusted, collider_grid)
> >
> > ggplot2::ggplot(collider_data) +
> >   ggplot2::aes(x = exposure, y = outcome, color = collider) +
> >   ggplot2::geom_point(alpha = 0.4) +
> >   ggplot2::geom_abline(
> >     intercept = coef(collider_crude)[["(Intercept)"]],
> >     slope = coef(collider_crude)[["exposure"]],
> >     linetype = "dashed",
> >     linewidth = 1
> >   ) +
> >   ggplot2::geom_line(
> >     ggplot2::aes(group = collider),
> >     data = collider_grid,
> >     linewidth = 1.5
> >   ) +
> >   ggplot2::scale_color_viridis_c(end = 0.9) +
> >   ggplot2::labs(x = "Exposure X", y = "Outcome Y", color = "Collider L") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Scatterplot of the outcome against the exposure for 1,500 simulated people, colored by the value of the collider, which rises from the lower left corner to the upper right corner. A dashed line for the regression without the collider is nearly flat. Three parallel solid lines slope down, for collider values of -2, 0, and 2 from lowest to highest.](causal-inference_files/figure-revealjs/collider-bias-plot-1.png)](causal-inference_files/figure-revealjs/collider-bias-plot-1.png "Figure 4.2: Simulated values of the exposure and the outcome, which are independent. The dashed line is the least squares fit without the collider. The solid lines are the fit that adjusts for it, at collider values of -2, 0, and 2 from the bottom line to the top line.")
> >
> > Figure 4.2: Simulated values of the exposure and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), which are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). The dashed line is the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) fit without the [collider](#def-collider). The solid lines are the fit that adjusts for it, at collider values of -2, 0, and 2 from the bottom line to the top line.
>
> In this sample, the coefficient of $X$ is 0.01 without the collider in the model and -0.55 with it.

> **NOTE:**
>
> *Remark 4.4* (Selecting on a collider). A study can also condition on a [collider](#def-collider) through its design, by enrolling only people with one value of it. Restricting a study to hospitalized patients conditions on hospital admission, so two diseases can be associated among the patients when they are not associated in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [\[27, Ch. 14, “Berksonian Bias”\]](#ref-me4). The result of such a selection is also [collider bias](#def-collider-bias). When the exposure and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) themselves affect who is enrolled, as the two diseases do here, no choice of [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) in the [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) removes the collider bias. Removing it takes knowledge of how people were selected. The lab’s causal inference notes give [more examples and ways to prevent it](https://morrison-lab.github.io/cie/collider-bias.html).

> **NOTE:**
>
> **Example 4.3 (Two diseases among hospitalized people)** Sackett compared locomotor and respiratory disease in two groups of people [\[25\]](#ref-catalogofbias_collider). [Figure 4.3](#fig-collider-selection) shows the published [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) for the two diseases.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > sackett_or <- tibble::tribble(
> >   ~group, ~people, ~odds_ratio,
> >   "General population", 2783, 1.06,
> >   "Hospitalized people", 257, 4.06
> > )
> > ggplot2::ggplot(sackett_or) +
> >   ggplot2::aes(
> >     x = odds_ratio,
> >     y = paste0(group, "\n(n = ", prettyNum(people, big.mark = ","), ")")
> >   ) +
> >   ggplot2::geom_vline(xintercept = 1, linetype = "dashed") +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(
> >     x = "Odds ratio for locomotor and respiratory disease (log scale)",
> >     y = NULL
> >   )
> > ```
> >
> > [![Two points on a logarithmic odds ratio axis. The point for the general population, at about 1.06, lies next to the dashed line at 1. The point for the hospitalized people, at about 4.06, lies far to the right of it.](causal-inference_files/figure-revealjs/collider-selection-plot-1.png)](causal-inference_files/figure-revealjs/collider-selection-plot-1.png "Figure 4.3: Odds ratio for the association between locomotor disease and respiratory disease, among hospitalized people and in the general population [@catalogofbias_collider]. The dashed line marks no association.")
> >
> > Figure 4.3: [Odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for the association between locomotor disease and respiratory disease, among hospitalized people and in the general [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [\[25\]](#ref-catalogofbias_collider). The dashed line marks no association.
>
> The odds ratio was 4.06 among the hospitalized people and 1.06 in the general [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). The first group holds only people with one value of a [collider](#def-collider), hospital admission ([Example 4.1](#exm-collider)). [Collider bias](#def-collider-bias) can create an association like the one in that group. Its direction and size depend on how the two diseases combine to affect admission, so in other settings it can make an association weaker or negative, as in [Example 4.2](#exm-collider-bias).

> **NOTE:**
>
> **Definition 4.4 (Backdoor criterion)**
>
> A set of variables $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ satisfies the **backdoor criterion** for the effect of the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ if two conditions hold in a [causal DAG](https://morrison-lab.github.io/cie/causal-diagrams.html#def-dag) [\[28\]](#ref-wikipedia_backdoor_criterion):
>
> 1.  No variable in the set is a descendant of $A$, so no chain of arrows leads from $A$ to a variable in the set.
> 2.  The set [blocks](https://morrison-lab.github.io/cie/causal-diagrams.html#def-blocked-path) every [backdoor path](https://morrison-lab.github.io/cie/confounding.html#def-backdoor-path), meaning every [path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-path) between $A$ and $Y$ that has an arrow into $A$.

> **NOTE:**
>
> **Proposition 4.1 (Treatment is exchangeable given a set that satisfies the backdoor criterion)** Suppose that a [causal DAG](https://morrison-lab.github.io/cie/causal-diagrams.html#def-dag) correctly describes the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and that the set of variables $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ satisfies the [backdoor criterion](#def-backdoor-criterion) for the effect of the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$. Then for each treatment level $a\in \mathopen{}\left\{0, 1\right\}\mathclose{}$, the treatment is [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of the [potential outcome](#def-potential-outcomes) $Y(a)$ given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ [\[2, p. 94\]](#ref-hernan2020causal):
>
> $$A\perp\!\!\!\perp Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}
> \tag{4.4}$$

> **NOTE:**
>
> **Example 4.4 (Disease severity satisfies the backdoor criterion)** Suppose that disease severity $L$ is the only common cause of [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata). [Figure 4.4](#fig-backdoor-severity) shows the [DAG](#sec-pred-sel-dag).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > severity_nodes <- tibble::tribble(
> >   ~x, ~y, ~label,
> >   1, 1, "Disease\nseverity",
> >   0, 0, "Treatment",
> >   2, 0, "Outcome"
> > )
> > severity_arrows <- tibble::tribble(
> >   ~x, ~y, ~xend, ~yend,
> >   0.75, 0.8, 0.2, 0.2,
> >   1.25, 0.8, 1.8, 0.2,
> >   0.3, 0, 1.75, 0
> > )
> > x_range <- c(-0.4, 2.4)
> > y_range <- c(-0.3, 1.3)
> > arrow_length <- grid::unit(0.1, "inches")
> > arrow_head <- grid::arrow(length = arrow_length)
> > ggplot2::ggplot(severity_nodes) +
> >   ggplot2::aes(x = x, y = y) +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(xend = xend, yend = yend),
> >     data = severity_arrows,
> >     arrow = arrow_head
> >   ) +
> >   ggplot2::geom_text(ggplot2::aes(label = label)) +
> >   ggplot2::coord_cartesian(xlim = x_range, ylim = y_range) +
> >   ggplot2::theme_void()
> > ```
> >
> > [![Diagram with three nodes. One arrow goes from disease severity to treatment, one arrow goes from disease severity to the outcome, and one arrow goes from treatment to the outcome.](causal-inference_files/figure-revealjs/backdoor-severity-dag-1.png)](causal-inference_files/figure-revealjs/backdoor-severity-dag-1.png "Figure 4.4: Assumed DAG, in which disease severity affects both the treatment and the outcome.")
> >
> > Figure 4.4: Assumed [DAG](#sec-pred-sel-dag), in which disease severity affects both the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).
>
> The set that holds only $L$ satisfies the [backdoor criterion](#def-backdoor-criterion):
>
> 1.  No arrow leads from treatment to severity.
> 2.  The only [backdoor path](https://morrison-lab.github.io/cie/confounding.html#def-backdoor-path) goes from treatment through severity to the outcome, and $L$ [blocks](https://morrison-lab.github.io/cie/causal-diagrams.html#def-blocked-path) it.
>
> [Proposition 4.1](#prp-backdoor-exchangeability) gives [exchangeability](#def-exchangeability) within each severity [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum).
>
> The [empty set](https://morrison-lab.github.io/mcs/chapters/sets.html#def-empty-set) does not satisfy the criterion, because it leaves the backdoor path open. [Equation 2.7](#eq-exchangeability-strata) shows what can go wrong then:
>
> - Without treatment, the treated patients would have had a [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) outcome of 15.
> - The untreated patients have a mean outcome of 10.

We cite [Proposition 4.1](#prp-backdoor-exchangeability) without a proof. A proof needs diagrams that include the [potential outcomes](#def-potential-outcomes), which Hernán and Robins [\[2, p. 101\]](#ref-hernan2020causal) introduces.

## 4.4 HERS study DAG

The “heart and estrogen/progestin study” (HERS) was a clinical trial of hormone therapy for prevention of recurrent heart attacks and death among 2,763 post-menopausal women with existing coronary heart disease (CHD) [\[8\]](#ref-HulleyStephen1998RToE).

The trial was conducted at 20 US clinical centers. Participants were randomized to receive either conjugated equine estrogens (0.625 mg/day) plus medroxyprogesterone acetate (2.5 mg/day) or a matching placebo [\[8\]](#ref-HulleyStephen1998RToE). Women were followed for a sample mean of 4.1 years [\[8\]](#ref-HulleyStephen1998RToE).

The primary outcome was nonfatal myocardial infarction or CHD death [\[8\]](#ref-HulleyStephen1998RToE).

We now examine the assumed causal structure among key baseline variables, treatment, and recurrent CHD events.

[Figure 4.5](#fig-hers-dag) shows a DAG for the HERS study, representing the assumed causal structure among key variables.

The main goal of the HERS study was to estimate the causal effect of hormone therapy (HT) on recurrent CHD event [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi).

> **NOTE:**
>
> Data dictionary for key HERS variables used in the DAG and examples.
>
> | Variable | Meaning | Type |
> |----|----|----|
> | `HT` | Hormone-therapy assignment (placebo vs estrogen+progestin) | [Binary](https://morrison-lab.github.io/sds/data.html#def-binary-var) [categorical](https://morrison-lab.github.io/sds/data.html#def-categorical-var) |
> | `CHD` | Recurrent coronary heart disease event outcome | Binary categorical |
> | `age` | Baseline age (years) | [Continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) |
> | `smoking` | Baseline smoking status | Binary categorical |
> | `diabetes` | Baseline diabetes status | Binary categorical |
> | `BMI` | Body mass index | Continuous |
> | `LDL` | Low-density lipoprotein cholesterol | Continuous |
> | `HDL` | High-density lipoprotein cholesterol | Continuous |
> | `statins` | Baseline statin use | Binary categorical |
> | `SBP` | Systolic blood pressure | Continuous |
>
> Table 4.1

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(dagitty)
>
> hers_dag <- dagitty(
>   'dag {
>     HT [exposure, pos="0,0"]
>     CHD [outcome, pos="4,0"]
>     age [pos="2,2"]
>     smoking [pos="-1,-2"]
>     diabetes [pos="1,-1.5"]
>     BMI [pos="-1,1"]
>     LDL [pos="2,1"]
>     HDL [pos="2,-1"]
>     statins [pos="3,2"]
>     SBP [pos="3,-2"]
>
>     HT -> CHD
>     HT -> HDL
>     HT -> LDL
>     age -> CHD
>     smoking -> CHD
>     smoking -> HDL
>     BMI -> CHD
>     BMI -> diabetes
>     BMI -> SBP
>     BMI -> LDL
>     diabetes -> CHD
>     diabetes -> LDL
>     LDL -> CHD
>     HDL -> CHD
>     statins -> LDL
>     SBP -> CHD
>   }'
> )
>
> plot(hers_dag)
> ```
>
> [![Causal diagram with ten variables. Hormone therapy is at the left and CHD at the right. Arrows into CHD come from hormone therapy, age, smoking, BMI, diabetes, LDL, HDL, and systolic blood pressure. Statins has one arrow, to LDL. Hormone therapy also has arrows to HDL and LDL. BMI also has arrows to diabetes, systolic blood pressure, and LDL. Diabetes also has an arrow to LDL, and smoking has one to HDL.](causal-inference_files/figure-revealjs/unnamed-chunk-1-1.png)](causal-inference_files/figure-revealjs/unnamed-chunk-1-1.png "Figure 4.5: Directed Acyclic Graph (DAG) for the HERS study. HT = hormone therapy (exposure); CHD = recurrent coronary heart disease events (outcome); HDL = high-density lipoprotein; LDL = low-density lipoprotein; SBP = systolic blood pressure.")
>
> Figure 4.5: Directed Acyclic Graph (DAG) for the HERS study. `HT` = hormone therapy (exposure); `CHD` = recurrent coronary heart disease events (outcome); `HDL` = high-density lipoprotein; `LDL` = low-density lipoprotein; `SBP` = systolic blood pressure.

In [Figure 4.5](#fig-hers-dag):

- **`age`** is prognostic for CHD: older women are at higher risk of CHD events. Since HT was randomized in HERS, age is not a confounder of the HT → CHD relationship, but adjusting for age can improve precision.
- **`LDL`** and **`HDL`** are *mediators*: hormone therapy affects lipid levels, which in turn affect CHD risk.
- **`BMI`** is a common cause of diabetes, SBP, and LDL.
- **`statins`** (statin use) affects LDL independently of HT (statins are medications prescribed to lower LDL).
- This DAG is simplified; a more complete model might include additional variables such as anti-hypertensive medication use.

## 4.5 What variables should we adjust for?

Using DAG theory, we can identify the minimum adjustment set needed to estimate the total causal effect of HT on CHD.

Show R code

``` downlit
adjustmentSets(
  hers_dag,
  exposure = "HT",
  outcome = "CHD",
  type = "minimal"
)
#>  {}
```

Since HT was randomized in HERS, there are no [backdoor paths](#def-backdoor-criterion) from HT to CHD. The [`adjustmentSets()`](https://rdrr.io/pkg/dagitty/man/adjustmentSets.html) function confirms that no adjustment is needed to estimate the total causal effect of HT on CHD.

The variables `LDL` and `HDL` are [mediators](#def-mediator) on the path HT → LDL/HDL → CHD, so they should **not** be included when estimating the *total* causal effect of HT on CHD.

Including `LDL` and `HDL` in the model would block a part of the causal effect of HT, giving us only the *direct* effect of HT on CHD (not through lipids).

## 4.6 Example: hormone therapy and LDL in HERS

The [mediator](#def-mediator) `LDL` in [Figure 4.5](#fig-hers-dag) is a woman’s low-density lipoprotein (LDL) cholesterol during the trial. HERS measured LDL twice:

- `LDL` in the HERS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is the baseline value, measured before treatment started;
- `LDL1` is the value after one year of treatment.

Only `LDL1` can show an effect of hormone therapy (HT), because treatment cannot change a value that was measured before it started.

Show R code

``` downlit
library(dplyr)

hers <- rmb::hers |> haven::zap_labels()

hers_ldl <-
  hers |>
  filter(!is.na(LDL), !is.na(LDL1), !is.na(BMI)) |>
  mutate(
    HT = factor(HT, levels = c(0, 1), labels = c("Placebo", "HT")),
    statins = factor(statins, levels = c(0, 1), labels = c("No", "Yes")),
    diabetes = factor(diabetes, levels = c(0, 1), labels = c("No", "Yes")),
    smoking = factor(smoking, levels = c(0, 1), labels = c("No", "Yes"))
  )
```

[Table 4.2](#tbl-hers-ldl-full) shows that the two groups were alike before treatment.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(gtsummary)
>
> hers_ldl |>
>   dplyr::select(HT, LDL, LDL1, age, BMI, diabetes, smoking, statins) |>
>   tbl_summary(
>     by = HT,
>     label = list(LDL ~ "Baseline LDL (mg/dL)", LDL1 ~ "Year 1 LDL (mg/dL)")
>   ) |>
>   add_overall() |>
>   bold_labels()
> ```
>
> [TABLE]
>
> Table 4.2: Baseline variables and year 1 LDL in HERS, for each assigned treatment.

In [Figure 4.6](#fig-hers-ldl-change), the two groups start with nearly the same [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL, and after one year the women on hormone therapy have less LDL than the women on placebo.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> hers_ldl_means <-
>   hers_ldl |>
>   tidyr::pivot_longer(c(LDL, LDL1), names_to = "when", values_to = "ldl") |>
>   mutate(when = factor(when, c("LDL", "LDL1"), c("Baseline", "Year 1"))) |>
>   summarize(
>     mean = mean(ldl),
>     se = sd(ldl) / sqrt(n()),
>     .by = c(HT, when)
>   )
>
> ggplot2::ggplot(hers_ldl_means) +
>   ggplot2::aes(x = when, y = mean, color = HT, shape = HT, group = HT) +
>   ggplot2::geom_line() +
>   ggplot2::geom_pointrange(
>     ggplot2::aes(ymin = mean - 1.96 * se, ymax = mean + 1.96 * se)
>   ) +
>   ggplot2::labs(
>     x = NULL, y = "Mean LDL (mg/dL)", color = NULL, shape = NULL
>   )
> ```
>
> [![Mean LDL cholesterol at baseline and at year 1, one line for each assigned treatment. Both lines start near 145 milligrams per deciliter. At year 1 the placebo line is near 140 and the hormone therapy line is near 125.](causal-inference_files/figure-revealjs/hers-ldl-change-plot-1.png)](causal-inference_files/figure-revealjs/hers-ldl-change-plot-1.png "Figure 4.6: Mean LDL in HERS at baseline and after one year, with 95% confidence intervals. The two groups were alike at baseline and differed after a year of treatment.")
>
> Figure 4.6: [Mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL in HERS at baseline and after one year, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The two groups were alike at baseline and differed after a year of treatment.

155 of the 2,763 women have no year 1 value: 65 on placebo and 90 on hormone therapy. This analysis leaves them out, and also the 15 women who have a year 1 value but no baseline LDL or BMI. Randomization made the two whole groups [exchangeable](#def-exchangeability). It does not guarantee that the women with a year 1 value are exchangeable too.

### 4.6.1 Unadjusted model

> **NOTE:**
>
> Show R code
>
> ``` downlit
> model_ldl_unadj <-
>   lm(LDL1 ~ HT, data = hers_ldl)
>
> model_ldl_unadj |>
>   tbl_regression() |>
>   bold_labels()
> ```
>
> [TABLE]
>
> Table 4.3: Unadjusted [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for year 1 LDL in HERS.

In [Table 4.3](#tbl-hers-ldl-unadj), [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) LDL after one year is 15.4 mg/dL less on hormone therapy than on placebo. This gap is 11% of the placebo mean. It agrees with the 11% that the HERS investigators reported [\[8\]](#ref-HulleyStephen1998RToE).

### 4.6.2 Adjusted model

In a [randomized trial](#sec-causal-rct), treatment assignment is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of pre-treatment [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), so we do not need to adjust for them to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the causal effect. Adjusting for strong [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) can still improve [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision). The strongest predictor here is baseline LDL. Unlike LDL during the trial, it is not a [mediator](#def-mediator), because it was measured before treatment started.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> model_ldl_adj <-
>   lm(LDL1 ~ HT + LDL + age + BMI + diabetes + statins, data = hers_ldl)
>
> model_ldl_adj |>
>   tbl_regression(label = list(LDL ~ "Baseline LDL (mg/dL)")) |>
>   bold_labels()
> ```
>
> [TABLE]
>
> Table 4.4: [Linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form) for year 1 LDL in HERS, adjusted for baseline variables.

In [Table 4.4](#tbl-hers-ldl-adj), the gap is 15.6 mg/dL, close to the unadjusted one, as we expect in a randomized trial. Its [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is 20% narrower.

## 4.7 An observational study example: WCGS

The HERS study is a randomized trial, so [confounding](#def-confounding-obs) of the treatment-outcome relationship is not a concern. To illustrate DAG-guided [confounder](#def-confounder) selection in an **observational study**, we use the Western Collaborative Group Study (WCGS).

The WCGS was a prospective cohort study of 3,154 men employed by California companies, followed from 1960 to 1969 [\[14\]](#ref-rosenman1975coronary). The exposure of primary interest is **Type A behavior pattern** (a personality trait characterized by competitive drive, time urgency, and hostility), hypothesized to increase CHD [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) independently of classic cardiovascular [risk factors](../chapters/Intro-to-GLMs.llms.md#def-predictors).

> **NOTE:**
>
> Data dictionary for key WCGS variables used in the DAG and examples.
>
> | Variable | Meaning | Type |
> |----|----|----|
> | `personality_type` | Personality type (Type A vs Type B behavior pattern) | Binary categorical |
> | `CHD` | Coronary heart disease event outcome | Binary categorical |
> | `age` | Baseline age (years) | Continuous |
> | `smoking` | Baseline smoking status | Binary categorical |
> | `chol` | Serum cholesterol | Continuous |
> | `sbp` | Systolic blood pressure | Continuous |
> | `bmi` | Body mass index | Continuous |
>
> Table 4.5

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs_dag <- dagitty(
>   'dag {
>     personality_type [exposure, pos="0,0"]
>     CHD [outcome, pos="4,0"]
>     age [pos="1.4,2"]
>     bmi [pos="-0.3,1.1"]
>     smoking [pos="1.1,-1.8"]
>     chol [pos="2.7,1"]
>     sbp [pos="2.8,-1.2"]
>
>     personality_type -> CHD
>     age -> CHD
>     age -> chol
>     age -> sbp
>     age -> bmi
>     age -> personality_type
>     personality_type -> smoking
>     smoking -> CHD
>     chol -> CHD
>     sbp -> CHD
>     bmi -> CHD
>     bmi -> chol
>     bmi -> sbp
>   }'
> )
>
> plot(wcgs_dag)
> ```
>
> [![Causal diagram with seven variables. Personality type is at the left and CHD at the right. Arrows into CHD come from all six other variables: personality type, age, smoking, cholesterol, systolic blood pressure, and BMI. Age also has arrows to personality type, BMI, cholesterol, and systolic blood pressure. BMI also has arrows to cholesterol and systolic blood pressure. Personality type also has an arrow to smoking.](causal-inference_files/figure-revealjs/unnamed-chunk-5-1.png)](causal-inference_files/figure-revealjs/unnamed-chunk-5-1.png "Figure 4.7: Directed Acyclic Graph (DAG) for the WCGS study. personality_type = personality type (exposure; Type A vs Type B); CHD = coronary heart disease events (outcome); chol = serum cholesterol; sbp = systolic blood pressure.")
>
> Figure 4.7: Directed Acyclic Graph (DAG) for the WCGS study. `personality_type` = personality type (exposure; Type A vs Type B); `CHD` = coronary heart disease events (outcome); `chol` = serum cholesterol; `sbp` = systolic blood pressure.

In [Figure 4.7](#fig-wcgs-dag), `age` is a **confounder**: it has direct causal arrows to both the exposure (`personality_type`) and the outcome (`CHD`). We assume `personality_type -> smoking` rather than `smoking -> personality_type` as an explicit modeling assumption for this teaching example: we treat Type A behavior pattern as a relatively stable trait that can influence smoking behavior. Under that assumption, `smoking` is a [mediator](#def-mediator) on the path `personality_type -> smoking -> CHD`, not a confounder. BMI is causally affected by age. Cholesterol and SBP are causally affected by both age and BMI. All three have direct effects on CHD. Unlike in HERS, where HT was randomized to estimate its causal effect on CHD event risk, we cannot assume the exposure is unconfounded here.

Show R code

``` downlit
wcgs_adj <- adjustmentSets(
  wcgs_dag,
  exposure = "personality_type",
  outcome = "CHD",
  type = "minimal"
)
wcgs_adj
#> { age }
```

The [`adjustmentSets()`](https://rdrr.io/pkg/dagitty/man/adjustmentSets.html) function returns the minimal set(s) of variables that block all [backdoor paths](#def-backdoor-criterion) from `personality_type` to `CHD`. Adjusting for any of these minimal sets is sufficient to estimate the total causal effect of Type A behavior on CHD (under the assumptions encoded in the DAG).

Counterparts in the lab’s other notes:

- [Mediator](#def-mediator): [mediator in win](https://morrison-lab.github.io/win/chapters/18-variable-selection-causal-inference.html#def-mediator).

- [Collider](#def-collider): [collider in cie](https://morrison-lab.github.io/cie/causal-diagrams.html#def-collider) and [collider in win](https://morrison-lab.github.io/win/chapters/06-graphical-representation.html#def-collider).

- [Collider bias](#def-collider-bias): [collider bias in cie](https://morrison-lab.github.io/cie/collider-bias.html#def-collider-bias), which also covers selecting on a collider by design, and colliders that do not open a path between the exposure and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). The closest match in win is [selection bias](https://morrison-lab.github.io/win/chapters/08-selection-bias.html#def-selection-bias), which covers design and analysis, and also conditioning on a descendant of a collider.

- [Backdoor criterion](#def-backdoor-criterion): [backdoor criterion in cie](https://morrison-lab.github.io/cie/confounding.html#def-backdoor-criterion) and [backdoor criterion in win](https://morrison-lab.github.io/win/chapters/07-confounding.html#def-backdoor-criterion-ch7).

# 5 Regression Adjustment

> **TIP:**
>
> Richard McElreath’s [*Good and Bad Controls*](https://www.youtube.com/watch?v=sTieMzOcreQ) (Statistical Rethinking 2026, Lecture A07) also accompanies Chapter 6 of McElreath [\[21\]](#ref-statrethink2e), and discusses which [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) should and should not adjust for [\[22\]](#ref-mcelreath2026rethinking).

Under the causal assumptions ([consistency](#def-consistency), conditional [exchangeability](#def-exchangeability), and [positivity](#def-positivity)), the causal effect can be estimated by adjusting for the [confounders](#def-confounder) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ in a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model). The identification result behind that adjustment is standardization:

> **NOTE:**
>
> **Theorem 5.1 (Averaging the stratum means over the population gives the mean potential outcome)** Suppose that the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ are [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv), and that [consistency](#def-consistency), [exchangeability](#def-exchangeability) given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, and [positivity](#def-positivity) hold. Then for each [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $a\in \mathopen{}\left\{0, 1\right\}\mathclose{}$, the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) ${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}$ is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) of the [observed outcome](#def-observed-outcome) among the people who received $a$, with the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ in the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) as the weights [\[2, p. 20\]](#ref-hernan2020causal):
>
> $${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}} = \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} {{\mathbb{E}\mathopen{}\left[Y \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}} \cdot{\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \tag{5.1}$$
>
> The [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) runs over the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$.

> **NOTE:**
>
> *Proof*. For each [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $a$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}
> &= \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} {{\mathbb{E}\mathopen{}\left[Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}} \cdot{\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \\ &\quad \text{(law of total expectation)}
> \\
> &= \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} {{\mathbb{E}\mathopen{}\left[Y(a) \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}} \cdot{\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \\ &\quad \text{(exchangeability given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$)}
> \\
> &= \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} {{\mathbb{E}\mathopen{}\left[Y \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}} \cdot{\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \\ &\quad \text{(consistency: $Y= Y(a)$ when $A= a$)}
> \end{aligned}
> \tag{5.2}$$
>
> [Positivity](#def-positivity) guarantees that ${{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}} > 0$ [for every](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$ in the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support), so every [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) in the last two steps is defined.

> **NOTE:**
>
> **Example 5.1 (Standardizing over disease severity)** In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata), 600 of the 1000 patients are non-severe and 400 are severe, so the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) are ${\Pr\mathopen{}\left(L= 0\right)\mathclose{}} = 0.6$ and ${\Pr\mathopen{}\left(L= 1\right)\mathclose{}} = 0.4$. [Table 2.1](#tbl-exchangeability-strata) lists the [mean potential outcomes](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) in each group. [Exchangeability](#def-exchangeability) within each group and [consistency](#def-consistency) make them equal to the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) group [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A= a, L= l\right]\mathclose{}}} = {{\mathbb{E}\mathopen{}\left[Y(a) \mid L= l\right]\mathclose{}}}
> \tag{5.3}$$
>
> According to [Theorem 5.1](#thm-standardization):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}}
> &= 10 \cdot 0.6 + 20 \cdot 0.4
> && \text{(standardization with } a= 1 \text{)} \\
> &= 6 + 8
> && \text{(multiply)} \\
> &= 14
> && \text{(add)} \\
> {\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}
> &= 8 \cdot 0.6 + 18 \cdot 0.4
> && \text{(standardization with } a= 0 \text{)} \\
> &= 4.8 + 7.2
> && \text{(multiply)} \\
> &= 12
> && \text{(add)} \\
> \operatorname{ATE}
> &= 14 - 12
> && \text{(definition of the ATE)} \\
> &= 2
> && \text{(subtract)}
> \end{aligned}
> \tag{5.4}$$
>
> Standardization recovers the true [ATE](#def-ate) of 2, whereas the naive contrast in [Example 3.2](#exm-rct-identification-fails) gave 7. Standardization weights both treatment groups’ stratum means by the same [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $L$, the whole population’s, instead of each group’s own distribution of $L$. [Figure 5.1](#fig-standardization) shows both contrasts.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > group_means <- tibble::tribble(
> >   ~weights, ~treatment, ~outcome,
> >   "Each group's own", "Treated", 17,
> >   "Each group's own", "Untreated", 10,
> >   "Whole population's", "Treated", 14,
> >   "Whole population's", "Untreated", 12
> > ) |>
> >   labelled::set_variable_labels(
> >     weights = "Severity mix used as weights",
> >     treatment = "Treatment group",
> >     outcome = "Mean outcome"
> >   )
> >
> > group_means |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(
> >     x = .data$weights,
> >     y = .data$outcome
> >   ) +
> >   ggplot2::geom_point(
> >     ggplot2::aes(shape = .data$treatment),
> >     size = 3
> >   ) +
> >   ggplot2::geom_line(ggplot2::aes(group = .data$weights)) +
> >   ggplot2::geom_text(
> >     ggplot2::aes(label = .data$outcome),
> >     nudge_x = 0.1
> >   )
> > ```
> >
> > [![Mean outcome of the treated and the untreated patients under two sets of weights. With each group's own severity mix, the means are 17 and 10, a gap of 7. With the whole population's mix, they are 14 and 12, a gap of 2.](causal-inference_files/figure-revealjs/standardization-plot-1.png)](causal-inference_files/figure-revealjs/standardization-plot-1.png "Figure 5.1: Mean outcome of the treatment group and the control group in Example 5.1, weighted by each group’s own severity mix and by the whole population’s. The gap shrinks from 7 to the true ATE of 2.")
> >
> > Figure 5.1: Mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of the [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) and the [control group](../chapters/binary-outcome-associations.llms.md#def-control-group) in [Example 5.1](#exm-standardization), weighted by each group’s own severity mix and by the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population)’s. The gap shrinks from 7 to the true [ATE](#def-ate) of 2.

> **NOTE:**
>
> **Corollary 5.1 (The mean potential outcome is identified by adjusting for a set that satisfies the backdoor criterion)** Suppose that a [causal DAG](https://morrison-lab.github.io/cie/causal-diagrams.html#def-dag) correctly describes the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and that the [discrete variables](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ satisfy the [backdoor criterion](#def-backdoor-criterion) for the effect of the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $A$ on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$. Suppose also that [consistency](#def-consistency) and [positivity](#def-positivity) hold. Then for each treatment level $a\in \mathopen{}\left\{0, 1\right\}\mathclose{}$, [Theorem 5.1](#thm-standardization) gives the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) ${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}$ as a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) over $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$:
>
> $${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}} = \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} {{\mathbb{E}\mathopen{}\left[Y \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}} \cdot{\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \tag{5.5}$$

> **NOTE:**
>
> *Proof*. According to [Proposition 4.1](#prp-backdoor-exchangeability), $A$ is [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of $Y(a)$ given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$. [Theorem 5.1](#thm-standardization) assumes [exchangeability](#def-exchangeability), but the steps in [Equation 5.2](#eq-standardization-steps) use it for only one [potential outcome](#def-potential-outcomes) at a time:
>
> $${{\mathbb{E}\mathopen{}\left[Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}} = {{\mathbb{E}\mathopen{}\left[Y(a) \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}}
> \tag{5.6}$$
>
> [Equation 4.4](#eq-backdoor-exchangeability) is enough for [Equation 5.6](#eq-backdoor-adjustment-step). The other steps use [consistency](#def-consistency) and [positivity](#def-positivity), which we assumed.

> **NOTE:**
>
> **Example 5.2 (Adjusting for disease severity)**
>
> In [Example 4.4](#exm-backdoor-severity), disease severity $L$ satisfies the [backdoor criterion](#def-backdoor-criterion), and each severity [stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) holds both treated and untreated patients. [Corollary 5.1](#cor-backdoor-adjustment) therefore applies if [consistency](#def-consistency) holds. [Equation 5.4](#eq-standardization-severity) [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) over $L$ and gives the [ATE](#def-ate), which is 2.
>
> The [empty set](https://morrison-lab.github.io/mcs/chapters/sets.html#def-empty-set) does not satisfy the criterion. Without any adjustment, the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two groups’ [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) is 7, as [Example 3.2](#exm-rct-identification-fails) computes.

## 5.1 Direct standardization (G-computation)

> **NOTE:**
>
> **Definition 5.1 (G-computation estimator, direct standardization estimator)**
>
> Let $Y$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), $A$ the binary [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). Fit a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}}$, and denote its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}})$. The **G-computation estimator**, also called the **direct standardization estimator**, of the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) ${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}$ is the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the fitted values that all $n$ individuals would have at treatment [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $a$, each with their own covariates $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i$ [\[2, Ch. 13\]](#ref-hernan2020causal), [\[29\]](#ref-robins1986new):
>
> $$\widehat{{\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}} \stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^{n} \hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)
> \tag{5.7}$$

> **NOTE:**
>
> **Definition 5.2 (G-computation estimator of the average treatment effect)**
>
> The [G-computation estimator](#def-g-computation-estimator) gives an [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\widehat{{\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}}$ of each [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean). The [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the two estimates in turn estimates the [ATE](#def-ate). This difference is the **G-computation estimator of the ATE** $\widehat{\operatorname{ATE}}$:
>
> $$\widehat{\operatorname{ATE}}\stackrel{\text{def}}{=}\widehat{{\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}}} - \widehat{{\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}}
> \tag{5.8}$$

> **NOTE:**
>
> **Example 5.3 (Type A behavior and blood pressure)**
>
> In the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from the Western Collaborative Group Study (WCGS) [\[14\]](#ref-rosenman1975coronary), let $A$ indicate Type A behavior, and let $Y$ be systolic blood pressure in mm Hg. Let the only [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) in $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ be the age group. We fit a [linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) that has its own [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) for each behavior type in each age group. Then we [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) every man’s blood pressure twice, as if he were Type A and as if he were Type B, and average each set of [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction):
>
> Show R code
>
> ``` downlit
> here::here("Data/wcgs.rda") |> load()
> bp_model <- lm(sbp ~ dibpat * agec, data = wcgs)
> men_as_a <- wcgs |> dplyr::mutate(dibpat = "Type A")
> men_as_b <- wcgs |> dplyr::mutate(dibpat = "Type B")
> bp_mean_a <- predict(bp_model, newdata = men_as_a) |> mean()
> bp_mean_b <- predict(bp_model, newdata = men_as_b) |> mean()
> bp_ate <- bp_mean_a - bp_mean_b
> c(type_a = bp_mean_a, type_b = bp_mean_b, difference = bp_ate)
> #>     type_a     type_b difference 
> #>  129.55792  127.66013    1.89779
> ```
>
> The [G-computation estimate of the ATE](#def-g-computation-ate-estimator) is 1.9 mm Hg. It [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the causal effect of Type A behavior only if age group is the only [confounder](#def-confounder).

> **NOTE:**
>
> **Theorem 5.2 (The G-computation estimate is a weighted average of the fitted stratum means)** Suppose that the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ are [discrete](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv), and let $n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the number of individuals in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$. Then the [G-computation estimator](#def-g-computation-estimator) $\widehat{{\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}}$ is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}})$ at [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $a$, with the [sample proportions](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) of the covariate values as the weights:
>
> $$\widehat{{\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}} = \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}) \cdot\frac{n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}}}{n}
> \tag{5.9}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \widehat{{\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}}
> &= \frac{1}{n}\sum_{i=1}^{n} \hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)
> \\ &\quad \text{(definition of the estimator)}
> \\
> &= \frac{1}{n} \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \sum_{i: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)
> \\ &\quad \text{(group the individuals by covariate value)}
> \\
> &= \frac{1}{n} \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \sum_{i: \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}})
> \\ &\quad \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\text{)}
> \\
> &= \frac{1}{n} \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \cdot\hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}})
> \\ &\quad \text{(add } n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \text{ equal terms)}
> \\
> &= \sum_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}} \hat{\mu}(a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}) \cdot\frac{n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}}}{n}
> \\ &\quad \text{(move } 1/n\text{ inside the sum)}
> \end{aligned}
> \tag{5.10}$$

> **NOTE:**
>
> **Example 5.4 (Weighting the age groups by hand)**
>
> [Table 5.1](#tbl-g-computation-standardization) lists the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the model in [Example 5.3](#exm-g-computation-estimator), with the share of the men in each age group.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > # bp_model is fitted in _exm-g-computation-estimator.qmd
> > bp_strata <- wcgs |>
> >   dplyr::count(agec) |>
> >   dplyr::mutate(share = n / sum(n))
> > strata_as_a <- bp_strata |> dplyr::mutate(dibpat = "Type A")
> > strata_as_b <- bp_strata |> dplyr::mutate(dibpat = "Type B")
> > bp_strata$fit_a <- predict(bp_model, newdata = strata_as_a)
> > bp_strata$fit_b <- predict(bp_model, newdata = strata_as_b)
> > strata_names <- c("Age group", "Men", "Share", "Type A", "Type B")
> > knitr::kable(bp_strata, digits = 3, col.names = strata_names)
> > ```
> >
> > | Age group |  Men | Share |  Type A |  Type B |
> > |:----------|-----:|------:|--------:|--------:|
> > | 35-40     |  543 | 0.172 | 125.904 | 124.599 |
> > | 41-45     | 1091 | 0.346 | 128.042 | 126.217 |
> > | 46-50     |  750 | 0.238 | 130.560 | 128.681 |
> > | 51-55     |  528 | 0.167 | 133.026 | 131.398 |
> > | 56-60     |  242 | 0.077 | 133.917 | 129.714 |
> >
> > Table 5.1: [Fitted mean](../chapters/Linear-models-overview.llms.md#def-fitted-value) systolic blood pressure (mm Hg) by age group and behavior type, with the number and share of the men in each age group
>
> According to [Theorem 5.2](#thm-g-computation-standardization), weighting the fitted values by the shares gives the two [G-computation estimates](#def-g-computation-estimator):
>
> Show R code
>
> ``` downlit
> bp_hand_a <- sum(bp_strata$share * bp_strata$fit_a)
> bp_hand_b <- sum(bp_strata$share * bp_strata$fit_b)
> c(type_a = bp_hand_a, type_b = bp_hand_b)
> #>  type_a  type_b 
> #> 129.558 127.660
> ```
>
> Both numbers agree with [Example 5.3](#exm-g-computation-estimator).

> **NOTE:**
>
> *Remark 5.1* (G-computation estimates the standardized mean). [Equation 5.9](#eq-g-computation-standardization) has the same form as [Equation 5.1](#eq-standardization), with [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) in place of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) quantities. The [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) replace the [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation), and the [sample proportions](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) replace the [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) values.

G-computation is model-based: it relies on the regression model being correctly specified. A misspecified model can produce [biased](https://morrison-lab.github.io/sds/estimation.html#def-bias) causal [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) even if it includes every [confounder](#def-confounder), as [Example 5.7](#exm-linear-adjustment-omitted) shows.

G-computation is easily generalized to:

- Binary outcomes (using [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression))
- [Survival outcomes](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) (using [Cox](../chapters/proportional-hazards-models.llms.md#def-ph-model) or [Weibull](https://morrison-lab.github.io/pds/distributions.html#def-weibull) models)
- Multiple treatments or treatment levels

## 5.2 Regression adjustment in linear models

When the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is [continuous](https://morrison-lab.github.io/sds/data.html#def-continuous-var) and the [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) is linear with no treatment-covariate [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction), G-computation simplifies to the **adjusted treatment coefficient** from a [linear regression](../chapters/Linear-models-overview.llms.md#def-lm-general-form):

> **NOTE:**
>
> **Theorem 5.3 (Without interactions, the treatment coefficient is the average treatment effect)** Suppose that [consistency](#def-consistency), [conditional exchangeability](#def-exchangeability) given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, and [positivity](#def-positivity) hold. Suppose also that the true [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid A, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}$ of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is linear and has no treatment-covariate [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction), for $a\in {\mathopen{}\left\{0, 1\right\}\mathclose{}}$ and every possible $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}}
> = \beta_0 + \beta_Aa+ \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top}}_{1 \times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}}_{p \times 1}
> \tag{5.11}$$
>
> Then the [ATE](#def-ate) is the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_A$ of the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure):
>
> $$\operatorname{ATE}= \beta_A \tag{5.12}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \operatorname{ATE}
> &\stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y(1) - Y(0)\right]\mathclose{}}
> \\ &\quad \text{(definition of ATE)}
> \\&= {\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}
> \\ &\quad \text{(linearity of expectation)}
> \\&= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(1) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(0) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \\&= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(1) \mid A= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(conditional exchangeability)}
> \\&= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid A= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid A= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(consistency)}
> \\&= {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_A\cdot 1 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_A\cdot 0 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}
> \\ &\quad \text{(linear outcome model)}
> \\&= {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_A+ {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\beta_0 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}
> \\ &\quad \text{(multiply by 1 and by 0)}
> \\&= \mathopen{}\left(\beta_0 + \beta_A+ {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}\right)\mathclose{} - \mathopen{}\left(\beta_0 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(linearity of expectation)}
> \\&= \beta_A
> \\ &\quad \text{(subtract the shared terms)}
> \end{aligned}
> \tag{5.13}$$
>
> [Positivity](#def-positivity) makes both [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) in the fourth line defined.

> **NOTE:**
>
> **Example 5.5 (Reading the average effect from one coefficient)** In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata), the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of the untreated patients are 8 (mild) and 18 (severe). Those of the treated patients are 10 (mild) and 20 (severe). One linear model with no [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) gives all four [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean):
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A= a, L= l\right]\mathclose{}}} = 8 + 2 a+ 10 l \tag{5.14}$$
>
> By [Theorem 5.3](#thm-linear-adjustment), the [ATE](#def-ate) is the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the treatment, 2. It is the constant gap between the two lines in [Figure 5.2](#fig-linear-adjustment). [Example 5.1](#exm-standardization) finds the same value by standardizing.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_severity_lines <- function(outcome) {
> >   data.frame(
> >     severity = c(0, 1, 0, 1),
> >     treatment = c("Untreated", "Untreated", "Treated", "Treated"),
> >     outcome = outcome
> >   ) |>
> >     ggplot2::ggplot() +
> >     ggplot2::aes(x = .data$severity, y = .data$outcome) +
> >     ggplot2::geom_line(ggplot2::aes(linetype = .data$treatment)) +
> >     ggplot2::geom_point(size = 2) +
> >     ggplot2::labs(
> >       x = "Severity (0 = mild, 1 = severe)",
> >       y = "Mean outcome",
> >       linetype = NULL
> >     ) +
> >     ggplot2::theme_bw()
> > }
> >
> > plot_severity_lines(c(8, 18, 10, 20))
> > ```
> >
> > [![Two parallel rising lines of mean outcome against severity, from 0 for mild to 1 for severe. The untreated line goes from 8 to 18, and the treated line, 2 higher throughout, goes from 10 to 20.](causal-inference_files/figure-revealjs/linear-adjustment-plot-1.png)](causal-inference_files/figure-revealjs/linear-adjustment-plot-1.png "Figure 5.2: Mean outcome by severity and treatment in Example 5.5. The treated line is 2 higher than the untreated line at both severities.")
> >
> > Figure 5.2: Mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by severity and treatment in [Example 5.5](#exm-linear-adjustment). The treated line is 2 higher than the untreated line at both severities.

> **NOTE:**
>
> **Theorem 5.4 (With interactions, the average treatment effect also depends on the covariate means)** Suppose that [consistency](#def-consistency), [conditional exchangeability](#def-exchangeability) given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, and [positivity](#def-positivity) hold. Suppose also that the true [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid A, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}$ of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is linear, with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between the treatment and each [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors), for $a\in {\mathopen{}\left\{0, 1\right\}\mathclose{}}$ and every possible $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A= a, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right]\mathclose{}}}
> = \beta_0 + \beta_Aa
> + \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top}}_{1 \times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}}_{p \times 1}
> + a\underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top}}_{1 \times p} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}}_{p \times 1}
> \tag{5.15}$$
>
> Then the [ATE](#def-ate) is the treatment effect at the covariates’ [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}$:
>
> $$\operatorname{ATE}
> = \beta_A+ \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top}}_{1 \times p} \underbrace{{\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}_{p \times 1}
> \tag{5.16}$$

> **NOTE:**
>
> *Proof*. The steps before the model for the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) are the same as in [Equation 5.13](#eq-linear-adjustment-steps):
>
> $$\begin{aligned}
> \operatorname{ATE}
> &\stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y(1) - Y(0)\right]\mathclose{}}
> \\ &\quad \text{(definition of ATE)}
> \\&= {\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}
> \\ &\quad \text{(linearity of expectation)}
> \\&= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(1) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(0) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \\&= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(1) \mid A= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(0) \mid A= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(conditional exchangeability)}
> \\&= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid A= 1, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid A= 0, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(consistency)}
> \\&= {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_A\cdot 1 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}} + 1 \cdot {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}
> \\&\quad - {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_A\cdot 0 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}} + 0 \cdot {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}
> \\ &\quad \text{(outcome model with interactions)}
> \\&= {\mathbb{E}\mathopen{}\left[\beta_0 + \beta_A+ {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[\beta_0 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}
> \\ &\quad \text{(multiply by 1 and by 0)}
> \\&= \mathopen{}\left(\beta_0 + \beta_A+ {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top} {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}\right)\mathclose{} - \mathopen{}\left(\beta_0 + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_L}^{\top} {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(linearity of expectation)}
> \\&= \beta_A+ {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}_{AL}}^{\top} {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}
> \\ &\quad \text{(subtract the shared terms)}
> \end{aligned}
> \tag{5.17}$$
>
> [Positivity](#def-positivity) makes both [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) in the fourth line defined.

> **NOTE:**
>
> **Example 5.6 (A treatment with a larger effect in severe patients)** Change the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata) in one way: suppose that the severe patients would have a [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of 30 with treatment, instead of 20. The treatment now adds 2 in mild patients and 12 in severe patients. The model needs an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between treatment and severity:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid A= a, L= l\right]\mathclose{}}} = 8 + 2 a+ 10 l+ 10 al \tag{5.18}$$
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the treatment, 2, is now the effect in mild patients only. A [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) 0.4 of the patients are severe, so ${\mathbb{E}\mathopen{}\left[L\right]\mathclose{}} = 0.4$. By [Theorem 5.4](#thm-linear-adjustment-interaction):
>
> $$\begin{aligned}
> \operatorname{ATE}
> &= 2 + 10 \cdot 0.4
> && \text{(coefficients and mean severity)}
> \\&= 2 + 4
> && \text{(multiply)}
> \\&= 6
> && \text{(add)}
> \end{aligned}
> \tag{5.19}$$
>
> [Figure 5.3](#fig-linear-adjustment-interaction) shows this effect as the gap between the two lines at the mean severity.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_severity_lines(c(8, 18, 10, 30)) +
> >   ggplot2::annotate("segment", x = 0.4, y = 12, yend = 18, linewidth = 1) +
> >   ggplot2::annotate("text", x = 0.42, y = 15, label = "ATE = 6", hjust = 0)
> > ```
> >
> > [![Two rising lines of mean outcome against severity, from 0 for mild to 1 for severe. The untreated line goes from 8 to 18 and the treated line from 10 to 30. A vertical segment at severity 0.4 joins the lines, from 12 to 18, and is labeled as an average treatment effect of 6.](causal-inference_files/figure-revealjs/linear-adjustment-interaction-plot-1.png)](causal-inference_files/figure-revealjs/linear-adjustment-interaction-plot-1.png "Figure 5.3: Mean outcome by severity and treatment in Example 5.6. The average treatment effect is the gap between the lines at the mean severity, 0.4.")
> >
> > Figure 5.3: Mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by severity and treatment in [Example 5.6](#exm-linear-adjustment-interaction). The [average treatment effect](#def-ate) is the gap between the lines at the mean severity, 0.4.

> **NOTE:**
>
> **Example 5.7 (Leaving out an interaction that the model needs)** Suppose that we fit the model in [Equation 5.11](#eq-linear-adjustment) to the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 5.6](#exm-linear-adjustment-interaction), where the treatment has an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) with severity. We compare its treatment [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) with the result of [G-computation](#sec-causal-g-computation):
>
> Show R code
>
> ``` downlit
> severity_cells <- data.frame(
>   severe = c(0, 1, 0, 1),
>   treated = c(0, 0, 1, 1),
>   patients = c(480, 120, 120, 280),
>   outcome = c(8, 18, 10, 30)
> )
> fit_without <- lm(
>   outcome ~ treated + severe,
>   data = severity_cells,
>   weights = patients
> )
> fit_with <- lm(
>   outcome ~ treated * severe,
>   data = severity_cells,
>   weights = patients
> )
>
> gcomp_ate <- function(fit, cells) {
>   treated <- predict(fit, transform(cells, treated = 1))
>   untreated <- predict(fit, transform(cells, treated = 0))
>   weighted.mean(treated - untreated, cells$patients)
> }
>
> data.frame(
>   model = c("Without interaction", "With interaction"),
>   coefficient = c(coef(fit_without)[["treated"]], coef(fit_with)[["treated"]]),
>   g_computation = c(
>     gcomp_ate(fit_without, severity_cells),
>     gcomp_ate(fit_with, severity_cells)
>   )
> ) |>
>   knitr::kable(
>     digits = 1,
>     col.names = c("Model", "Treatment coefficient", "G-computation")
>   )
> ```
>
> | Model               | Treatment coefficient | G-computation |
> |:--------------------|----------------------:|--------------:|
> | Without interaction |                   6.7 |           6.7 |
> | With interaction    |                   2.0 |           6.0 |
>
> In this table, only G-computation with the interaction in the model gives the [ATE](#def-ate), 6. Without the interaction, the treatment coefficient and G-computation agree with each other, but both are wrong. The model without the interaction makes the lines parallel, as [Figure 5.4](#fig-linear-adjustment-omitted) shows, so it cannot fit all four [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_severity_lines(fitted(fit_without)) +
> >   ggplot2::geom_point(
> >     data = severity_cells,
> >     ggplot2::aes(x = severe, y = outcome),
> >     shape = 1,
> >     size = 4
> >   )
> > ```
> >
> > [![Two parallel rising fitted lines of mean outcome against severity, 6.7 apart, with open circles at the four true means. The treated line is too high for mild patients and too low for severe patients, and the untreated line is too low for mild patients and too high for severe patients.](causal-inference_files/figure-revealjs/linear-adjustment-omitted-plot-1.png)](causal-inference_files/figure-revealjs/linear-adjustment-omitted-plot-1.png "Figure 5.4: Fitted means without the interaction (lines) and true means (rings) in Example 5.7.")
> >
> > Figure 5.4: [Fitted means](../chapters/Linear-models-overview.llms.md#def-fitted-value) without the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) (lines) and true [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) (rings) in [Example 5.7](#exm-linear-adjustment-omitted).

The regression adjustment estimator for the [ATE](#def-ate) is equivalent to [G-computation](#sec-causal-g-computation) when the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) model is linear and has no treatment-covariate [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction). When the model has interactions, the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) alone is the treatment effect only where every interacting [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is 0. G-computation takes the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the treatment effect over the covariates, so it still [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the ATE, which [Theorem 5.4](#thm-linear-adjustment-interaction) gives. We recommend G-computation for models with interactions.

## 5.3 Example: regression adjustment for LDL in HERS

The HERS diagram in [Figure 4.5](#fig-hers-dag) shows that `LDL` and `HDL` during the trial are [mediators](#def-mediator) of the HT → CHD pathway. We should not adjust for them when we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the effect of HT on CHD through all pathways.

To estimate the effect of HT on LDL itself, we use a separate [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) with year 1 LDL as the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), as in [Table 4.4](#tbl-hers-ldl-adj). [G-computation](#sec-causal-g-computation) uses that model to [predict](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) each woman’s year 1 LDL twice, once with HT and once with placebo:

Show R code

``` downlit
ldl_gcomp <- sapply(
  c(HT = "HT", Placebo = "Placebo"),
  \(treatment, model, data) {
    data$HT <- treatment
    mean(predict(model, data))
  },
  model = model_ldl_adj,
  data = hers_ldl
)
ldl_gcomp
#>      HT Placebo 
#> 124.470 140.027
```

Subtracting the second [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) from the first gives -15.56 mg/dL. The HT [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Table 4.4](#tbl-hers-ldl-adj) is the same number, -15.56 mg/dL, because the model is linear and has no [interactions](../chapters/Intro-to-GLMs.llms.md#def-interaction) with treatment.

## 5.4 Measurement error

Regression adjustment treats the recorded values of the exposure, the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and the [confounders](#def-confounder) as the true values. Many epidemiologic variables are recorded with error, such as a person’s usual blood pressure, cholesterol, or diet.

### 5.4.1 Error in a predictor

> **NOTE:**
>
> **Definition 5.3 (Population least squares slope)** Let $X$ be a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) and let $Y$ be an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). The **population least squares slope** of $Y$ on $X$ is the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) of $X$ and $Y$ divided by the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $X$ [\[30\]](#ref-wiktionary_population), [\[31\]](#ref-wiktionary_least_squares), [\[32\]](#ref-wiktionary_slope):
>
> $$\beta_X\stackrel{\text{def}}{=}\frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} \tag{5.20}$$

> **NOTE:**
>
> **Example 5.8 (Glucose and body mass index in HERS)**
>
> Show R code
>
> ``` downlit
> hers_me <-
>   rmb::hers |>
>   haven::zap_labels() |>
>   dplyr::filter(diabetes == 0, !is.na(BMI), !is.na(glucose))
> bmi_cov <- cov(hers_me$BMI, hers_me$glucose)
> bmi_var <- var(hers_me$BMI)
> bmi_slope <- bmi_cov / bmi_var
> ```
>
> We treat the 2,030 women in HERS who did not have diabetes as a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), with fasting glucose (mg/dL) as the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) and body mass index (BMI, kg/m²) as the [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors).
>
> The [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is 12.89 and the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of BMI is 26.43, so the [slope](#def-population-slope) is $12.89 / 26.43 = 0.488$ mg/dL per kg/m². [Figure 5.5](#fig-population-slope) shows the line with that slope.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_me |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = BMI, y = glucose) +
> >   ggplot2::geom_point(alpha = 0.2) +
> >   ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
> >   ggplot2::labs(x = "BMI (kg/m²)", y = "Fasting glucose (mg/dL)")
> > ```
> >
> > [![Scatterplot of fasting glucose, mostly 75 to 125 mg/dL, against BMI, about 15 to 55, for 2,030 women. The points are widely scattered around a line that rises gently, by about 5 mg/dL for every 10 units of BMI.](causal-inference_files/figure-revealjs/population-slope-plot-1.png)](causal-inference_files/figure-revealjs/population-slope-plot-1.png "Figure 5.5: Fasting glucose and BMI for the HERS women without diabetes, with the least squares line.")
> >
> > Figure 5.5: Fasting glucose and BMI for the HERS women without diabetes, with the [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line.

> **NOTE:**
>
> **Definition 5.4 (Classical measurement error)** Let $X$ be the true value of a variable and let $W$ be its measured value. The measurement has **classical measurement error** if there is a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $U$, with mean 0 and [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $X$, such that:
>
> $$W = X+ U \tag{5.21}$$
>
> [\[33\]](#ref-berglund2012regression), [\[34\]](#ref-wiktionary_classical), [\[35\]](#ref-wiktionary_measurement_error).

> **NOTE:**
>
> **Example 5.9 (A noisy measurement of body mass index)** Suppose that the BMI values in HERS are the true values, and that a study records BMI with an [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) error that has mean 0 and [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 5 kg/m². We simulate the measured values:
>
> Show R code
>
> ``` downlit
> set.seed(391)
> hers_me <-
>   hers_me |>
>   dplyr::mutate(
>     BMI_noisy = BMI + rnorm(dplyr::n(), sd = 5),
>     glucose_noisy = glucose + rnorm(dplyr::n(), sd = 10)
>   )
> first_bmi <- round(hers_me$BMI[1], 1)
> first_bmi_noisy <- round(hers_me$BMI_noisy[1], 1)
> ```
>
> The first woman has a true BMI of 23.7 and a measured BMI of 21.8, so her error is $21.8 - 23.7 = -1.9$. [Figure 5.6](#fig-classical-error) shows that the errors are centered at 0 for every true BMI.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_me |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = BMI, y = BMI_noisy) +
> >   ggplot2::geom_point(alpha = 0.2) +
> >   ggplot2::geom_abline(slope = 1, intercept = 0, colour = "blue") +
> >   ggplot2::labs(x = "True BMI (kg/m²)", y = "Measured BMI (kg/m²)")
> > ```
> >
> > [![Scatterplot of measured BMI against true BMI. The points form a band about 20 units tall around the line where the two are equal, and the band has the same height at every common value of true BMI.](causal-inference_files/figure-revealjs/classical-error-plot-1.png)](causal-inference_files/figure-revealjs/classical-error-plot-1.png "Figure 5.6: Measured BMI against true BMI, with simulated classical measurement error. On the line, the measured value and the true value are the same.")
> >
> > Figure 5.6: Measured BMI against true BMI, with simulated [classical measurement error](#def-classical-error). On the line, the measured value and the true value are the same.

> **NOTE:**
>
> **Definition 5.5 (Regression dilution bias)** Let $\beta_X$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [population least squares slope](#def-population-slope) of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ on a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$. Let $\beta_W$ denote the [slope of](#def-population-slope) $Y$ on a measured value $W$ of $X$. The **regression dilution bias** (also called **attenuation bias**) of $W$ is the [slope](#def-population-slope) for the measured value minus the slope for the true value [\[36\]](#ref-wikipedia_regression_dilution), [\[37\]](#ref-wiktionary_bias):
>
> $$\delta \stackrel{\text{def}}{=}\beta_W - \beta_X \tag{5.22}$$
>
> [\[33\]](#ref-berglund2012regression).

> **NOTE:**
>
> **Example 5.10 (Glucose and noisy body mass index)**
>
> Show R code
>
> ``` downlit
> noisy_slope <- cov(hers_me$BMI_noisy, hers_me$glucose) /
>   var(hers_me$BMI_noisy)
> ```
>
> The [slope of](#def-population-slope) glucose on true BMI is 0.488 mg/dL per kg/m² ([Example 5.8](#exm-population-slope)). The slope of glucose on the measured BMI from [Example 5.9](#exm-classical-error) is 0.260, so the [regression dilution bias](#def-regression-dilution) is $0.260 - 0.488 = -0.228$. [Figure 5.7](#fig-regression-dilution) shows why the line becomes flatter: the errors spread the dots sideways, while each woman’s glucose stays the same.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_me |>
> >   dplyr::select(glucose, `True BMI` = BMI, `Measured BMI` = BMI_noisy) |>
> >   tidyr::pivot_longer(-glucose, names_to = "version", values_to = "value") |>
> >   dplyr::mutate(
> >     version = factor(version, levels = c("True BMI", "Measured BMI"))
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = value, y = glucose) +
> >   ggplot2::geom_point(alpha = 0.15) +
> >   ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
> >   ggplot2::facet_wrap(~version) +
> >   ggplot2::labs(x = "BMI (kg/m²)", y = "Fasting glucose (mg/dL)")
> > ```
> >
> > [![Two scatterplots of fasting glucose, against true BMI and against measured BMI. The points in the measured panel spread over a wider range of BMI, and the line in that panel is about half as steep.](causal-inference_files/figure-revealjs/regression-dilution-plot-1.png)](causal-inference_files/figure-revealjs/regression-dilution-plot-1.png "Figure 5.7: Fasting glucose against true BMI and against measured BMI, with least squares lines.")
> >
> > Figure 5.7: Fasting glucose against true BMI and against measured BMI, with [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) lines.

> **NOTE:**
>
> **Definition 5.6 (Reliability ratio)**
>
> Let $W$ be a measured value of a variable $X$. The **reliability ratio** of $W$ is the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the true value divided by the variance of the measured value [\[38\]](#ref-wiktionary_reliability), [\[39\]](#ref-wiktionary_ratio):
>
> $$\lambda \stackrel{\text{def}}{=}\frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}} \tag{5.23}$$
>
> [\[33\]](#ref-berglund2012regression).

> **NOTE:**
>
> **Lemma 5.1 (The reliability ratio is at most 1)** Suppose that a measured value $W = X+ U$ has [classical measurement error](#def-classical-error). Then its [reliability ratio](#def-reliability-ratio) is:
>
> $$\lambda = \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(U\right)\mathclose{}}} \tag{5.24}$$
>
> This [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is at most 1. It equals 1 when there is no error, and it gets closer to 0 as the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the error, ${\operatorname{Var}\mathopen{}\left(U\right)\mathclose{}}$, grows.

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \lambda
> &= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}} && \text{(definition)}
> \\&= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X+ U\right)\mathclose{}}} && \text{(classical error)}
> \\&= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(U\right)\mathclose{}}} && \text{(independence)}
> \end{aligned}
> \tag{5.25}$$
>
> The last step uses the fact that $X$ and $U$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). A [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is never negative, so the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) is at least as large as the [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator).

> **NOTE:**
>
> **Example 5.11 (Reliability of the noisy body mass index)**
>
> Show R code
>
> ``` downlit
> bmi_noisy_var <- var(hers_me$BMI_noisy)
> bmi_reliability <- bmi_var / bmi_noisy_var
> ```
>
> The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of true BMI is 26.43 and the variance of measured BMI in [Example 5.9](#exm-classical-error) is 48.86, so the [reliability ratio](#def-reliability-ratio) is $26.43 / 48.86 = 0.541$. [Figure 5.8](#fig-reliability-ratio) shows [Equation 5.24](#eq-reliability-ratio-error) for other sizes of error. Its value at a [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of 5 is 0.514, because the simulated errors have a variance slightly different from 25 and are not exactly [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with BMI.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tibble::tibble(
> >   error_sd = seq(0, 15, by = 0.1),
> >   reliability = var(hers_me$BMI) / (var(hers_me$BMI) + error_sd^2)
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = error_sd, y = reliability) +
> >   ggplot2::geom_line() +
> >   ggplot2::ylim(0, 1) +
> >   ggplot2::labs(
> >     x = "Standard deviation of the error (kg/m²)",
> >     y = "Reliability ratio"
> >   )
> > ```
> >
> > [![Curve of the reliability ratio against the standard deviation of the error, from 0 to 15 kg/m². It starts at 1, falls through about 0.5 at a standard deviation of 5, and reaches about 0.1 at 15.](causal-inference_files/figure-revealjs/reliability-ratio-plot-1.png)](causal-inference_files/figure-revealjs/reliability-ratio-plot-1.png "Figure 5.8: Reliability ratio of measured BMI against the standard deviation of the error, when the variance of true BMI is 26.43.")
> >
> > Figure 5.8: [Reliability ratio](#def-reliability-ratio) of measured BMI against the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the error, when the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of true BMI is 26.43.

> **NOTE:**
>
> **Theorem 5.5 (Classical error multiplies the slope by the reliability ratio)** Let $W$ be a measured value of $X$ with [classical measurement error](#def-classical-error) $U$ and [reliability ratio](#def-reliability-ratio) $\lambda$. If $U$ is also [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$, then the [population least squares slope](#def-population-slope) of $Y$ on $W$ is the reliability ratio times the [slope of](#def-population-slope) $Y$ on $X$:
>
> $$\beta_W = \lambda \beta_X \tag{5.26}$$

> **NOTE:**
>
> *Proof*. Adding $U$ to $X$ does not change the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) with $Y$:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(W, Y\right)\mathclose{}}
> &= {\operatorname{Cov}\mathopen{}\left(X+ U, Y\right)\mathclose{}} && \text{(classical error)}
> \\&= {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(U, Y\right)\mathclose{}} && \text{(covariance of a sum)}
> \\&= {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}} + 0 && \text{(independence)}
> \\&= {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}} && \text{(adding 0)}
> \end{aligned}
> \tag{5.27}$$
>
> Adding $U$ to $X$ does change the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), which is the [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) of the [slope](#def-population-slope):
>
> $$\begin{aligned}
> \beta_W
> &= \frac{{\operatorname{Cov}\mathopen{}\left(W, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}} && \text{(definition of the slope)}
> \\&= \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}} && \text{(covariance unchanged)}
> \\&= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}} \cdot \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} && \text{(times ${\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} / {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}$)}
> \\&= \lambda \cdot \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} && \text{(definition of $\lambda$)}
> \\&= \lambda \beta_X&& \text{(definition of $\beta_X$)}
> \end{aligned}
> \tag{5.28}$$

> **NOTE:**
>
> **Example 5.12 (Predicting and correcting the flatter slope)** By [Lemma 5.1](#lem-reliability-ratio), the [reliability ratio](#def-reliability-ratio) is at most 1, so classical error moves the [slope](#def-population-slope) toward 0.
>
> The reliability ratio of measured BMI is 0.541 ([Example 5.11](#exm-reliability-ratio)), so [Theorem 5.5](#thm-regression-dilution) gives a [slope of](#def-population-slope) $0.541 \times 0.488 = 0.264$ for measured BMI. The simulated [slope](#def-population-slope) is 0.260, which differs slightly because the simulated errors are not exactly [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) with BMI and glucose.
>
> A study that knew only the measured values and the reliability ratio could correct its slope by dividing: $0.260 / 0.541 = 0.481$, close to the slope of 0.488 for true BMI. [Figure 5.9](#fig-regression-dilution-factor) repeats the comparison with new simulated errors of different sizes.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > set.seed(391)
> > dilution_slope <- function(error_sd, x, y) {
> >   noisy_x <- x + rnorm(length(x), sd = error_sd)
> >   cov(noisy_x, y) / var(noisy_x)
> > }
> > dilution_curve <- function(error_sd, x, y) {
> >   cov(x, y) / (var(x) + error_sd^2)
> > }
> > bmi_glucose <- list(x = hers_me$BMI, y = hers_me$glucose)
> > tibble::tibble(
> >   error_sd = 0:15,
> >   slope = vapply(
> >     error_sd,
> >     dilution_slope,
> >     numeric(1),
> >     x = bmi_glucose$x,
> >     y = bmi_glucose$y
> >   )
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = error_sd, y = slope) +
> >   ggplot2::geom_function(
> >     fun = dilution_curve,
> >     args = bmi_glucose,
> >     colour = "blue"
> >   ) +
> >   ggplot2::geom_point() +
> >   ggplot2::expand_limits(y = 0) +
> >   ggplot2::labs(
> >     x = "Standard deviation of the error (kg/m²)",
> >     y = "Slope (mg/dL per kg/m²)"
> >   )
> > ```
> >
> > [![Slope of glucose on measured BMI against the standard deviation of the error, from 0 to 15 kg/m². A curve falls from 0.49 to about 0.05, and sixteen simulated points lie close to it.](causal-inference_files/figure-revealjs/regression-dilution-factor-plot-1.png)](causal-inference_files/figure-revealjs/regression-dilution-factor-plot-1.png "Figure 5.9: Slope of glucose on measured BMI for errors of different sizes. Dots are simulated slopes, one for each size of error. The curve is the slope from Theorem 5.5.")
> >
> > Figure 5.9: [Slope of](#def-population-slope) glucose on measured BMI for errors of different sizes. Dots are simulated [slopes](#def-population-slope), one for each size of error. The curve is the slope from [Theorem 5.5](#thm-regression-dilution).

### 5.4.2 Error in the outcome

> **NOTE:**
>
> **Theorem 5.6 (The slope does not change when the outcome has classical error)** Let $X$ be a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), let $Y$ be an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and let $Y^* = Y+ V$ be a measured value of $Y$ with [classical measurement error](#def-classical-error) $V$. If $V$ is also [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $X$, then the [population least squares slope](#def-population-slope) of $Y^*$ on $X$ is equal to the [slope of](#def-population-slope) $Y$ on $X$:
>
> $$\frac{{\operatorname{Cov}\mathopen{}\left(X, Y^*\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} = \beta_X \tag{5.29}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \frac{{\operatorname{Cov}\mathopen{}\left(X, Y^*\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> &= \frac{{\operatorname{Cov}\mathopen{}\left(X, Y+ V\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} && \text{(classical error)}
> \\&= \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(X, V\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} && \text{(covariance of a sum)}
> \\&= \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}} + 0}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} && \text{(independence)}
> \\&= \frac{{\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}} && \text{(adding 0)}
> \\&= \beta_X&& \text{(definition of $\beta_X$)}
> \end{aligned}
> \tag{5.30}$$

> **NOTE:**
>
> **Example 5.13 (Noisy glucose measurements)**
>
> Show R code
>
> ``` downlit
> glucose_fit <-
>   coef(summary(lm(glucose ~ BMI, data = hers_me)))["BMI", ]
> glucose_noisy_fit <-
>   coef(summary(lm(glucose_noisy ~ BMI, data = hers_me)))["BMI", ]
> ```
>
> We now leave BMI alone, and add an [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) error with [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) 10 mg/dL to each glucose value. The [slope of](#def-population-slope) measured glucose on BMI is 0.504, close to the slope of 0.488 for true glucose. The errors make the [slope](#def-population-slope) less precise: its [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) is 0.059 instead of 0.041. [Figure 5.10](#fig-outcome-error) shows that the errors spread the dots up and down, which leaves the steepness of the line almost unchanged.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_me |>
> >   dplyr::select(
> >     BMI,
> >     `True glucose` = glucose,
> >     `Measured glucose` = glucose_noisy
> >   ) |>
> >   tidyr::pivot_longer(-BMI, names_to = "version", values_to = "value") |>
> >   dplyr::mutate(
> >     version = factor(version, levels = c("True glucose", "Measured glucose"))
> >   ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = BMI, y = value) +
> >   ggplot2::geom_point(alpha = 0.15) +
> >   ggplot2::geom_smooth(method = "lm", formula = y ~ x, se = FALSE) +
> >   ggplot2::facet_wrap(~version) +
> >   ggplot2::labs(x = "BMI (kg/m²)", y = "Fasting glucose (mg/dL)")
> > ```
> >
> > [![Two scatterplots against BMI, of true glucose and of measured glucose. The points in the measured panel spread over a wider range of glucose, and the lines in the two panels have almost the same slope.](causal-inference_files/figure-revealjs/outcome-error-plot-1.png)](causal-inference_files/figure-revealjs/outcome-error-plot-1.png "Figure 5.10: True glucose and measured glucose against BMI, with least squares lines.")
> >
> > Figure 5.10: True glucose and measured glucose against BMI, with [least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) lines.

### 5.4.3 Repeated measurements

> **NOTE:**
>
> **Theorem 5.7 (The correlation between repeated measurements equals the reliability ratio)** Let $W_1 = X+ U_1$ and $W_2 = X+ U_2$ be two measurements of the same variable $X$ with [classical measurement error](#def-classical-error). If $U_1$ and $U_2$ are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of each other and have the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), then the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between the two measurements is equal to the [reliability ratio](#def-reliability-ratio) of each one:
>
> $${\operatorname{Cor}\mathopen{}\left(W_1, W_2\right)\mathclose{}} = \lambda \tag{5.31}$$

> **NOTE:**
>
> *Proof*. $W_1$ and $W_2$ share only the true value $X$:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(W_1, W_2\right)\mathclose{}}
> &= {\operatorname{Cov}\mathopen{}\left(X+ U_1, X+ U_2\right)\mathclose{}} && \text{(classical error)}
> \\&= {\operatorname{Cov}\mathopen{}\left(X, X\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(X, U_2\right)\mathclose{}} && \text{(covariance of sums)}
> \\&\quad + {\operatorname{Cov}\mathopen{}\left(U_1, X\right)\mathclose{}} + {\operatorname{Cov}\mathopen{}\left(U_1, U_2\right)\mathclose{}}
> \\&= {\operatorname{Cov}\mathopen{}\left(X, X\right)\mathclose{}} + 0 + 0 + 0 && \text{(independence)}
> \\&= {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} && \text{(covariance with itself)}
> \end{aligned}
> \tag{5.32}$$
>
> The errors have the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), so $W_1$ and $W_2$ also have the same variance, which we [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) ${\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}$:
>
> $$\begin{aligned}
> {\operatorname{Cor}\mathopen{}\left(W_1, W_2\right)\mathclose{}}
> &= \frac{{\operatorname{Cov}\mathopen{}\left(W_1, W_2\right)\mathclose{}}}{\sqrt{{\operatorname{Var}\mathopen{}\left(W_1\right)\mathclose{}} {\operatorname{Var}\mathopen{}\left(W_2\right)\mathclose{}}}} && \text{(definition of correlation)}
> \\&= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{\sqrt{{\operatorname{Var}\mathopen{}\left(W_1\right)\mathclose{}} {\operatorname{Var}\mathopen{}\left(W_2\right)\mathclose{}}}} && \text{(shared true value)}
> \\&= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{\sqrt{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}} {\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}}} && \text{(equal variances)}
> \\&= \frac{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(W\right)\mathclose{}}} && \text{(square root of a square)}
> \\&= \lambda && \text{(definition of $\lambda$)}
> \end{aligned}
> \tag{5.33}$$

> **NOTE:**
>
> **Example 5.14 (Repeated HDL cholesterol measurements in HERS)**
>
> Show R code
>
> ``` downlit
> hers_hdl <-
>   rmb::hers |>
>   haven::zap_labels() |>
>   dplyr::filter(HT == 0, !is.na(HDL), !is.na(HDL1))
> hdl_cor <- cor(hers_hdl$HDL, hers_hdl$HDL1)
> ```
>
> HERS measured HDL cholesterol at baseline and again after one year. We use the 1,314 women in the placebo group who had both measurements, because hormone therapy could have changed HDL in the other group.
>
> The [standard deviations](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) at the two visits are almost equal (13.2 and 13.1 mg/dL), as [Theorem 5.7](#thm-reliability-correlation) requires. The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between the visits is 0.75 ([Figure 5.11](#fig-reliability-correlation)), so the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [reliability ratio](#def-reliability-ratio) of one HDL measurement is 0.75. This [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) assumes that each woman’s usual HDL did not change during the year, and that the errors at the two visits are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). By [Theorem 5.5](#thm-regression-dilution), if the errors are also independent of an [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), then the [slope of](#def-population-slope) that outcome on a single HDL measurement would be about three quarters of the [slope](#def-population-slope) on usual HDL. Dividing by 0.75 would correct it.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_hdl |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = HDL, y = HDL1) +
> >   ggplot2::geom_point(alpha = 0.2) +
> >   ggplot2::geom_abline(slope = 1, intercept = 0, colour = "blue") +
> >   ggplot2::labs(x = "HDL at baseline (mg/dL)", y = "HDL at year 1 (mg/dL)")
> > ```
> >
> > [![Scatterplot of HDL at year 1 against HDL at baseline for 1,314 women. Most values are between 25 and 90 mg/dL. The points form an upward-sloping cloud around the line where the two are equal, with many differences of 10 mg/dL or more.](causal-inference_files/figure-revealjs/reliability-correlation-plot-1.png)](causal-inference_files/figure-revealjs/reliability-correlation-plot-1.png "Figure 5.11: HDL cholesterol at baseline and after one year in the HERS placebo group. On the line, the two measurements are equal.")
> >
> > Figure 5.11: HDL cholesterol at baseline and after one year in the HERS placebo group. On the line, the two measurements are equal.

> **NOTE:**
>
> *Remark 5.2* (Several predictors with error). [Theorem 5.5](#thm-regression-dilution) is about a model with one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). In a model with several predictors, classical error does not always move a [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) toward 0: “attenuation is not generally guaranteed in multivariable models – even with only [random](https://morrison-lab.github.io/pds/notation.html#def-random) error” [\[40\]](#ref-shaw2018epidemiologic). Dividing a coefficient from such a model by a [reliability ratio](#def-reliability-ratio) can therefore give the wrong answer. Frost and Thompson [\[41\]](#ref-frost2000correcting) compare methods for correcting the [slope](#def-population-slope) when there is one predictor.

# 6 Propensity Score Methods

**Propensity score methods** are an alternative approach to [confounding](#def-confounding-obs) adjustment in [observational studies](#sec-causal-observational). They replace adjustment for a high-dimensional [confounder](#def-confounder) set $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ with adjustment for a single scalar summary: the propensity score.

> **NOTE:**
>
> **Definition 6.1 (Propensity score)** The **propensity score** is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ of [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), given the [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[2, p. 103\]](#ref-hernan2020causal), [\[42\]](#ref-wikipedia_propensity_score):
>
> $$e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}} \tag{6.1}$$

> **NOTE:**
>
> **Example 6.1 (Propensity scores in the severity example)**
>
> In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata), the [propensity score](#def-propensity-score) takes two values. For non-severe patients it is:
>
> $$\begin{aligned}
> e(0) &= {{\Pr\mathopen{}\left(A= 1 \mid L= 0\right)\mathclose{}}}
> && \text{(definition of the propensity score)}
> \\ &= \frac{120}{600}
> && \text{(120 of the 600 patients are treated)}
> \\ &= 0.2
> && \text{(divide)}
> \end{aligned}
> \tag{6.2}$$
>
> For severe patients it is:
>
> $$\begin{aligned}
> e(1) &= {{\Pr\mathopen{}\left(A= 1 \mid L= 1\right)\mathclose{}}}
> && \text{(definition of the propensity score)}
> \\ &= \frac{280}{400}
> && \text{(280 of the 400 patients are treated)}
> \\ &= 0.7
> && \text{(divide)}
> \end{aligned}
> \tag{6.3}$$
>
> A severe patient is $0.7 / 0.2 = 3.5$ times as likely to be treated as a non-severe patient.

> **NOTE:**
>
> **Definition 6.2 (Balancing score)**
>
> A **balancing score** is a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) $b(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ such that, given that function, the treatment is [conditionally independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of the covariates [\[43\]](#ref-rosenbaum1983central): $A\perp\!\!\!\perp\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\mid b(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$.

> **NOTE:**
>
> **Example 6.2 (Two covariate patterns with the same propensity score)** Consider a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of 1000 patients with two binary [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors), severity and age:
>
> | Severity | Age        | Patients | Treated | Propensity score |
> |:---------|:-----------|---------:|--------:|-----------------:|
> | Mild     | Under 65   |      300 |      60 |              0.2 |
> | Mild     | 65 or over |      300 |     150 |              0.5 |
> | Severe   | Under 65   |      200 |     100 |              0.5 |
> | Severe   | 65 or over |      200 |     160 |              0.8 |
>
> Mild patients aged 65 or over and severe patients under 65 both have a [propensity score](#def-propensity-score) of 0.5. Among the patients with that score, 60% of the treated are mild, and so are 60% of the untreated, as the right panel of [Figure 6.1](#fig-balancing-score) shows. Each of the other two scores belongs to a single [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), so the treated and the untreated patients with that score are alike too. The propensity score is therefore a [balancing score](#def-balancing-score) in this population.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > balance_panels <- list(
> >   "All patients" = balance_patients,
> >   "Mild patients" = balance_mild,
> >   "Propensity score 0.5" = balance_half
> > )
> > balance_shares <-
> >   dplyr::bind_rows(balance_panels, .id = "panel") |>
> >   dplyr::mutate(pattern = paste(severity, tolower(age), sep = ", ")) |>
> >   tidyr::pivot_longer(c(treated, untreated), names_to = "arm") |>
> >   dplyr::mutate(share = value / sum(value), .by = c(panel, arm))
> >
> > balance_shares |>
> >   dplyr::filter(panel != "Mild patients") |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = arm, y = share, fill = pattern) +
> >   ggplot2::geom_col(width = 0.6) +
> >   ggplot2::facet_wrap(ggplot2::vars(panel)) +
> >   ggplot2::scale_y_continuous(labels = scales::percent) +
> >   ggplot2::labs(x = NULL, y = "Share of the group", fill = NULL)
> > ```
> >
> > [![Stacked bars of the mix of covariate patterns among treated and untreated patients, in two panels. Among all patients, the two bars differ. Among patients with a propensity score of 0.5, the two bars are the same.](causal-inference_files/figure-revealjs/balancing-score-plot-1.png)](causal-inference_files/figure-revealjs/balancing-score-plot-1.png "Figure 6.1: Mix of severity and age among treated and untreated patients in Example 6.2. The two bars match in the right panel only.")
> >
> > Figure 6.1: Mix of severity and age among treated and untreated patients in [Example 6.2](#exm-balancing-score). The two bars match in the right panel only.

> **NOTE:**
>
> **Example 6.3 (Severity alone is not a balancing score)** In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 6.2](#exm-balancing-score), severity is also a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). Among the mild patients in [Figure 6.2](#fig-not-balancing-score), though, 71% of the treated are 65 or over, compared with 38% of the untreated. Age still depends on the treatment given severity, so severity is not a [balancing score](#def-balancing-score).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > balance_shares |>
> >   dplyr::filter(panel == "Mild patients", age == "65 or over") |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = arm, y = share) +
> >   ggplot2::geom_col(width = 0.5) +
> >   ggplot2::scale_y_continuous(labels = scales::percent, limits = c(0, 1)) +
> >   ggplot2::labs(x = NULL, y = "Aged 65 or over, among mild patients")
> > ```
> >
> > [![Bars of the share of mild patients who are 65 or over. The bar for treated patients is near 70 percent, and the bar for untreated patients is near 40 percent.](causal-inference_files/figure-revealjs/not-balancing-score-plot-1.png)](causal-inference_files/figure-revealjs/not-balancing-score-plot-1.png "Figure 6.2: Age of the mild patients in Example 6.2, by treatment. Knowing that a patient is mild does not make age independent of treatment.")
> >
> > Figure 6.2: Age of the mild patients in [Example 6.2](#exm-balancing-score), by treatment. Knowing that a patient is mild does not make age [independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of treatment.

> **NOTE:**
>
> **Theorem 6.1 (The propensity score is a balancing score)** The [propensity score](#def-propensity-score) $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ is a [balancing score](#def-balancing-score) [\[43\]](#ref-rosenbaum1983central):
>
> $$A\perp\!\!\!\perp\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\mid e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}) \tag{6.4}$$

> **NOTE:**
>
> *Proof*. Treatment is binary, so it is enough to show that the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of treatment given both $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ and $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ is the same as the probability of treatment given $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ alone. The first of these probabilities is:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}, e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right)\mathclose{}}}
> &= {{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}
> && \text{($e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ is a function of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$)} \\
> &= e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})
> && \text{(definition of the propensity score)}
> \end{aligned}
> \tag{6.5}$$
>
> The second is:
>
> $$\begin{aligned}
> {{\Pr\mathopen{}\left(A= 1 \mid e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right)\mathclose{}}}
> &= {{\mathbb{E}\mathopen{}\left[{{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}, e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right)\mathclose{}}} \mid e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right]\mathclose{}}}
> \\ &\quad \text{(law of iterated expectations)} \\
> &= {{\mathbb{E}\mathopen{}\left[e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}) \mid e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right]\mathclose{}}}
> \\ &\quad \text{(substitute the first result)} \\
> &= e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})
> \\ &\quad \text{($e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ is known, given itself)}
> \end{aligned}
> \tag{6.6}$$
>
> The two are equal.

> **NOTE:**
>
> **Theorem 6.2 (Exchangeability holds given the propensity score)** If the [treated](https://morrison-lab.github.io/pds/distributions.html#def-exposure) and the untreated are [exchangeable](#def-exchangeability) given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, then they are also exchangeable given the [propensity score](#def-propensity-score) $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ [\[43\]](#ref-rosenbaum1983central):
>
> $$A\perp\!\!\!\perp(Y(0), Y(1)) \mid e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}) \tag{6.7}$$

> **NOTE:**
>
> *Proof*. As in the proof of [Theorem 6.1](#thm-ps-balances), it is enough to compare two [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of treatment. Given the [potential outcomes](#def-potential-outcomes) and the score:
>
> $$\begin{aligned}
> &{{\Pr\mathopen{}\left(A= 1 \mid Y(0), Y(1), e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right)\mathclose{}}}
> \\
> &= {{\mathbb{E}\mathopen{}\left[{{\Pr\mathopen{}\left(A= 1 \mid Y(0), Y(1), \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}} \mid Y(0), Y(1), e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right]\mathclose{}}}
> \\ &\quad \text{(law of iterated expectations; $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ is a function of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$)} \\
> &= {{\mathbb{E}\mathopen{}\left[{{\Pr\mathopen{}\left(A= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}} \mid Y(0), Y(1), e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right]\mathclose{}}}
> \\ &\quad \text{(exchangeability given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$)} \\
> &= {{\mathbb{E}\mathopen{}\left[e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}) \mid Y(0), Y(1), e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})\right]\mathclose{}}}
> \\ &\quad \text{(definition of the propensity score)} \\
> &= e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})
> \\ &\quad \text{($e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ is known, given itself)}
> \end{aligned}
> \tag{6.8}$$
>
> By [Equation 6.6](#eq-ps-given-score), the probability of treatment given the score alone is also $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$, so the two are equal.

> **NOTE:**
>
> **Example 6.4 (Comparing patients with the same propensity score)**
>
> In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 6.2](#exm-balancing-score), suppose that the treated and the untreated are [exchangeable](#def-exchangeability) given severity and age, and that without treatment, the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) would be 14 for mild patients aged 65 or over and 18 for severe patients under 65. Among the patients whose [propensity score](#def-propensity-score) is 0.5, the mean outcome without treatment would then be the same in both groups:
>
> - 15.6 for the treated;
> - 15.6 for the untreated.
>
> So the mean outcome of the untreated patients with that score shows what the mean would have been for the treated ones without treatment.
>
> The whole groups are not comparable in that way. Suppose that mean is 10 for mild patients under 65 and 20 for severe patients aged 65 or over. Then the mean outcome without treatment would be 16.4 in the whole treated group and 13.4 in the whole untreated group.

## 6.1 Propensity score estimation

> **NOTE:**
>
> **Definition 6.3 (Estimated propensity score)**
>
> The **estimated propensity score** of individual $i$ is that individual’s [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) of [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure), from a model for the treatment given the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$:
>
> $$\hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i) \stackrel{\text{def}}{=}\widehat{\Pr}\mathopen{}\left(A_i = 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i\right)\mathclose{} \tag{6.9}$$

> **NOTE:**
>
> **Example 6.5 (Estimated propensity scores for Type A behavior)** In the WCGS study, let the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) be Type A behavior, and let age be the only [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate). This code fits a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for Type A behavior and finds the [estimated propensity score](#def-estimated-propensity-score) of a man at each age:
>
> Show R code
>
> ``` downlit
> # `wcgs` is loaded in _exm-emm-wcgs.qmd
> type_a_model <- glm(
>   dibpat == "Type A" ~ age,
>   data = wcgs,
>   family = "binomial"
> )
> type_a_model$converged
> #> [1] TRUE
>
> type_a_ages <- tibble::tibble(age = 39:59)
> type_a_scores <- type_a_model |>
>   predict(newdata = type_a_ages, type = "response")
> type_a_by_age <- type_a_ages |>
>   dplyr::mutate(score = type_a_scores)
>
> type_a_by_age |>
>   dplyr::filter(age %in% c(40, 50))
> ```
>
> The estimated propensity score is 0.45 for a man aged 40 and 0.53 for a man aged 50. [Figure 6.3](#fig-estimated-propensity-by-age) shows the score at every age in the study.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > type_a_by_age |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = age, y = score) +
> >   ggplot2::geom_line() +
> >   ggplot2::labs(x = "Age (years)", y = "Estimated propensity score")
> > ```
> >
> > [![Rising, nearly straight curve of the estimated propensity score for Type A behavior against age, from 39 to 59 years.](causal-inference_files/figure-revealjs/estimated-propensity-plot-1.png)](causal-inference_files/figure-revealjs/estimated-propensity-plot-1.png "Figure 6.3: Estimated propensity score for Type A behavior in the WCGS study, from a logistic regression model with age as the only covariate.")
> >
> > Figure 6.3: [Estimated propensity score](#def-estimated-propensity-score) for Type A behavior in the WCGS study, from a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with age as the only [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate).

The usual model for the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) is [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) with the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) as the terms:

$${\operatorname{logit}\mathopen{}\left\{\hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)\right\}\mathclose{}} = \hat{\beta}_0 + \hat{\beta}_1 L_{i1} + \cdots + \hat{\beta}_p L_{ip} \tag{6.10}$$

## 6.2 Propensity score methods

There are four main ways to use the propensity score:

1.  **Matching**: Match each treated individual to one or more untreated individuals with similar propensity scores. The matched dataset is then analyzed as a simple comparison.
2.  **Stratification (subclassification)**: Divide individuals into strata based on propensity score [quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile). Estimate the causal effect within each stratum, then combine across strata.
3.  **Inverse probability weighting (IPW)**: Weight each individual by the inverse of their probability of receiving the treatment they actually received. See [Definition 6.4](#def-ipw).
4.  **Covariate adjustment using the propensity score**: Include the estimated propensity score as a [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) in a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).

> **NOTE:**
>
> **Definition 6.4 (Inverse probability weight)**
>
> The **inverse probability weight** of individual $i$ is the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\widehat{\Pr}\mathopen{}\left(A= A_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i\right)\mathclose{}$ of the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) that the individual received, given the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) [\[2, p. 23\]](#ref-hernan2020causal):
>
> $$w_i \stackrel{\text{def}}{=}
> \frac{A_i}{\hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)} +
> \frac{1 - A_i}{1 - \hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)}
> \tag{6.11}$$
>
> Here $\hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)$ is the [estimated propensity score](#def-estimated-propensity-score). A [treated](https://morrison-lab.github.io/pds/distributions.html#def-exposure) individual gets the weight $1/\hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)$, and an untreated individual gets the weight $1/\mathopen{}\left(1 - \hat{e}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}_i)\right)\mathclose{}$.

> **NOTE:**
>
> **Example 6.6 (Weights of two men of the same age)**
>
> In [Example 6.5](#exm-estimated-propensity-score), the [estimated propensity score](#def-estimated-propensity-score) of a man aged 40 is about 0.45. His [inverse probability weight](#def-ipw) depends on his behavior type:
>
> - **Type A:** $1/0.45 \approx 2.22$.
> - **Type B:** $1/\mathopen{}\left(1 - 0.45\right)\mathclose{} \approx 1.82$.
>
> Type A behavior is the less common type at that age, so the Type A man gets the larger weight.

> **NOTE:**
>
> **Definition 6.5 (Inverse probability weighted estimator)**
>
> The **inverse probability weighted estimator**, also called the **IPW estimator**, of the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) ${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}$ is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of the individuals who received [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) $a$, with their [inverse probability weights](#def-ipw) $w_i$:
>
> $$\widehat{{\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}}_{\text{IPW}} \stackrel{\text{def}}{=}
> \frac{\sum_{i: A_i = a} w_i Y_i}{\sum_{i: A_i = a} w_i}
> \tag{6.12}$$

> **NOTE:**
>
> **Definition 6.6 (Inverse probability weighted estimator of the average treatment effect)**
>
> The **IPW estimator of the ATE**, $\widehat{\operatorname{ATE}}_{\text{IPW}}$, is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the [IPW estimators](#def-ipw-estimator) $\widehat{{\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}}}_{\text{IPW}}$ and $\widehat{{\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}}_{\text{IPW}}$ of the two [mean potential outcomes](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean):
>
> $$\widehat{\operatorname{ATE}}_{\text{IPW}} \stackrel{\text{def}}{=}
> \widehat{{\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}}}_{\text{IPW}} - \widehat{{\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}}_{\text{IPW}}
> \tag{6.13}$$

> **NOTE:**
>
> **Definition 6.7 (Pseudo-population)**
>
> A **pseudo-population** is a hypothetical [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) in which each individual of the original one appears $w_i$ times, where $w_i$ is that individual’s [inverse probability weight](#def-ipw) [\[2, p. 22\]](#ref-hernan2020causal).

> **NOTE:**
>
> **Proposition 6.1 (Weighting by the true propensity score gives both treatment groups the covariate distribution of the population)** Suppose that [positivity](#def-positivity) holds, that the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ are [discrete](https://morrison-lab.github.io/sds/data.html#def-discrete-var), and that the [weights](#def-ipw) use the true [propensity score](#def-propensity-score). Then in the [pseudo-population](#def-pseudo-population), each covariate value $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$ has the same share of the [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) with $a= 1$ as of the one with $a= 0$. That share is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}$ in the original [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [\[2, p. 22\]](#ref-hernan2020causal):
>
> $${\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, {\mathbb{1}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}} = {\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \tag{6.14}$$

> **NOTE:**
>
> *Proof*. Start from the left side of [Equation 6.14](#eq-pseudo-population-balance):
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, {\mathbb{1}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, {\mathbb{1}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of total expectation)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}} \, {{\mathbb{E}\mathopen{}\left[{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\ &\quad \text{($\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$ is known, given itself)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}} \, {{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\ &\quad \text{(mean of an indicator)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{\mathbb{1}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}\right]\mathclose{}}
> \\ &\quad \text{(a probability divided by itself is 1)}
> \\
> &= {\Pr\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{l}}\vphantom{l}}\right)\mathclose{}}
> \\ &\quad \text{(mean of an indicator)}
> \end{aligned}
> \tag{6.15}$$
>
> [Positivity](#def-positivity) keeps every [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) greater than 0.

> **NOTE:**
>
> **Example 6.7 (Non-severe patients in the severity example)**
>
> In the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata), 600 of the 1000 patients are non-severe, a [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of 0.6. Among the non-severe patients, 120 are treated and 480 are untreated. Their [propensity score](#def-propensity-score) is 0.2 ([Example 6.1](#exm-propensity-score)). After weighting, both [treatment groups](../chapters/binary-outcome-associations.llms.md#def-treatment-group) have the same share of non-severe patients:
>
> - **Treated:** $\frac{120}{1000} \cdot \frac{1}{0.2} = 0.6$.
> - **Untreated:** $\frac{480}{1000} \cdot \frac{1}{0.8} = 0.6$.

> **NOTE:**
>
> *Remark 6.1* (Weighting removes confounding by the covariates). [Proposition 6.1](#prp-pseudo-population-balance) makes the [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) in the [pseudo-population](#def-pseudo-population), so there is no [confounding](#def-confounding-obs) by them. With [estimated propensity scores](#def-estimated-propensity-score), treatment can still depend on the covariates there.

> **NOTE:**
>
> **Theorem 6.3 (Weighting by the inverse probability of treatment gives the mean potential outcome)** Suppose that [consistency](#def-consistency), [exchangeability](#def-exchangeability) given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$, and [positivity](#def-positivity) hold. Then for each [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure) [level](https://morrison-lab.github.io/sds/data.html#def-categorical-var) $a\in \mathopen{}\left\{0, 1\right\}\mathclose{}$, the [mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) ${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}$ is the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the [observed outcomes](#def-observed-outcome) of the people who received $a$, with each [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) weighted by the [reciprocal](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) of the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of receiving $a$ [\[2, p. 23\]](#ref-hernan2020causal):
>
> $${\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, Y}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \tag{6.16}$$
>
> The [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) is the [propensity score](#def-propensity-score) $e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ for $a= 1$, and $1 - e(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}})$ for $a= 0$.

> **NOTE:**
>
> *Proof*. Start from the right side of [Equation 6.16](#eq-ipw-identification):
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, Y}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[\frac{{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, Y}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of total expectation)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{{{\mathbb{E}\mathopen{}\left[{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\ &\quad \text{(the denominator is fixed, given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{{{\mathbb{E}\mathopen{}\left[{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \, Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\ &\quad \text{(consistency)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{{{\mathbb{E}\mathopen{}\left[{\mathbb{1}\mathopen{}\left(A= a\right)\mathclose{}} \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}} \, {{\mathbb{E}\mathopen{}\left[Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\ &\quad \text{(exchangeability given $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}$)}
> \\
> &= {\mathbb{E}\mathopen{}\left[\frac{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}} \, {{\mathbb{E}\mathopen{}\left[Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}}{{{\Pr\mathopen{}\left(A= a \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right)\mathclose{}}}}\right]\mathclose{}}
> \\ &\quad \text{(mean of an indicator)}
> \\
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y(a) \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{L}}\vphantom{L}}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(a probability divided by itself is 1)}
> \\
> &= {\mathbb{E}\mathopen{}\left[Y(a)\right]\mathclose{}}
> \\ &\quad \text{(law of total expectation)}
> \end{aligned}
> \tag{6.17}$$
>
> [Consistency](#def-consistency) replaces the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) of the people who received $a$, and the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is 0 for everyone else. [Positivity](#def-positivity) keeps every [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) greater than 0.

> **NOTE:**
>
> **Example 6.8 (The pseudo-population in the severity example)** [Table 6.1](#tbl-ipw-weights) has the weights of [Definition 6.4](#def-ipw) for the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata), with the [propensity scores](#def-propensity-score) of [Example 6.1](#exm-propensity-score).
>
> > **NOTE:**
> >
> > | Group | patients | weight $w_i$ | weighted count |
> > |:---|:--:|:--:|:--:|
> > | [treated](https://morrison-lab.github.io/pds/distributions.html#def-exposure), $L= 0$ | 120 | $1/0.2 = 5$ | 600 |
> > | treated, $L= 1$ | 280 | $1/0.7 \approx 1.43$ | 400 |
> > | untreated, $L= 0$ | 480 | $1/0.8 = 1.25$ | 600 |
> > | untreated, $L= 1$ | 120 | $1/0.3 \approx 3.33$ | 400 |
> >
> > Table 6.1: [Inverse probability weights](#def-ipw) in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata). The weighted count is the number of patients times their weight.
>
> In the [pseudo-population](#def-pseudo-population), each [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) has 1000 members, 600 non-severe and 400 severe: the same severity mix as the whole population, so $L$ no longer [predicts](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) [treatment](https://morrison-lab.github.io/pds/distributions.html#def-exposure). [Figure 6.4](#fig-ipw-pseudo-population) shows the change.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > weighting_levels <- c("Population", "Pseudo-population")
> > severity_counts <- tibble::tribble(
> >   ~group,      ~severity,    ~patients, ~propensity,
> >   "Treated",   "Non-severe", 120,       0.2,
> >   "Treated",   "Severe",     280,       0.7,
> >   "Untreated", "Non-severe", 480,       0.8,
> >   "Untreated", "Severe",     120,       0.3
> > ) |>
> >   dplyr::mutate(
> >     Population = patients,
> >     `Pseudo-population` = patients / propensity
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = tidyselect::all_of(weighting_levels),
> >     names_to = "weighting",
> >     values_to = "count"
> >   )
> > ggplot2::ggplot(severity_counts) +
> >   ggplot2::aes(x = group, y = count, fill = severity) +
> >   ggplot2::geom_col(position = "fill", width = 0.6) +
> >   ggplot2::facet_wrap(ggplot2::vars(weighting)) +
> >   ggplot2::scale_fill_viridis_d(end = 0.8) +
> >   ggplot2::labs(x = "", y = "Proportion of the group", fill = "") +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Stacked bars of the severity mix of treated and untreated patients, in two panels. Before weighting, 70 percent of the treated patients and 20 percent of the untreated patients are severe. After weighting, 40 percent of each group is severe.](causal-inference_files/figure-revealjs/ipw-pseudo-population-plot-1.png)](causal-inference_files/figure-revealjs/ipw-pseudo-population-plot-1.png "Figure 6.4: Severity mix of each treatment group in the population of Example 2.3 and in the pseudo-population that the weights of Example 6.8 create.")
> >
> > Figure 6.4: Severity mix of each [treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) in the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) of [Example 2.3](#exm-exchangeability-strata) and in the [pseudo-population](#def-pseudo-population) that the weights of [Example 6.8](#exm-ipw) create.
>
> The [weighted means](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) are:
>
> $$\begin{aligned}
> \widehat{{\mathbb{E}\mathopen{}\left[Y(1)\right]\mathclose{}}}_{\text{IPW}}
> &= \frac{600 \cdot 10 + 400 \cdot 20}{600 + 400}
> && \text{(IPW estimator, treated)} \\
> &= \frac{6000 + 8000}{1000}
> && \text{(multiply)} \\
> &= \frac{14000}{1000}
> && \text{(add)} \\
> &= 14
> && \text{(divide)} \\
> \widehat{{\mathbb{E}\mathopen{}\left[Y(0)\right]\mathclose{}}}_{\text{IPW}}
> &= \frac{600 \cdot 8 + 400 \cdot 18}{600 + 400}
> && \text{(IPW estimator, untreated)} \\
> &= \frac{4800 + 7200}{1000}
> && \text{(multiply)} \\
> &= \frac{12000}{1000}
> && \text{(add)} \\
> &= 12
> && \text{(divide)}
> \end{aligned}
> \tag{6.18}$$
>
> These weighted means match [Example 5.1](#exm-standardization), as [Theorem 6.3](#thm-ipw-identification) says they should, and their difference recovers the [ATE](#def-ate) of 2.

## 6.3 Propensity score example: WCGS

In the WCGS study, we can use [propensity scores](#def-propensity-score) to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the causal effect of Type A behavior on CHD.

### 6.3.1 Choose the covariates

[Figure 4.7](#fig-wcgs-dag) says which [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) belong in the [propensity score](#def-propensity-score) model:

- Age is a [confounder](#def-confounder), so the model needs it.
- Smoking is a [mediator](#def-mediator): Type A behavior affects smoking, and smoking affects CHD. Adjusting for it would remove part of the effect that we want to [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate), so the model leaves it out.
- BMI, blood pressure, and cholesterol affect CHD, but Type A behavior does not affect them in this diagram. The model may include them, and does not have to.

### 6.3.2 Estimate the propensity scores

We fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for Type A behavior, and use each man’s [predicted probability](../chapters/odds-ratio-alternatives.llms.md#def-cond-predicted-risk) to calculate his [weight](#def-ipw):

Show R code

``` downlit
library(dplyr)

here::here() |>
  fs::path("Data/wcgs.rda") |>
  load()

wcgs_ps <-
  wcgs |>
  mutate(
    dibpat_A = as.integer(dibpat == "Type A"),
    chd69_yn = as.integer(chd69 == "Yes"),
    person = row_number()
  ) |>
  filter(!is.na(chol))

ps_model <- glm(
  dibpat_A ~ age + bmi + sbp + chol,
  data = wcgs_ps,
  family = binomial()
)

wcgs_ps <- wcgs_ps |>
  mutate(
    ps = predict(ps_model, type = "response"),
    ipw = dibpat_A / ps + (1 - dibpat_A) / (1 - ps)
  )
```

In [Figure 6.5](#fig-ps-wcgs), the [propensity scores](#def-propensity-score) of the two behavior types overlap almost completely.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(ggplot2)
>
> ggplot(wcgs_ps, aes(x = ps, fill = factor(dibpat_A))) +
>   geom_histogram(alpha = 0.6, bins = 30, position = "identity") +
>   scale_fill_manual(
>     values = c("steelblue", "tomato"),
>     labels = c("Type B", "Type A"),
>     name = "Behavior type"
>   ) +
>   labs(x = "Estimated propensity score", y = "Count")
> ```
>
> [![Two overlapping histograms of estimated propensity scores, for Type A and Type B men. Both cover about the same range, from below 0.4 to about 0.7, and the Type A histogram sits a little further right.](causal-inference_files/figure-revealjs/unnamed-chunk-6-1.png)](causal-inference_files/figure-revealjs/unnamed-chunk-6-1.png "Figure 6.5: Estimated propensity scores by behavior type in the WCGS study. Good overlap between the two groups (the overlap or common support assumption) supports positivity.")
>
> Figure 6.5: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [propensity scores](#def-propensity-score) by behavior type in the WCGS study. Good overlap between the two groups (the **overlap** or **common support** assumption) supports [positivity](#def-positivity).

### 6.3.3 Check the balance

If the model is right, the weighted groups have about the same [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of each [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) in it. In [Figure 6.6](#fig-ps-wcgs-balance), Type A men are older and have a slightly higher BMI, higher blood pressure, and higher cholesterol before weighting. After weighting, those gaps almost disappear. The gap in smoking stays, because we did not adjust for smoking.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs_gap <- function(x, group, weight) {
>   gap <- weighted.mean(x[group == 1], weight[group == 1]) -
>     weighted.mean(x[group == 0], weight[group == 0])
>   gap / sd(x)
> }
>
> wcgs_balance <-
>   wcgs_ps |>
>   transmute(
>     dibpat_A, ipw,
>     Age = age, BMI = bmi, `Blood pressure` = sbp, Cholesterol = chol,
>     Smoking = as.integer(smoke == "Yes")
>   ) |>
>   tidyr::pivot_longer(-c(dibpat_A, ipw), names_to = "covariate") |>
>   summarize(
>     `Before weighting` = wcgs_gap(value, dibpat_A, rep(1, n())),
>     `After weighting` = wcgs_gap(value, dibpat_A, ipw),
>     .by = covariate
>   ) |>
>   tidyr::pivot_longer(-covariate, names_to = "when", values_to = "gap") |>
>   mutate(when = factor(when, c("Before weighting", "After weighting")))
>
> ggplot(wcgs_balance, aes(x = gap, y = covariate, color = when, shape = when)) +
>   geom_vline(xintercept = 0, linetype = "dashed") +
>   geom_point(size = 3) +
>   labs(
>     x = "Type A mean minus Type B mean, in standard deviations",
>     y = NULL, color = NULL, shape = NULL
>   )
> ```
>
> [![Dot plot of the gap between Type A and Type B men in five covariates. Before weighting, all five gaps are between about 0.05 and 0.2 standard deviations. After weighting, the gaps in age, BMI, blood pressure and cholesterol are at 0, and the gap in smoking is about 0.1.](causal-inference_files/figure-revealjs/ps-wcgs-balance-1.png)](causal-inference_files/figure-revealjs/ps-wcgs-balance-1.png "Figure 6.6: Gaps between Type A and Type B men in the WCGS study, before and after weighting, in standard deviations of each covariate.")
>
> Figure 6.6: Gaps between Type A and Type B men in the WCGS study, before and after weighting, in [standard deviations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) of each [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors).

### 6.3.4 Estimate the effect

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs_ipw_fit <- function(covariates, data) {
>   ps_fit <- glm(reformulate(covariates, "dibpat_A"), binomial(), data)
>   p <- fitted(ps_fit)
>   w <- ifelse(data$dibpat_A == 1, 1 / p, 1 / (1 - p))
>   # geeglm() with one row per person gives robust standard errors;
>   # scaling the weights to a mean of 1 does not change the fit
>   data$ipw <- w / mean(w)
>   fit <- suppressWarnings(geepack::geeglm(
>     chd69_yn ~ dibpat_A,
>     family = binomial(), data = data, weights = data$ipw, id = person
>   ))
>   est <- coef(summary(fit))["dibpat_A", ]
>   exp(est$Estimate + c(or = 0, lower = -1.96, upper = 1.96) * est$Std.err)
> }
>
> wcgs_ipw_sets <- list(
>   "None" = "1",
>   "Age" = "age",
>   "Age, BMI, blood pressure, cholesterol" = c("age", "bmi", "sbp", "chol"),
>   "The same, and smoking" = c("age", "bmi", "sbp", "chol", "smoke")
> )
> wcgs_ipw_fits <- sapply(wcgs_ipw_sets, wcgs_ipw_fit, data = wcgs_ps)
>
> tibble::tibble(
>   covariates = colnames(wcgs_ipw_fits),
>   or = sprintf("%.2f", wcgs_ipw_fits["or", ]),
>   ci = sprintf(
>     "%.2f, %.2f", wcgs_ipw_fits["lower", ], wcgs_ipw_fits["upper", ]
>   )
> ) |>
>   knitr::kable(
>     col.names = c("Covariates in the propensity score", "Odds ratio", "95% CI")
>   )
> ```
>
> | Covariates in the propensity score    | Odds ratio | 95% CI     |
> |:--------------------------------------|:-----------|:-----------|
> | None                                  | 2.37       | 1.80, 3.12 |
> | Age                                   | 2.21       | 1.68, 2.91 |
> | Age, BMI, blood pressure, cholesterol | 2.00       | 1.52, 2.64 |
> | The same, and smoking                 | 1.93       | 1.46, 2.55 |
>
> Table 6.2: [Inverse probability weighted](#def-ipw) [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) for CHD and Type A behavior in WCGS, with four choices of [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors).

In [Table 6.2](#tbl-ps-wcgs-ipw):

- Weighting by age, the only [confounder](#def-confounder) in [Figure 4.7](#fig-wcgs-dag), moves the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) from 2.37 to 2.21.
- Adding BMI, blood pressure, and cholesterol moves it to 2.00. If the diagram is right, this number and the one for age alone both [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the effect through all pathways.
- Adding smoking moves it to 1.93. If smoking is a [mediator](#def-mediator), that number leaves out the part of the effect that works through smoking.

### 6.3.5 Question the diagram

In [Figure 4.7](#fig-wcgs-dag), age is the only common cause that Type A behavior shares with BMI, blood pressure, or cholesterol, and Type A behavior does not affect the three or depend on them. So among men of the same age, Type A and Type B men should not differ in those three. We can check that claim by adding the three to a model that has only age:

Show R code

``` downlit
ps_age <- glm(dibpat_A ~ age, data = wcgs_ps, family = binomial())
anova(ps_age, ps_model, test = "Chisq")
```

The [likelihood ratio test](../chapters/multiple-logistic-regression.llms.md#def-lrt) rejects it, so the diagram probably leaves something out. For blood pressure, there are three possibilities:

- Type A behavior raises blood pressure. Then blood pressure is a [mediator](#def-mediator), and the model should leave it out.
- Blood pressure affects Type A behavior. Then blood pressure is a [confounder](#def-confounder), and the model should include it.
- An unrecorded variable affects both of them. Then including blood pressure helps to block that path.

This check cannot tell us which one is right. That choice needs knowledge about the subject, so a report should show the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) with and without blood pressure.

The [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) in [Table 6.2](#tbl-ps-wcgs-ipw) use robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE), which allow for the [weights](#def-ipw) [\[2, Ch. 12\]](#ref-hernan2020causal). The standard errors that a weighted [`glm()`](https://rdrr.io/r/stats/glm.html) prints are for a different kind of weight, such as the number of people who share the same values.

Counterparts in the lab’s other notes:

- [Propensity score](#def-propensity-score): [propensity score in cie](https://morrison-lab.github.io/cie/ip-weighting.html#def-propensity-score) and [propensity score in win](https://morrison-lab.github.io/win/chapters/15-outcome-regression-propensity-scores.html#def-propensity-score).

- [Balancing score](#def-balancing-score): [balancing score in win](https://morrison-lab.github.io/win/chapters/15-outcome-regression-propensity-scores.html#def-balancing-score), which has the same meaning.

- [Inverse probability weighting](#def-ipw): [inverse probability weight in cie](https://morrison-lab.github.io/cie/ip-weighting.html#def-ip-weights), [inverse probability weighting in cie](https://morrison-lab.github.io/cie/ip-weighting.html#def-ip-weighting), [Hájek estimator in cie](https://morrison-lab.github.io/cie/ip-weighting.html#def-hajek), [IP weights in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-ip-weights), [IP weighted mean in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-ip-weighted-mean), and [Horvitz-Thompson and Hájek estimators in win](https://morrison-lab.github.io/win/chapters/12-ip-weighting-marginal-structural-models.html#def-ht-hajek). The estimator here is the Hájek estimator of cie, with [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [weights](#def-ipw). The Hájek estimator in win is defined with the true treatment [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), as are the separate definitions of the weights in cie and win. Inverse probability weighting in cie names the general method, and the IP weighted mean in win is a [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation), not an estimator.

- [Pseudo-population](#def-pseudo-population): [pseudo-population in cie](https://morrison-lab.github.io/cie/ip-weighting.html#def-pseudo-population) and [pseudo-population in win](https://morrison-lab.github.io/win/chapters/02-randomized-experiments.html#def-pseudo-population-ch2). Chapter 12 of win also defines a [pseudo-population for any weights](https://morrison-lab.github.io/win/chapters/12-ip-weighting-marginal-structural-models.html#def-pseudo-population). The first two use the true propensity score in the weights. The weights here are estimated.

# 7 Summary

Causal inference requires moving beyond statistical association to make statements about what would happen under intervention. The key ideas from this chapter are:

**[Potential outcomes](#def-potential-outcomes)** define what we mean by a causal effect. For each unit, there is a potential outcome under treatment and a potential outcome under control; the [individual causal effect](#def-individual-causal-effect) is their difference.

**Causal estimands** — [ATE](#def-ate), [ATT](#def-att), [ATU](#def-atu) — summarize the causal effect at the population level.

**Three key assumptions** together let us identify causal effects from [observed](https://morrison-lab.github.io/pds/random-variables.html#def-realization) [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) by adjusting for measured [covariates](https://morrison-lab.github.io/sds/model-validation.html#def-covariate):

1.  **[Consistency](#def-consistency)**: The [observed outcome](#def-observed-outcome) equals the potential outcome under the received treatment.
2.  **[Exchangeability](#def-exchangeability)**: Treatment assignment is [independent](https://morrison-lab.github.io/pds/independence.html#def-cind) of potential outcomes, given measured [confounders](#def-confounder).
3.  **[Positivity](#def-positivity)**: Every individual has a positive probability of receiving each treatment level.

We also assume that there is no [interference](#def-interference): the treatment of one unit does not affect the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) of another.

**[Randomized experiments](#sec-causal-rct)** achieve unconditional exchangeability and allow unbiased causal inference from simple treatment comparisons.

**In observational studies**, [confounding](#def-confounding-obs) violates exchangeability. [DAGs](#sec-pred-sel-dag) help identify which variables are confounders, [mediators](#def-mediator), and [colliders](#def-collider), and the [backdoor criterion](#def-backdoor-criterion) identifies sufficient adjustment sets.

**Estimation methods** — [regression adjustment](#sec-causal-regression) ([G-computation](#sec-causal-g-computation)) and [propensity score](#def-propensity-score) methods (matching, stratification, [IPW](#def-ipw)) — can recover causal estimates under these three core identification assumptions.

**[Classical measurement error](#def-classical-error)** in a single [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) moves its [slope](#def-population-slope) toward 0 when the error is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). The same kind of error in the outcome does not change the slope. Repeated measurements can estimate the [reliability ratio](#def-reliability-ratio), which corrects the slope.

# Learning Objectives

After completing this chapter, students should be able to:

1.  **Define [potential outcomes](#def-potential-outcomes)** and the fundamental problem of causal inference.

2.  **Distinguish** the [ATE](#def-ate), [ATT](#def-att), and [ATU](#def-atu), and explain when they agree and when they differ.

3.  **State and interpret** the three core causal assumptions: [consistency](#def-consistency), [exchangeability](#def-exchangeability), and [positivity](#def-positivity).

4.  **Explain why randomization** achieves unconditional exchangeability and allows unbiased causal effect estimation.

5.  **Use a DAG** to identify [confounders](#def-confounder), [mediators](#def-mediator), and [colliders](#def-collider), and apply the [backdoor criterion](#def-backdoor-criterion) to select sufficient adjustment sets.

6.  **Describe the [G-computation estimator](#sec-causal-g-computation)** and explain how it relates to regression adjustment.

7.  **Describe propensity score methods** (matching, stratification, IPW) and explain how they use the [propensity score](#def-propensity-score) to remove confounding.

8.  **Contrast causal inference from randomized trials with causal inference from observational studies**, and articulate the additional assumptions required in each setting.

9.  **Calculate and correct [regression dilution bias](#def-regression-dilution)** in a [slope](#def-population-slope), using a [reliability ratio](#def-reliability-ratio).

# References

\[1\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[2\]

M. A. Hernán and J. M. Robins, *Causal inference: What if*. Chapman & Hall/CRC, 2020. Available: <https://www.hsph.harvard.edu/miguel-hernan/causal-inference-book/>

\[3\]

P. W. Holland, “Statistics and causal inference,” *Journal of the American Statistical Association*, vol. 81, no. 396, pp. 945–960, 1986, doi: [10.2307/2289064](https://doi.org/10.2307/2289064).

\[4\]

D. B. Rubin, “Estimating causal effects of treatments in randomized and nonrandomized studies,” *Journal of Educational Psychology*, vol. 66, no. 5, pp. 688–701, 1974, doi: [10.1037/h0037350](https://doi.org/10.1037/h0037350).

\[5\]

Wiktionary contributors, “Observed — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/observed>

\[6\]

Wiktionary contributors, “Outcome — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/outcome>

\[7\]

Wikipedia contributors, “Rubin causal model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Rubin_causal_model>

\[8\]

S. Hulley *et al.*, “Randomized trial of estrogen plus progestin for secondary prevention of coronary heart disease in postmenopausal women,” *JAMA : the journal of the American Medical Association*, vol. 280, no. 7, pp. 605–613, 1998.

\[9\]

Wikipedia contributors, “Identifiability — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Identifiability>

\[10\]

Wikipedia contributors, “Average treatment effect — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Average_treatment_effect>

\[11\]

Wiktionary contributors, “Effect — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/effect>

\[12\]

Wiktionary contributors, “Measure — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/measure>

\[13\]

Wiktionary contributors, “Modification — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/modification>

\[14\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[15\]

M. J. Knol and T. J. VanderWeele, “Recommendations for presenting analyses of effect modification and interaction,” *International Journal of Epidemiology*, vol. 41, no. 2, pp. 514–520, 2012, doi: [10.1093/ije/dyr218](https://doi.org/10.1093/ije/dyr218).

\[16\]

Wiktionary contributors, “Confounder — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/confounder>

\[17\]

Wiktionary contributors, “Confounding — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/confounding>

\[18\]

E. Garbe and S. Suissa, “Hormone replacement therapy and acute coronary outcomes: Methodological issues between randomized and observational studies,” *Human Reproduction*, vol. 19, no. 1, pp. 8–13, 2004, doi: [10.1093/humrep/deh022](https://doi.org/10.1093/humrep/deh022).

\[19\]

M. A. Hernán *et al.*, “Observational studies analyzed like randomized experiments: An application to postmenopausal hormone therapy and coronary heart disease,” *Epidemiology*, vol. 19, no. 6, pp. 766–779, 2008, doi: [10.1097/EDE.0b013e3181875e61](https://doi.org/10.1097/EDE.0b013e3181875e61).

\[20\]

S. R. Cole and M. A. Hernán, “Fallibility in estimating direct effects,” *International Journal of Epidemiology*, vol. 31, no. 1, pp. 163–165, 2002, doi: [10.1093/ije/31.1.163](https://doi.org/10.1093/ije/31.1.163).

\[21\]

R. McElreath, *Statistical rethinking : A Bayesian course with examples in R and Stan*, Second edition. in Chapman & hall/CRC texts in statistical science series. Boca Raton, FL: CRC Press, 2020.

\[22\]

R. McElreath, “Statistical rethinking 2026.” Lecture videos, YouTube, 2026. Available: <https://github.com/rmcelreath/stat_rethinking_2026>

\[23\]

Wikipedia contributors, “Mediation (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Mediation_(statistics)>

\[24\]

Wiktionary contributors, “Collider — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/collider>

\[25\]

Catalog of Bias Collaboration, “Collider bias.” <https://catalogofbias.org/biases/collider-bias/>, 2024.

\[26\]

Wikipedia contributors, “Berkson’s paradox — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Berkson%27s_paradox>

\[27\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[28\]

Wikipedia contributors, “Backdoor criterion — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Backdoor_criterion>

\[29\]

J. Robins, “A new approach to causal inference in mortality studies with a sustained exposure period—application to control of the healthy worker survivor effect,” *Mathematical Modelling*, vol. 7, no. 9–12, pp. 1393–1512, 1986, doi: [10.1016/0270-0255(86)90088-6](https://doi.org/10.1016/0270-0255(86)90088-6).

\[30\]

Wiktionary contributors, “Population — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/population>

\[31\]

Wiktionary contributors, “Least squares — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/least_squares>

\[32\]

Wiktionary contributors, “Slope — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/slope>

\[33\]

L. Berglund, “Regression dilution bias: Tools for correction methods and sample size calculation,” *Upsala Journal of Medical Sciences*, vol. 117, no. 3, pp. 279–283, 2012, doi: [10.3109/03009734.2012.668143](https://doi.org/10.3109/03009734.2012.668143).

\[34\]

Wiktionary contributors, “Classical — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/classical>

\[35\]

Wiktionary contributors, “Measurement error — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/measurement_error>

\[36\]

Wikipedia contributors, “Regression dilution — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Regression_dilution>

\[37\]

Wiktionary contributors, “Bias — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/bias>

\[38\]

Wiktionary contributors, “Reliability — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/reliability>

\[39\]

Wiktionary contributors, “Ratio — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/ratio>

\[40\]

P. A. Shaw *et al.*, “Epidemiologic analyses with error-prone exposures: Review of current practice and recommendations,” *Annals of Epidemiology*, vol. 28, no. 11, pp. 821–828, 2018, doi: [10.1016/j.annepidem.2018.09.001](https://doi.org/10.1016/j.annepidem.2018.09.001).

\[41\]

C. Frost and S. G. Thompson, “Correcting for regression dilution bias: Comparison of methods for a single predictor variable,” *Journal of the Royal Statistical Society: Series A (Statistics in Society)*, vol. 163, no. 2, pp. 173–189, 2000, doi: [10.1111/1467-985X.00164](https://doi.org/10.1111/1467-985X.00164).

\[42\]

Wikipedia contributors, “Propensity score matching — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Propensity_score>

\[43\]

P. R. Rosenbaum and D. B. Rubin, “The central role of the propensity score in observational studies for causal effects,” *Biometrika*, vol. 70, no. 1, pp. 41–55, 1983, doi: [10.1093/biomet/70.1.41](https://doi.org/10.1093/biomet/70.1.41).

Back to top
