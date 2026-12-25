# Incomplete Data

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Why values are missing, and what that does to an analysis

Published

Last modified: 2026-12-25: 20:07:48 (UTC)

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

panderOptions("big.mark", ",")
pander::panderOptions("table.emphasize.rownames", FALSE)
pander::panderOptions("table.split.table", Inf)
# use the `filter()` function from dplyr() by default
conflicts_prefer(dplyr::filter)
legend_text_size <- 9
run_graphs <- TRUE
```

Most studies fail to record some of the values that they planned to record. People skip visits, decline to answer questions, and drop out of the study. Laboratories lose blood tubes. The reasons for the missing values decide how much they distort an analysis, and whether it is safe to analyze only the people with complete [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

The main sources are Vittinghoff et al. [\[1, Ch. 11\]](#ref-vittinghoff2e) and the review of graphical methods by Mohan and Pearl [\[2\]](#ref-mohan2021graphical).

> **NOTE:**
>
> From the [Causal Inference](../chapters/causal-inference.llms.md) chapter:
>
> - [directed acyclic graphs](../chapters/causal-inference.llms.md#sec-pred-sel-dag)
>
> From the [Logistic Regression](../chapters/logistic-regression.llms.md) chapter:
>
> - the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression)
>
> From [Probability for Data Science](https://morrison-lab.github.io/pds/):
>
> - [conditional independence](https://morrison-lab.github.io/pds/independence.html#def-cind) and [conditional expectation](https://morrison-lab.github.io/pds/expectation.html#def-cond-expectation)

Show R code

``` downlit
hers_all <- rmb::hers |>
  haven::zap_labels() |>
  haven::zap_label()

# the women with both LDL measurements,
# whom the examples treat as a whole population
hers_ldl <- hers_all |>
  dplyr::filter(!is.na(LDL), !is.na(LDL1)) |>
  dplyr::mutate(high_ldl = as.integer(LDL > median(LDL)))

ldl_median <- median(hers_ldl$LDL)

# the mean of `y` among the women whose value is observed,
# when each woman's value is observed with probability `pr_obs`
mean_observed <- function(y, pr_obs) {
  sum(y * pr_obs) / sum(pr_obs)
}

# year 1 LDL in the whole population and among the women
# whose value is observed
plot_observed <- function(pr_obs) {
  groups <- c("all women", "women with an observed value")
  curves <- data.frame(
    ldl = rep(hers_ldl$LDL1, times = 2),
    women = factor(rep(groups, each = nrow(hers_ldl)), levels = groups),
    weight = c(
      rep(1 / nrow(hers_ldl), nrow(hers_ldl)),
      pr_obs / sum(pr_obs)
    )
  )
  means <- data.frame(
    women = factor(groups, levels = groups),
    mean = c(mean(hers_ldl$LDL1), mean_observed(hers_ldl$LDL1, pr_obs))
  )
  ggplot2::ggplot(curves) +
    ggplot2::aes(
      x = ldl, # nolint: object_usage_linter.
      colour = women,
      linetype = women
    ) +
    ggplot2::geom_density(
      ggplot2::aes(weight = weight), # nolint: object_usage_linter.
      linewidth = 0.8
    ) +
    ggplot2::geom_vline(
      data = means,
      ggplot2::aes(xintercept = mean, colour = women, linetype = women),
      show.legend = FALSE
    ) +
    ggplot2::scale_colour_manual(values = c("#1F82C0", "#D55E00")) +
    ggplot2::labs(x = "LDL cholesterol at year 1 (mg/dL)", y = "Density") +
    ggplot2::theme_bw() +
    ggplot2::theme(
      legend.position = "bottom", legend.title = ggplot2::element_blank()
    )
}
```

The examples use the [HERS study](../chapters/causal-inference.llms.md#sec-causal-hers-rct) of hormone therapy in women with heart disease.

# 1 Recording what is missing

An analysis of incomplete [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) needs a variable that says which values were recorded.

> **NOTE:**
>
> **Definition 1 (Observation indicator, response indicator)**  
>
> The **observation indicator** of a variable $Y$, also called the **response indicator**, is the [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $R$ for whether $Y$ was recorded [\[1, Sec. 11.2.1\]](#ref-vittinghoff2e):
>
> $$R \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(Y\text{ is observed}\right)\mathclose{}}
> \tag{1}$$

> **NOTE:**
>
> **Definition 2 (Proxy variable)**  
>
> The **proxy variable** $Y^*$ of a variable $Y$ with [observation indicator](#def-observation-indicator) $R$ is the entry that the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) holds [\[2, Sec. 2.1\]](#ref-mohan2021graphical):
>
> $$Y^* \stackrel{\text{def}}{=}
> \begin{cases}
> Y& \text{if } R = 1 \\
> \text{missing} & \text{if } R = 0
> \end{cases}
> \tag{2}$$

> **NOTE:**
>
> **Example 1 (Year 1 LDL cholesterol in HERS)**  
>
> HERS measured LDL cholesterol when each woman enrolled and again a year later. In R, a missing value is `NA`, so the `LDL1` [column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) holds the [proxy variable](#def-proxy-variable), and `!is.na(LDL1)` computes the [observation indicator](#def-observation-indicator).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hers_all |>
> >   dplyr::slice(4:9) |>
> >   dplyr::mutate(observed = as.integer(!is.na(LDL1))) |>
> >   dplyr::select(age, LDL, LDL1, observed) |>
> >   knitr::kable(
> >     digits = 0,
> >     col.names = c(
> >       "Age (years)", "Baseline LDL", "Year 1 LDL", "Observation indicator"
> >     )
> >   )
> > ```
> >
> > | Age (years) | Baseline LDL | Year 1 LDL | Observation indicator |
> > |------------:|-------------:|-----------:|----------------------:|
> > |          64 |          116 |        123 |                     1 |
> > |          65 |          151 |        172 |                     1 |
> > |          68 |          138 |        127 |                     1 |
> > |          70 |          229 |         NA |                     0 |
> > |          69 |          121 |        113 |                     1 |
> > |          61 |          133 |        106 |                     1 |
> >
> > Table 1: LDL cholesterol (mg/dL) for six women in HERS. The year 1 value is missing for one of them.
>
> In the whole study, the year 1 value is missing for 155 of 2,763 women.

> **NOTE:**
>
> *Remark 1* (The coding of the indicator). Sources disagree about the coding. Vittinghoff et al. [\[1, Sec. 11.2.1\]](#ref-vittinghoff2e) set $R = 1$ for a recorded value, as these notes do. Mohan and Pearl [\[2, Sec. 2.1\]](#ref-mohan2021graphical) set $R = 1$ for a missing value. Check the coding before you copy an equation from another source.

# 2 Missing-data mechanisms

In this section and the next, $Y$ is a variable with missing values and [observation indicator](#def-observation-indicator) $R$, and $X$ is a variable that is recorded for everyone. $X$ can stand for several variables together.

> **NOTE:**
>
> **Definition 3 (Missing-data mechanism)**  
>
> The **missing-data mechanism** of $Y$ is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $\pi$ of observing $Y$, as a function of the values of $X$ and $Y$ [\[1, Sec. 11.2.1\]](#ref-vittinghoff2e):
>
> $$\pi(x, y) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}}
> \tag{3}$$

> **NOTE:**
>
> **Example 2 (A laboratory’s detection limit)**  
>
> Suppose a laboratory can’t detect an LDL value under 20 mg/dL, and records every other value. Whatever the baseline LDL $x$ is, the [mechanism](#def-missing-data-mechanism) for year 1 LDL is
>
> $$\pi(x, y) =
> \begin{cases}
> 0 & \text{if } y< 20 \\
> 1 & \text{if } y\ge 20
> \end{cases}
> \tag{4}$$

To see what a [mechanism](#def-missing-data-mechanism) does, we need [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) for which we know the missing values. The examples in this section therefore take the 2,597 women in HERS with both LDL measurements as a whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). We then choose the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) that each woman’s year 1 value is observed. Vittinghoff et al. [\[1, Sec. 11.1.2\]](#ref-vittinghoff2e) do the same with blood pressure in HERS.

Show R code

``` downlit
pr_mcar <- 0.6
pr_low <- 0.8
pr_high <- 0.4
pr_mar <- ifelse(hers_ldl$LDL > ldl_median, pr_high, pr_low)
pr_mnar <- ifelse(hers_ldl$LDL1 > ldl_median, pr_high, pr_low)
```

Show R code

``` downlit
mean_all <- sprintf("%.1f", mean(hers_ldl$LDL1))
mean_mar <- sprintf("%.1f", mean_observed(hers_ldl$LDL1, pr_mar))
mean_mnar <- sprintf("%.1f", mean_observed(hers_ldl$LDL1, pr_mnar))
mean_high <- sprintf("%.1f", mean(hers_ldl$LDL1[hers_ldl$high_ldl == 1]))
```

> **NOTE:**
>
> **Definition 4 (Missing completely at random, MCAR)** Values of $Y$ are **missing completely at random** (**MCAR**) if the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of observing $Y$ is the same for every value of $X$ and $Y$ [\[1, Sec. 11.2.1.1\]](#ref-vittinghoff2e), [\[3\]](#ref-wiktionary_mcar), [\[4\]](#ref-wikipedia_missing_data):
>
> $${{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}} = {\Pr\mathopen{}\left(R = 1\right)\mathclose{}}
> \tag{5}$$

> **NOTE:**
>
> **Example 3 (Blood tubes lost by accident)** Suppose the laboratory drops some of the year 1 blood tubes, so each woman’s LDL value is observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.6, whatever her LDL is. The values are [missing completely at random](#def-mcar).
>
> [Figure 1](#fig-mcar) compares the women whose value is observed with the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). The two curves match, and so do the two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_observed(rep(pr_mcar, nrow(hers_ldl)))
> > ```
> >
> > [![Two density curves of year 1 LDL cholesterol, for all women and for women with an observed value. The curves lie on top of each other, and so do the two vertical lines at their means, near 132.](incomplete-data_files/figure-revealjs/mcar-plot-1.png)](incomplete-data_files/figure-revealjs/mcar-plot-1.png "Figure 1: Year 1 LDL cholesterol when values are missing completely at random. Vertical lines mark the means.")
> >
> > Figure 1: Year 1 LDL cholesterol when values are [missing completely at random](#def-mcar). Vertical lines mark the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> **Definition 5 (Missing at random, MAR)** Values of $Y$ are **missing at random** (**MAR**) given a fully observed $X$ if the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of observing $Y$ may depend on $X$ but doesn’t also depend on $Y$ [\[1, Sec. 11.2.1.3\]](#ref-vittinghoff2e), [\[4\]](#ref-wikipedia_missing_data), [\[5\]](#ref-wiktionary_mar):
>
> $${{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}} = {{\Pr\mathopen{}\left(R = 1 \mid X= x\right)\mathclose{}}}
> \tag{6}$$

> **NOTE:**
>
> **Example 4 (Women with high baseline LDL skip the visit)** Let $X= 1$ for a woman whose baseline LDL is over the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median), 141 mg/dL, and let $X= 0$ for the other women. Suppose the year 1 value is observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.8 when $X= 0$ and with probability 0.4 when $X= 1$. Baseline LDL is recorded for every woman, so the year 1 values are [missing at random](#def-mar) given $X$. Vittinghoff et al. [\[1, Sec. 11.2.1.2\]](#ref-vittinghoff2e) call this special case *covariate-dependent [missing completely at random](#def-mcar)*.
>
> [Figure 2](#fig-mar) shows that the recorded values are too low as a group. Their mean is 126.6 mg/dL, and the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is 132.3 mg/dL.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_observed(pr_mar)
> > ```
> >
> > [![Two density curves of year 1 LDL cholesterol. The curve for women with an observed value is shifted to the left of the curve for all women, with a mean near 127 instead of 132.](incomplete-data_files/figure-revealjs/mar-plot-1.png)](incomplete-data_files/figure-revealjs/mar-plot-1.png "Figure 2: Year 1 LDL cholesterol when values are missing at random given baseline LDL.  Vertical lines mark the means.")
> >
> > Figure 2: Year 1 LDL cholesterol when values are [missing at random](#def-mar) given baseline LDL. Vertical lines mark the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> **Definition 6 (Missing not at random, MNAR)** Values of $Y$ are **missing not at random** (**MNAR**) if the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of observing $Y$ depends on $Y$ even among people with the same $X$ [\[1, Sec. 11.2.1.4\]](#ref-vittinghoff2e), [\[4\]](#ref-wikipedia_missing_data), [\[6\]](#ref-wiktionary_mnar), so some $x$ and $y$ have
>
> $${{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}} \ne {{\Pr\mathopen{}\left(R = 1 \mid X= x\right)\mathclose{}}}
> \tag{7}$$

> **NOTE:**
>
> **Example 5 (Women with high year 1 LDL skip the visit)** Now suppose the chance of a recorded value depends on the year 1 value itself. It is 0.8 for a woman whose year 1 LDL is 141 mg/dL or less, and 0.4 for the other women. The year 1 values are [missing not at random](#def-mnar).
>
> [Figure 3](#fig-mnar) shows a mean of 123.6 mg/dL among the recorded values, which is further from the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of 132.3 mg/dL than in [Example 4](#exm-mar).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_observed(pr_mnar)
> > ```
> >
> > [![Two density curves of year 1 LDL cholesterol. The curve for women with an observed value has a taller peak on the left and a thinner right tail than the curve for all women, with a mean near 124 instead of 132.](incomplete-data_files/figure-revealjs/mnar-plot-1.png)](incomplete-data_files/figure-revealjs/mnar-plot-1.png "Figure 3: Year 1 LDL cholesterol when values are missing not at random. Vertical lines mark the means.")
> >
> > Figure 3: Year 1 LDL cholesterol when values are [missing not at random](#def-mnar). Vertical lines mark the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

# 3 Missingness graphs

Whether values are [missing at random](#def-mar) depends on why they are missing. We can draw our assumptions about the reasons as arrows, and then read the [mechanism](#def-missing-data-mechanism) from the arrows.

> **NOTE:**
>
> **Definition 7 (Missingness graph, m-graph)**  
>
> A **missingness graph**, also called an **m-graph**, is a [directed acyclic graph](../chapters/causal-inference.llms.md#sec-pred-sel-dag) of a study’s variables. For each variable with missing values, it also shows the [observation indicator](#def-observation-indicator) and the [proxy variable](#def-proxy-variable), with an arrow into the proxy variable from the variable itself and from the observation indicator [\[2, Sec. 2.1\]](#ref-mohan2021graphical).

> **NOTE:**
>
> **Example 6 (Graphs for the three mechanisms)** [Figure 4](#fig-m-graph) draws a [missingness graph](#def-m-graph) for each of [Example 3](#exm-mcar), [Example 4](#exm-mar), and [Example 5](#exm-mnar), with baseline LDL as $X$ and year 1 LDL as $Y$. The arrows into $R$ say why values are missing:
>
> - There is no arrow into $R$ when values are [missing completely at random](#def-mcar).
> - The only arrow into $R$ comes from the fully observed $X$ when values are [missing at random](#def-mar).
> - An arrow from $Y$ into $R$ makes the values [missing not at random](#def-mnar).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > m_graph_panels <- c(
> >   "missing completely at random",
> >   "missing at random",
> >   "missing not at random"
> > )
> > m_graph_nodes <- data.frame(
> >   node = c("X", "Y", "R", "Y^'*'"),
> >   x = c(0, 1, 0, 1),
> >   y = c(1, 1, 0, 0)
> > )
> > m_graph_arrows <- data.frame(
> >   panel = rep(1:3, times = c(3, 4, 4)),
> >   from = c(1, 2, 3, 1, 2, 3, 1, 1, 2, 3, 2),
> >   to = c(2, 4, 4, 2, 4, 4, 3, 2, 4, 4, 3)
> > ) |>
> >   dplyr::mutate(
> >     panel = factor(m_graph_panels[panel], levels = m_graph_panels),
> >     x0 = m_graph_nodes$x[from],
> >     y0 = m_graph_nodes$y[from],
> >     dx = m_graph_nodes$x[to] - x0,
> >     dy = m_graph_nodes$y[to] - y0,
> >     gap = 0.17 / sqrt(dx^2 + dy^2),
> >     affects_missingness = to == 3
> >   )
> >
> > ggplot2::ggplot(m_graph_arrows) +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(
> >       x = x0 + gap * dx, y = y0 + gap * dy,
> >       xend = x0 + (1 - gap) * dx, yend = y0 + (1 - gap) * dy,
> >       colour = affects_missingness
> >     ),
> >     arrow = grid::arrow(length = grid::unit(0.1, "inches"), type = "closed"),
> >     linewidth = 0.8,
> >     show.legend = FALSE
> >   ) +
> >   ggplot2::geom_text(
> >     data = m_graph_nodes,
> >     ggplot2::aes(x = x, y = y, label = node),
> >     parse = TRUE,
> >     size = 6
> >   ) +
> >   ggplot2::facet_wrap(~panel) +
> >   ggplot2::scale_colour_manual(values = c("grey40", "#D55E00")) +
> >   ggplot2::coord_equal(xlim = c(-0.2, 1.2), ylim = c(-0.2, 1.2)) +
> >   ggplot2::theme_void() +
> >   ggplot2::theme(
> >     strip.text = ggplot2::element_text(
> >       size = 11,
> >       margin = ggplot2::margin(b = 4)
> >     )
> >   )
> > ```
> >
> > [![Three graphs side by side, each with nodes X, Y, R, and Y-star. Every graph has arrows from X to Y, from Y to Y-star, and from R to Y-star. The first graph has no arrow into R. The second adds an arrow from X to R. The third adds an arrow from Y to R.](incomplete-data_files/figure-revealjs/m-graph-plot-1.png)](incomplete-data_files/figure-revealjs/m-graph-plot-1.png "Figure 4: Missingness graphs for three missing-data mechanisms. X is fully observed, Y has missing values, R is its observation indicator, and Y^* is its proxy variable. The arrows into R are orange.")
> >
> > Figure 4: [Missingness graphs](#def-m-graph) for three [missing-data mechanisms](#def-missing-data-mechanism). $X$ is fully observed, $Y$ has missing values, $R$ is its [observation indicator](#def-observation-indicator), and $Y^*$ is its [proxy variable](#def-proxy-variable). The arrows into $R$ are orange.

> **NOTE:**
>
> **Definition 8 (Recoverable)**  
>
> Fix a set of assumptions about why values are missing, such as a [missingness graph](#def-m-graph). An [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) $\Delta$ is **recoverable** under those assumptions if a single function $g$ computes it from the [joint distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-distribution) of the recorded variables, whichever [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that fits the assumptions generated the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), as long as every possible combination of their values has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\mathbb{p}\mathopen{}\left(X, Y^*, R\right)\mathclose{}} > 0$ [\[2, Sec. 3\]](#ref-mohan2021graphical):
>
> $$\Delta= g\mathopen{}\left({\mathbb{p}\mathopen{}\left(X, Y^*, R\right)\mathclose{}}\right)\mathclose{}
> \tag{8}$$

> **NOTE:**
>
> **Example 7 (The mean under MCAR)**  
>
> Suppose values are [missing completely at random](#def-mcar), and some values are recorded, so ${\Pr\mathopen{}\left(R = 1\right)\mathclose{}} > 0$. Then $Y$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of $R$, so the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$ is
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= {{\mathbb{E}\mathopen{}\left[Y \mid R = 1\right]\mathclose{}}}
> \\ &\quad \text{(independence)}
> \\ &= {{\mathbb{E}\mathopen{}\left[Y^* \mid R = 1\right]\mathclose{}}}
> \\ &\quad \text{(the proxy equals } Y\text{ when } R = 1 \text{)}
> \end{aligned}
> \tag{9}$$
>
> The last [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) uses only recorded variables, so the population mean is [recoverable](#def-recoverable).

> **NOTE:**
>
> **Example 8 (Two populations with the same data (counterexample))**  
>
> Show R code
>
> ``` downlit
> p_high_a <- round(mean(hers_ldl$LDL1 > ldl_median), 2)
> seen_high <- p_high_a * pr_high
> seen_low <- (1 - p_high_a) * pr_low
> pr_seen <- seen_high + seen_low
> p_high_b <- seen_high / pr_seen
> ```
>
> Let $Y= 1$ for a woman whose year 1 LDL is over 141 mg/dL. Two [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) could give the same recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> - In population A, 36% of women have $Y= 1$. Their values are observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.4, and the other women’s values with probability 0.8. Values are [missing not at random](#def-mnar).
> - In population B, 22.0% of women have $Y= 1$. Every woman’s value is observed with probability 0.656. Values are [missing completely at random](#def-mcar).
>
> [Figure 5](#fig-not-recoverable) shows that both populations give 14.4% observed high values, 51.2% observed low values, and 34.4% missing values. No function of the recorded data can return a different answer for each population, so the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) with $Y= 1$ isn’t [recoverable](#def-recoverable) when the [mechanism](#def-missing-data-mechanism) could be either one.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > not_recoverable_levels <- c(
> >   "observed, high", "observed, low", "missing, low", "missing, high"
> > )
> > data.frame(
> >   population = rep(c("A", "B"), each = 4),
> >   value = factor(
> >     rep(not_recoverable_levels, times = 2),
> >     levels = rev(not_recoverable_levels)
> >   ),
> >   percent = 100 * c(
> >     seen_high, seen_low, 1 - p_high_a - seen_low, p_high_a - seen_high,
> >     seen_high, seen_low, 1 - p_high_b - seen_low, p_high_b - seen_high
> >   )
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = percent, y = population, fill = value) +
> >   ggplot2::geom_col(colour = "black", width = 0.6) +
> >   ggplot2::scale_fill_manual(
> >     values = c("#F4C09A", "#B5D6EA", "#1F82C0", "#D55E00"),
> >     guide = ggplot2::guide_legend(reverse = TRUE, nrow = 2)
> >   ) +
> >   ggplot2::labs(x = "Percent of women", y = "Population", fill = NULL) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two stacked horizontal bars, for populations A and B. The observed high and observed low segments have the same lengths in both bars. The missing part has the same total length but splits differently: population A has more missing high values than population B.](incomplete-data_files/figure-revealjs/not-recoverable-plot-1.png)](incomplete-data_files/figure-revealjs/not-recoverable-plot-1.png "Figure 5: Year 1 LDL in two populations that give the same recorded data. The lighter segments are values that the study doesn’t see.")
> >
> > Figure 5: Year 1 LDL in two [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) that give the same recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The lighter segments are values that the study doesn’t see.

# 4 Complete-case analysis

The simplest way to handle missing values is to leave out the people who have them. Most statistical software does so by default [\[1, Sec. 11.7\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Definition 9 (Complete case)**  
>
> A **complete case** is a person for whom every variable in the analysis is observed [\[1, Ch. 11\]](#ref-vittinghoff2e). If the analysis uses variables $1, \ldots, m$ with [observation indicators](#def-observation-indicator) $R_1, \ldots, R_m$, the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $C$ of a complete case is
>
> $$C \stackrel{\text{def}}{=}\prod_{j=1}^{m} R_j
> \tag{10}$$

> **NOTE:**
>
> **Example 9 (Complete cases among six women)**  
>
> Suppose an analysis uses the baseline and year 1 LDL values in [Table 1](#tbl-proxy-variable). Then 5 of the six women are [complete cases](#def-complete-case). The other woman has a baseline value but no year 1 value, so her [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is $C = 1 \cdot 0 = 0$.

> **NOTE:**
>
> **Definition 10 (Complete-case analysis, listwise deletion)**  
>
> A **complete-case analysis**, also called **listwise deletion**, drops every person who isn’t a [complete case](#def-complete-case) and analyzes the rest as if nobody else had been in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) [\[2, Sec. 3\]](#ref-mohan2021graphical), [\[7\]](#ref-wikipedia_listwise_deletion).

> **NOTE:**
>
> **Example 10 (A regression model in HERS)**  
>
> Show R code
>
> ``` downlit
> ldl_model_variables <- c(
>   "LDL1", "LDL", "HT", "BMI", "drinkany", "globrat"
> )
> ldl_model_data <- hers_all[ldl_model_variables]
> n_incomplete <- sum(!complete.cases(ldl_model_data))
> n_missing <- colSums(is.na(ldl_model_data))
> ```
>
> Suppose we regress year 1 LDL on baseline LDL, treatment arm, BMI, alcohol use, and self-rated health. [Figure 6](#fig-complete-case-counts) shows how many values are missing. Together they leave 174 of 2,763 women incomplete.
>
> By default, [`lm()`](https://rdrr.io/r/stats/lm.html) does a [complete-case analysis](#def-complete-case-analysis). It drops those women without a warning:
>
> Show R code
>
> ``` downlit
> ldl_fit <- lm(
>   LDL1 ~ LDL + HT + BMI + drinkany + factor(globrat),
>   data = hers_all
> )
> nobs(ldl_fit)
> #> [1] 2589
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > data.frame(
> >   variable = c(
> >     "year 1 LDL", "baseline LDL", "treatment arm", "BMI",
> >     "alcohol use", "self-rated health", "any variable"
> >   ),
> >   missing = c(n_missing, n_incomplete)
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = missing, y = reorder(variable, missing)) +
> >   ggplot2::geom_col(fill = "#1F82C0") +
> >   ggplot2::geom_text(ggplot2::aes(label = missing), hjust = -0.2) +
> >   ggplot2::scale_x_continuous(expand = c(0, 0, 0.1, 0)) +
> >   ggplot2::labs(x = "Women with a missing value", y = NULL) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Horizontal bars of the number of women with a missing value. Any variable is the longest bar, at just over 170, then year 1 LDL at 155, baseline LDL at 11, and BMI, self-rated health, and alcohol use at 5 or fewer. Treatment arm has none.](incomplete-data_files/figure-revealjs/complete-case-counts-plot-1.png)](incomplete-data_files/figure-revealjs/complete-case-counts-plot-1.png "Figure 6: Missing values in the variables of a regression model for year 1 LDL in HERS.")
> >
> > Figure 6: Missing values in the variables of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for year 1 LDL in HERS.

## 4.1 Conditional distributions

> **NOTE:**
>
> **Exercise 1 (The observed values in one group)** In [Example 4](#exm-mar), year 1 LDL values are observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.4 for every woman with high baseline LDL. The mean year 1 LDL of all those women is 149.6 mg/dL.
>
> What is the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) year 1 LDL of the women in that group whose value is observed?

> **NOTE:**
>
> *Solution 1* (The observed values in one group). Every woman in the group has the same chance of a recorded value, whatever her year 1 LDL is. The observed women are therefore a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the group, and their [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) year 1 LDL is the group’s mean, 149.6 mg/dL.

> **NOTE:**
>
> **Theorem 1 (Complete cases have the right conditional distribution when completeness doesn’t depend on the outcome)** Let $C$ indicate a [complete case](#def-complete-case), and suppose that $C$ and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$. Consider a predictor value $x$ for which a complete case has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), ${{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}} > 0$. Given that value, the outcome has the same [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) among the complete cases as in the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [\[2\]](#ref-mohan2021graphical), Corollary 1:
>
> $${{\mathbb{p}\mathopen{}\left(Y= y \mid X= x, C = 1\right)\mathclose{}}} = {{\mathbb{p}\mathopen{}\left(Y= y \mid X= x\right)\mathclose{}}}
> \tag{11}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{p}\mathopen{}\left(Y= y \mid X= x, C = 1\right)\mathclose{}}}
> &= \frac{{{\mathbb{p}\mathopen{}\left(Y= y, C = 1 \mid X= x\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}}}
> \\ &\quad \text{(definition of a conditional distribution)}
> \\ &= \frac{{{\mathbb{p}\mathopen{}\left(Y= y \mid X= x\right)\mathclose{}}} \, {{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}}}
> \\ &\quad \text{(conditional independence)}
> \\ &= {{\mathbb{p}\mathopen{}\left(Y= y \mid X= x\right)\mathclose{}}}
> \\ &\quad \text{(cancel)}
> \end{aligned}
> \tag{12}$$

> **NOTE:**
>
> **Example 11 (Group means among the complete cases)** [Figure 7](#fig-cc-conditional) shows the mean year 1 LDL in each baseline group. Under the [mechanism](#def-missing-data-mechanism) of [Example 4](#exm-mar), the [complete cases](#def-complete-case) have the same group [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) as all women, as [Theorem 1](#thm-cc-conditional) says. Under the mechanism of [Example 5](#exm-mnar), completeness depends on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and the complete cases’ means are too low in both groups.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > cc_groups <- c(
> >   "all women",
> >   "complete cases, missing at random",
> >   "complete cases, missing not at random"
> > )
> > observed_weights <- cbind(1, pr_mar, pr_mnar)
> > group_means <- rowsum(hers_ldl$LDL1 * observed_weights, hers_ldl$high_ldl) /
> >   rowsum(observed_weights, hers_ldl$high_ldl)
> > baseline_groups <- c("low baseline LDL", "high baseline LDL")
> > data.frame(
> >   baseline = factor(rep(baseline_groups, times = 3), levels = baseline_groups),
> >   women = rep(cc_groups, each = 2),
> >   mean = as.vector(group_means)
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = baseline, y = mean, colour = women, shape = women) +
> >   ggplot2::geom_point(size = 3, position = ggplot2::position_dodge(0.4)) +
> >   ggplot2::scale_colour_manual(values = c("#1F82C0", "#009E73", "#D55E00")) +
> >   ggplot2::labs(
> >     x = NULL, y = "Mean LDL at year 1 (mg/dL)", colour = NULL, shape = NULL
> >   ) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom") +
> >   ggplot2::guides(colour = ggplot2::guide_legend(nrow = 3))
> > ```
> >
> > [![Dot plot of mean year 1 LDL for women with low and high baseline LDL. In each group, the dot for complete cases under missing at random is level with the all-women dot, near 115 and 150. The dot for complete cases under missing not at random is lower, near 111 and 140.](incomplete-data_files/figure-revealjs/cc-conditional-plot-1.png)](incomplete-data_files/figure-revealjs/cc-conditional-plot-1.png "Figure 7: Mean year 1 LDL by baseline LDL,  among all women and among the complete cases under two missing-data mechanisms.")
> >
> > Figure 7: Mean year 1 LDL by baseline LDL, among all women and among the [complete cases](#def-complete-case) under two [missing-data mechanisms](#def-missing-data-mechanism).

> **NOTE:**
>
> *Remark 2* (Model the variables that affect missingness). The condition of [Theorem 1](#thm-cc-conditional) can fail when the model leaves out a variable that affects both missingness and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Suppose we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean year 1 LDL in each treatment arm under the [mechanism](#def-missing-data-mechanism) of [Example 4](#exm-mar), and leave baseline LDL out of the model. The mean among the [complete cases](#def-complete-case) is then too low in each arm, because women with high baseline LDL are less likely to be complete cases and tend to have higher year 1 LDL.

> **NOTE:**
>
> *Remark 3* (Predictors can be missing too). [Theorem 1](#thm-cc-conditional) also covers missing values of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). The predictor may even affect its own missingness, as long as completeness doesn’t depend on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) given the predictors.

## 4.2 Population means

The [complete cases](#def-complete-case) can have a different mix of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) values from the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), so their overall mean can be wrong when every group mean is right [\[1, Sec. 11.2.1.4\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Exercise 2 (The proportion among the complete cases)** Half of a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has a disease. Let $Y= 1$ for a diseased person and $Y= 0$ for a healthy one. The study records disease status with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.4 for a diseased person, and with probability 0.8 for a healthy one. A person whose status is recorded is a [complete case](#def-complete-case), with $C = 1$.
>
> Find the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the complete cases who are diseased.

> **NOTE:**
>
> *Solution 2* (The proportion among the complete cases). $$\begin{aligned}
> {{\Pr\mathopen{}\left(Y= 1 \mid C = 1\right)\mathclose{}}}
> &= \frac{{\Pr\mathopen{}\left(Y= 1, C = 1\right)\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \\ &\quad \text{(definition of conditional probability)}
> \\ &= \frac{0.5 \cdot 0.4}{0.5 \cdot 0.4 + 0.5 \cdot 0.8}
> \\ &\quad \text{(law of total probability)}
> \\ &= \frac{0.2}{0.2 + 0.4}
> \\ &\quad \text{(multiply)}
> \\ &= \frac{1}{3}
> \\ &\quad \text{(add and divide)}
> \end{aligned}
> \tag{13}$$
>
> One third of the [complete cases](#def-complete-case) are diseased, compared with half of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population).

> **NOTE:**
>
> **Theorem 2 (The complete-case mean is off by a covariance divided by the chance of a complete case)** Let $C$ indicate a [complete case](#def-complete-case), and suppose that a complete case has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), ${\Pr\mathopen{}\left(C = 1\right)\mathclose{}} > 0$. The mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) among the complete cases, ${{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}}$, differs from the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}$ by the [covariance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cov) ${\operatorname{Cov}\mathopen{}\left(Y, C\right)\mathclose{}}$ between the outcome and $C$, divided by the probability ${\Pr\mathopen{}\left(C = 1\right)\mathclose{}}$ of a complete case:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = \frac{{\operatorname{Cov}\mathopen{}\left(Y, C\right)\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \tag{14}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= \frac{{\mathbb{E}\mathopen{}\left[YC\right]\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> \\ &\quad \text{(} C \text{ is 0 or 1)}
> \\ &= \frac{{\mathbb{E}\mathopen{}\left[YC\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} \, {\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \\ &\quad \text{(common denominator)}
> \\ &= \frac{{\mathbb{E}\mathopen{}\left[YC\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} \, {\mathbb{E}\mathopen{}\left[C\right]\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \\ &\quad \text{(mean of an indicator)}
> \\ &= \frac{{\operatorname{Cov}\mathopen{}\left(Y, C\right)\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \\ &\quad \text{(covariance formula)}
> \end{aligned}
> \tag{15}$$

> **NOTE:**
>
> **Example 12 (The bias in year 1 LDL)**  
>
> Show R code
>
> ``` downlit
> ldl_year1 <- hers_ldl$LDL1
> cov_ldl_complete <- mean(ldl_year1 * pr_mar) - mean(ldl_year1) * mean(pr_mar)
> bias_from_covariance <- cov_ldl_complete / mean(pr_mar)
> bias_from_means <- mean_observed(ldl_year1, pr_mar) - mean(ldl_year1)
> c(covariance = bias_from_covariance, means = bias_from_means)
> #> covariance      means 
> #>   -5.71896   -5.71896
> ```
>
> Under the [mechanism](#def-missing-data-mechanism) of [Example 4](#exm-mar), women with high baseline LDL are less likely to be [complete cases](#def-complete-case). They also tend to have higher year 1 LDL, so the [covariance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cov) is negative. [Theorem 2](#thm-cc-mean-bias) gives a [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) of -5.7 mg/dL, which matches the direct comparison of the two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

# 5 Checking the mechanism

The recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can rule out some [mechanisms](#def-missing-data-mechanism). If a baseline variable is associated with which values are missing, the values aren’t [missing completely at random](#def-mcar) [\[1, Sec. 11.6\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 13 (Baseline predictors of a missing LDL value in HERS)**  
>
> Show R code
>
> ``` downlit
> hers_observed <- hers_all |>
>   dplyr::mutate(observed = as.integer(!is.na(LDL1)))
> observed_fit <- glm(
>   observed ~ HT + I(age / 10) + nonwhite + exercise + diabetes +
>     poorfair + I(LDL / 10),
>   family = binomial,
>   data = hers_observed
> )
> stopifnot(observed_fit$converged)
> observed_or <- data.frame(
>   term = c(
>     "hormone therapy arm", "age (per 10 years)", "nonwhite",
>     "exercises 3+ times per week", "diabetes", "poor or fair health",
>     "baseline LDL (per 10 mg/dL)"
>   ),
>   estimate = exp(coef(observed_fit)[-1]),
>   lower = exp(confint.default(observed_fit)[-1, 1]),
>   upper = exp(confint.default(observed_fit)[-1, 2])
> )
> health_or <- observed_or[observed_or$term == "poor or fair health", ]
> pct_missing <- sprintf(
>   "%.1f",
>   100 * tapply(is.na(hers_all$LDL1), hers_all$poorfair, mean)
> )
> ```
>
> [Figure 8](#fig-hers-missingness) shows a [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) of the [observation indicator](#def-observation-indicator) on baseline variables, using the 2,749 women who have all of them. In the whole study, the year 1 value is missing for 10.5% of women who rated their health poor or fair, and for 4.0% of the other women. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for poor or fair health is 0.42, with a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from 0.30 to 0.60. That confidence interval excludes 1, so the values don’t appear to be [missing completely at random](#def-mcar).
>
> The values might be [missing at random](#def-mar) given these baseline variables. The [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can’t confirm it, because the year 1 values that would tell us are the missing ones.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(observed_or) +
> >   ggplot2::aes(x = estimate, y = reorder(term, estimate)) +
> >   ggplot2::geom_vline(xintercept = 1, colour = "grey60") +
> >   ggplot2::geom_segment(ggplot2::aes(x = lower, xend = upper)) +
> >   ggplot2::geom_point(size = 2.5, colour = "#1F82C0") +
> >   ggplot2::scale_x_log10() +
> >   ggplot2::labs(x = "Odds ratio for an observed value (log scale)", y = NULL) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Odds ratios with 95% confidence intervals for having an observed year 1 LDL value. Poor or fair health has the lowest odds ratio, near 0.4, followed by nonwhite, near 0.55, and both intervals are under 1. Exercise has the only estimate over 1, near 1.4, and its interval includes 1.](incomplete-data_files/figure-revealjs/hers-missingness-plot-1.png)](incomplete-data_files/figure-revealjs/hers-missingness-plot-1.png "Figure 8: Estimated odds ratios and 95% confidence intervals for having an observed year 1 LDL value in HERS.")
> >
> > Figure 8: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) and 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for having an observed year 1 LDL value in HERS.

Mohan and Pearl [\[2, Sec. 4.2\]](#ref-mohan2021graphical) show that [missing at random](#def-mar) has consequences that data can contradict only if two or more variables have missing values. Data can contradict the assumption in that case, but they can never confirm it. Defending it takes knowledge of why values went missing, and a [missingness graph](#def-m-graph) puts that knowledge where readers can question it.

# References

\[1\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[2\]

K. Mohan and J. Pearl, “Graphical models for processing missing data,” *Journal of the American Statistical Association*, vol. 116, no. 534, pp. 1023–1037, 2021, doi: [10.1080/01621459.2021.1874961](https://doi.org/10.1080/01621459.2021.1874961).

\[3\]

Wiktionary contributors, “MCAR — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/MCAR>

\[4\]

Wikipedia contributors, “Missing data — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Missing_data>

\[5\]

Wiktionary contributors, “MAR — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/MAR>

\[6\]

Wiktionary contributors, “MNAR — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/MNAR>

\[7\]

Wikipedia contributors, “Listwise deletion — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Listwise_deletion>

Back to top
