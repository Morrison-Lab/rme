# Incomplete Data

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Why values are missing, and what that does to an analysis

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
> - [conditional independence](https://morrison-lab.github.io/pds/independence.html#def-cind) and [conditional expectation](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation)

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
> **Definition 1.1 (Observation indicator, response indicator)**
>
> The **observation indicator** of a variable $Y$, also called the **response indicator**, is the [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $R$ for whether $Y$ was recorded [\[1, Sec. 11.2.1\]](#ref-vittinghoff2e):
>
> $$R \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(Y\text{ is observed}\right)\mathclose{}}
> \tag{1.1}$$

> **NOTE:**
>
> **Definition 1.2 (Proxy variable)**
>
> The **proxy variable** $Y^*$ of a variable $Y$ with [observation indicator](#def-observation-indicator) $R$ is the entry that the [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) holds [\[2, Sec. 2.1\]](#ref-mohan2021graphical):
>
> $$Y^* \stackrel{\text{def}}{=}
> \begin{cases}
> Y& \text{if } R = 1 \\
> \text{missing} & \text{if } R = 0
> \end{cases}
> \tag{1.2}$$

> **NOTE:**
>
> **Example 1.1 (Year 1 LDL cholesterol in HERS)**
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
> > Table 1.1: LDL cholesterol (mg/dL) for six women in HERS. The year 1 value is missing for one of them.
>
> In the whole study, the year 1 value is missing for 155 of 2,763 women.

> **NOTE:**
>
> *Remark 1.1* (The coding of the indicator). Sources disagree about the coding. Vittinghoff et al. [\[1, Sec. 11.2.1\]](#ref-vittinghoff2e) set $R = 1$ for a recorded value, as these notes do. Mohan and Pearl [\[2, Sec. 2.1\]](#ref-mohan2021graphical) set $R = 1$ for a missing value. Check the coding before you copy an equation from another source.

# 2 Missing-data mechanisms

In this section and the next, $Y$ is a variable with missing values and [observation indicator](#def-observation-indicator) $R$, and $X$ is a variable that is recorded for everyone. $X$ can stand for several variables together.

> **NOTE:**
>
> **Definition 2.1 (Missing-data mechanism)**
>
> The **missing-data mechanism** of $Y$ is the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) $\pi$ of observing $Y$, as a function of the values of $X$ and $Y$ [\[1, Sec. 11.2.1\]](#ref-vittinghoff2e):
>
> $$\pi(x, y) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}}
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (A laboratory’s detection limit)**
>
> Suppose a laboratory can’t detect an LDL value under 20 mg/dL, and records every other value. Whatever the baseline LDL $x$ is, the [mechanism](#def-missing-data-mechanism) for year 1 LDL is
>
> $$\pi(x, y) =
> \begin{cases}
> 0 & \text{if } y< 20 \\
> 1 & \text{if } y\ge 20
> \end{cases}
> \tag{2.2}$$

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
> **Definition 2.2 (Missing completely at random, MCAR)** Values of $Y$ are **missing completely at random** (**MCAR**) if the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of observing $Y$ is the same for every value of $X$ and $Y$ [\[1, Sec. 11.2.1.1\]](#ref-vittinghoff2e), [\[3\]](#ref-wiktionary_mcar), [\[4\]](#ref-wikipedia_missing_data):
>
> $${{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}} = {\Pr\mathopen{}\left(R = 1\right)\mathclose{}}
> \tag{2.3}$$

> **NOTE:**
>
> **Example 2.2 (Blood tubes lost by accident)** Suppose the laboratory drops some of the year 1 blood tubes, so each woman’s LDL value is observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.6, whatever her LDL is. The values are [missing completely at random](#def-mcar).
>
> [Figure 2.1](#fig-mcar) compares the women whose value is observed with the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). The two curves match, and so do the two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_observed(rep(pr_mcar, nrow(hers_ldl)))
> > ```
> >
> > [![Two density curves of year 1 LDL cholesterol, for all women and for women with an observed value. The curves lie on top of each other, and so do the two vertical lines at their means, near 132.](incomplete-data_files/figure-revealjs/mcar-plot-1.png)](incomplete-data_files/figure-revealjs/mcar-plot-1.png "Figure 2.1: Year 1 LDL cholesterol when values are missing completely at random. Vertical lines mark the means.")
> >
> > Figure 2.1: Year 1 LDL cholesterol when values are [missing completely at random](#def-mcar). Vertical lines mark the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> **Definition 2.3 (Missing at random, MAR)** Values of $Y$ are **missing at random** (**MAR**) given a fully observed $X$ if the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of observing $Y$ may depend on $X$ but doesn’t also depend on $Y$ [\[1, Sec. 11.2.1.3\]](#ref-vittinghoff2e), [\[4\]](#ref-wikipedia_missing_data), [\[5\]](#ref-wiktionary_mar):
>
> $${{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}} = {{\Pr\mathopen{}\left(R = 1 \mid X= x\right)\mathclose{}}}
> \tag{2.4}$$

> **NOTE:**
>
> **Example 2.3 (Women with high baseline LDL skip the visit)** Let $X= 1$ for a woman whose baseline LDL is over the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median), 141 mg/dL, and let $X= 0$ for the other women. Suppose the year 1 value is observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.8 when $X= 0$ and with probability 0.4 when $X= 1$. Baseline LDL is recorded for every woman, so the year 1 values are [missing at random](#def-mar) given $X$. Vittinghoff et al. [\[1, Sec. 11.2.1.2\]](#ref-vittinghoff2e) call this special case *covariate-dependent [missing completely at random](#def-mcar)*.
>
> [Figure 2.2](#fig-mar) shows that the recorded values are too low as a group. Their mean is 126.6 mg/dL, and the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is 132.3 mg/dL.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_observed(pr_mar)
> > ```
> >
> > [![Two density curves of year 1 LDL cholesterol. The curve for women with an observed value is shifted to the left of the curve for all women, with a mean near 127 instead of 132.](incomplete-data_files/figure-revealjs/mar-plot-1.png)](incomplete-data_files/figure-revealjs/mar-plot-1.png "Figure 2.2: Year 1 LDL cholesterol when values are missing at random given baseline LDL.  Vertical lines mark the means.")
> >
> > Figure 2.2: Year 1 LDL cholesterol when values are [missing at random](#def-mar) given baseline LDL. Vertical lines mark the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> **Definition 2.4 (Missing not at random, MNAR)** Values of $Y$ are **missing not at random** (**MNAR**) if the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) of observing $Y$ depends on $Y$ even among people with the same $X$ [\[1, Sec. 11.2.1.4\]](#ref-vittinghoff2e), [\[4\]](#ref-wikipedia_missing_data), [\[6\]](#ref-wiktionary_mnar), so some $x$ and $y$ have
>
> $${{\Pr\mathopen{}\left(R = 1 \mid X= x, Y= y\right)\mathclose{}}} \ne {{\Pr\mathopen{}\left(R = 1 \mid X= x\right)\mathclose{}}}
> \tag{2.5}$$

> **NOTE:**
>
> **Example 2.4 (Women with high year 1 LDL skip the visit)** Now suppose the chance of a recorded value depends on the year 1 value itself. It is 0.8 for a woman whose year 1 LDL is 141 mg/dL or less, and 0.4 for the other women. The year 1 values are [missing not at random](#def-mnar).
>
> [Figure 2.3](#fig-mnar) shows a mean of 123.6 mg/dL among the recorded values, which is further from the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of 132.3 mg/dL than in [Example 2.3](#exm-mar).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_observed(pr_mnar)
> > ```
> >
> > [![Two density curves of year 1 LDL cholesterol. The curve for women with an observed value has a taller peak on the left and a thinner right tail than the curve for all women, with a mean near 124 instead of 132.](incomplete-data_files/figure-revealjs/mnar-plot-1.png)](incomplete-data_files/figure-revealjs/mnar-plot-1.png "Figure 2.3: Year 1 LDL cholesterol when values are missing not at random. Vertical lines mark the means.")
> >
> > Figure 2.3: Year 1 LDL cholesterol when values are [missing not at random](#def-mnar). Vertical lines mark the [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

# 3 Missingness graphs

Whether values are [missing at random](#def-mar) depends on why they are missing. We can draw our assumptions about the reasons as arrows, and then read the [mechanism](#def-missing-data-mechanism) from the arrows.

> **NOTE:**
>
> **Definition 3.1 (Missingness graph, m-graph)**
>
> A **missingness graph**, also called an **m-graph**, is a [directed acyclic graph](../chapters/causal-inference.llms.md#sec-pred-sel-dag) of a study’s variables. For each variable with missing values, it also shows the [observation indicator](#def-observation-indicator) and the [proxy variable](#def-proxy-variable), with an arrow into the proxy variable from the variable itself and from the observation indicator [\[2, Sec. 2.1\]](#ref-mohan2021graphical).

> **NOTE:**
>
> **Example 3.1 (Graphs for the three mechanisms)** [Figure 3.1](#fig-m-graph) draws a [missingness graph](#def-m-graph) for each of [Example 2.2](#exm-mcar), [Example 2.3](#exm-mar), and [Example 2.4](#exm-mnar), with baseline LDL as $X$ and year 1 LDL as $Y$. The arrows into $R$ say why values are missing:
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
> > [![Three graphs side by side, each with nodes X, Y, R, and Y-star. Every graph has arrows from X to Y, from Y to Y-star, and from R to Y-star. The first graph has no arrow into R. The second adds an arrow from X to R. The third adds an arrow from Y to R.](incomplete-data_files/figure-revealjs/m-graph-plot-1.png)](incomplete-data_files/figure-revealjs/m-graph-plot-1.png "Figure 3.1: Missingness graphs for three missing-data mechanisms. X is fully observed, Y has missing values, R is its observation indicator, and Y^* is its proxy variable. The arrows into R are orange.")
> >
> > Figure 3.1: [Missingness graphs](#def-m-graph) for three [missing-data mechanisms](#def-missing-data-mechanism). $X$ is fully observed, $Y$ has missing values, $R$ is its [observation indicator](#def-observation-indicator), and $Y^*$ is its [proxy variable](#def-proxy-variable). The arrows into $R$ are orange.

> **NOTE:**
>
> **Definition 3.2 (Recoverable)**
>
> Fix a set of assumptions about why values are missing, such as a [missingness graph](#def-m-graph). An [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) $\Delta$ is **recoverable** under those assumptions if a single function $g$ computes it from the [joint distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-distribution) of the recorded variables, whichever [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) that fits the assumptions generated the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), as long as every possible combination of their values has [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\mathbb{p}\mathopen{}\left(X, Y^*, R\right)\mathclose{}} > 0$ [\[2, Sec. 3\]](#ref-mohan2021graphical):
>
> $$\Delta= g\mathopen{}\left({\mathbb{p}\mathopen{}\left(X, Y^*, R\right)\mathclose{}}\right)\mathclose{}
> \tag{3.1}$$

> **NOTE:**
>
> **Example 3.2 (The mean under MCAR)**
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
> \tag{3.2}$$
>
> The last [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) uses only recorded variables, so the population mean is [recoverable](#def-recoverable).

> **NOTE:**
>
> **Example 3.3 (Two populations with the same data (counterexample))**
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
> [Figure 3.2](#fig-not-recoverable) shows that both populations give 14.4% observed high values, 51.2% observed low values, and 34.4% missing values. No function of the recorded data can return a different answer for each population, so the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) with $Y= 1$ isn’t [recoverable](#def-recoverable) when the [mechanism](#def-missing-data-mechanism) could be either one.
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
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Two stacked horizontal bars, for populations A and B. The observed high and observed low segments have the same lengths in both bars. The missing part has the same total length but splits differently: population A has more missing high values than population B.](incomplete-data_files/figure-revealjs/not-recoverable-plot-1.png)](incomplete-data_files/figure-revealjs/not-recoverable-plot-1.png "Figure 3.2: Year 1 LDL in two populations that give the same recorded data. The lighter segments are values that the study doesn’t see.")
> >
> > Figure 3.2: Year 1 LDL in two [populations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) that give the same recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The lighter segments are values that the study doesn’t see.

# 4 Complete-case analysis

The simplest way to handle missing values is to leave out the people who have them. Most statistical software does so by default [\[1, Sec. 11.7\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Definition 4.1 (Complete case)**
>
> A **complete case** is a person for whom every variable in the analysis is observed [\[1, Ch. 11\]](#ref-vittinghoff2e). If the analysis uses variables $1, \ldots, m$ with [observation indicators](#def-observation-indicator) $R_1, \ldots, R_m$, the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) $C$ of a complete case is
>
> $$C \stackrel{\text{def}}{=}\prod_{j=1}^{m} R_j
> \tag{4.1}$$

> **NOTE:**
>
> **Example 4.1 (Complete cases among six women)**
>
> Suppose an analysis uses the baseline and year 1 LDL values in [Table 1.1](#tbl-proxy-variable). Then 5 of the six women are [complete cases](#def-complete-case). The other woman has a baseline value but no year 1 value, so her [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) is $C = 1 \cdot 0 = 0$.

> **NOTE:**
>
> **Definition 4.2 (Complete-case analysis, listwise deletion)**
>
> A **complete-case analysis**, also called **listwise deletion**, drops every person who isn’t a [complete case](#def-complete-case) and analyzes the rest as if nobody else had been in the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) [\[2, Sec. 3\]](#ref-mohan2021graphical), [\[7\]](#ref-wikipedia_listwise_deletion).

> **NOTE:**
>
> **Example 4.2 (A regression model in HERS)**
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
> Suppose we regress year 1 LDL on baseline LDL, treatment arm, BMI, alcohol use, and self-rated health. [Figure 4.1](#fig-complete-case-counts) shows how many values are missing. Together they leave 174 of 2,763 women incomplete.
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
> >   ggplot2::labs(x = "Women with a missing value", y = NULL)
> > ```
> >
> > [![Horizontal bars of the number of women with a missing value. Any variable is the longest bar, at just over 170, then year 1 LDL at 155, baseline LDL at 11, and BMI, self-rated health, and alcohol use at 5 or fewer. Treatment arm has none.](incomplete-data_files/figure-revealjs/complete-case-counts-plot-1.png)](incomplete-data_files/figure-revealjs/complete-case-counts-plot-1.png "Figure 4.1: Missing values in the variables of a regression model for year 1 LDL in HERS.")
> >
> > Figure 4.1: Missing values in the variables of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for year 1 LDL in HERS.

## 4.1 Conditional distributions

> **NOTE:**
>
> **Exercise 4.1 (The observed values in one group)** In [Example 2.3](#exm-mar), year 1 LDL values are observed with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.4 for every woman with high baseline LDL. The mean year 1 LDL of all those women is 149.6 mg/dL.
>
> What is the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) year 1 LDL of the women in that group whose value is observed?

> **NOTE:**
>
> *Solution 4.1* (The observed values in one group). Every woman in the group has the same chance of a recorded value, whatever her year 1 LDL is. The observed women are therefore a [random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) of the group, and their [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) year 1 LDL is the group’s mean, 149.6 mg/dL.

> **NOTE:**
>
> **Theorem 4.1 (Complete cases have the right conditional distribution when completeness doesn’t depend on the outcome)** Let $C$ indicate a [complete case](#def-complete-case), and suppose that $C$ and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$. Consider a predictor value $x$ for which a complete case has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), ${{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}} > 0$. Given that value, the outcome has the same [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) among the complete cases as in the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) [\[2, Corollary 1\]](#ref-mohan2021graphical):
>
> $${{\mathbb{p}\mathopen{}\left(Y= y \mid X= x, C = 1\right)\mathclose{}}} = {{\mathbb{p}\mathopen{}\left(Y= y \mid X= x\right)\mathclose{}}}
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {{\mathbb{p}\mathopen{}\left(Y= y \mid X= x, C = 1\right)\mathclose{}}}
> &= \frac{{{\mathbb{p}\mathopen{}\left(Y= y, C = 1 \mid X= x\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}}}
> \\ &\quad \text{(definition of a conditional distribution)}
> \\ &= \frac{{{\mathbb{p}\mathopen{}\left(Y= y \mid X= x\right)\mathclose{}}} \, {{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}}}
> \\ &\quad \text{(conditional independence)}
> \\ &= {{\mathbb{p}\mathopen{}\left(Y= y \mid X= x\right)\mathclose{}}}
> \\ &\quad \text{(divide top and bottom by } {{\Pr\mathopen{}\left(C = 1 \mid X= x\right)\mathclose{}}} \text{)}
> \end{aligned}
> \tag{4.3}$$

> **NOTE:**
>
> **Example 4.3 (Group means among the complete cases)** [Figure 4.2](#fig-cc-conditional) shows the mean year 1 LDL in each baseline group. Under the [mechanism](#def-missing-data-mechanism) of [Example 2.3](#exm-mar), the [complete cases](#def-complete-case) have the same group [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) as all women, as [Theorem 4.1](#thm-cc-conditional) says. Under the mechanism of [Example 2.4](#exm-mnar), completeness depends on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and the complete cases’ means are too low in both groups.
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
> >   ggplot2::theme(legend.position = "bottom") +
> >   ggplot2::guides(colour = ggplot2::guide_legend(nrow = 3))
> > ```
> >
> > [![Dot plot of mean year 1 LDL for women with low and high baseline LDL. In each group, the dot for complete cases under missing at random is level with the all-women dot, near 115 and 150. The dot for complete cases under missing not at random is lower, near 111 and 140.](incomplete-data_files/figure-revealjs/cc-conditional-plot-1.png)](incomplete-data_files/figure-revealjs/cc-conditional-plot-1.png "Figure 4.2: Mean year 1 LDL by baseline LDL,  among all women and among the complete cases under two missing-data mechanisms.")
> >
> > Figure 4.2: Mean year 1 LDL by baseline LDL, among all women and among the [complete cases](#def-complete-case) under two [missing-data mechanisms](#def-missing-data-mechanism).

> **NOTE:**
>
> *Remark 4.1* (Model the variables that affect missingness). The condition of [Theorem 4.1](#thm-cc-conditional) can fail when the model leaves out a variable that affects both missingness and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Suppose we [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean year 1 LDL in each treatment arm under the [mechanism](#def-missing-data-mechanism) of [Example 2.3](#exm-mar), and leave baseline LDL out of the model. The mean among the [complete cases](#def-complete-case) is then too low in each arm, because women with high baseline LDL are less likely to be complete cases and tend to have higher year 1 LDL.

> **NOTE:**
>
> *Remark 4.2* (Predictors can be missing too). [Theorem 4.1](#thm-cc-conditional) also covers missing values of a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). The predictor may even affect its own missingness, as long as completeness doesn’t depend on the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) given the predictors.

## 4.2 Population means

The [complete cases](#def-complete-case) can have a different mix of [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) values from the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), so their overall mean can be wrong when every group mean is right [\[1, Sec. 11.2.1.4\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Exercise 4.2 (The proportion among the complete cases)** Half of a [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has a disease. Let $Y= 1$ for a diseased person and $Y= 0$ for a healthy one. The study records disease status with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.4 for a diseased person, and with probability 0.8 for a healthy one. A person whose status is recorded is a [complete case](#def-complete-case), with $C = 1$.
>
> Find the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the complete cases who are diseased.

> **NOTE:**
>
> *Solution 4.2* (The proportion among the complete cases). $$\begin{aligned}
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
> \tag{4.4}$$
>
> One third of the [complete cases](#def-complete-case) are diseased, compared with half of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population).

> **NOTE:**
>
> **Theorem 4.2 (The complete-case mean is off by a covariance divided by the chance of a complete case)** Let $C$ indicate a [complete case](#def-complete-case), and suppose that a complete case has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), ${\Pr\mathopen{}\left(C = 1\right)\mathclose{}} > 0$. The mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) among the complete cases, ${{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}}$, differs from the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}$ by the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) ${\operatorname{Cov}\mathopen{}\left(Y, C\right)\mathclose{}}$ between the outcome and $C$, divided by the probability ${\Pr\mathopen{}\left(C = 1\right)\mathclose{}}$ of a complete case:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = \frac{{\operatorname{Cov}\mathopen{}\left(Y, C\right)\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \tag{4.5}$$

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
> \tag{4.6}$$

> **NOTE:**
>
> **Example 4.4 (The bias in year 1 LDL)**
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
> Under the [mechanism](#def-missing-data-mechanism) of [Example 2.3](#exm-mar), women with high baseline LDL are less likely to be [complete cases](#def-complete-case). They also tend to have higher year 1 LDL, so the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) is negative. [Theorem 4.2](#thm-cc-mean-bias) gives a [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) of -5.7 mg/dL, which matches the direct comparison of the two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).

> **NOTE:**
>
> **Corollary 4.1 (The complete-case bias is a covariance of two conditional means if completeness depends only on the predictors)** In the setting of [Theorem 4.2](#thm-cc-mean-bias), suppose that $C$ and the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$. Two [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the predictors matter:
>
> - the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}$ of the outcome
> - the [conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) ${{\Pr\mathopen{}\left(C = 1 \mid X\right)\mathclose{}}}$ of a [complete case](#def-complete-case)
>
> The mean outcome ${{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}}$ among the complete cases differs from the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}$ by the [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) ${\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\Pr\mathopen{}\left(C = 1 \mid X\right)\mathclose{}}}\right)\mathclose{}}$ of these two functions, divided by the probability ${\Pr\mathopen{}\left(C = 1\right)\mathclose{}}$ of a complete case:
>
> $${{\mathbb{E}\mathopen{}\left[Y \mid C = 1\right]\mathclose{}}} - {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = \frac{{\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\Pr\mathopen{}\left(C = 1 \mid X\right)\mathclose{}}}\right)\mathclose{}}}{{\Pr\mathopen{}\left(C = 1\right)\mathclose{}}}
> \tag{4.7}$$

> **NOTE:**
>
> *Proof*. The [law of total covariance](https://morrison-lab.github.io/pds/covariance.html#thm-total-cov) splits the covariance in [Equation 4.5](#eq-cc-mean-bias):
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(Y, C\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Cov}\mathopen{}\left(Y, C \mid X\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\mathbb{E}\mathopen{}\left[C \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(law of total covariance)}
> \\ &= {\mathbb{E}\mathopen{}\left[0\right]\mathclose{}} + {\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\mathbb{E}\mathopen{}\left[C \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(conditional independence)}
> \\ &= {\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\mathbb{E}\mathopen{}\left[C \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(the mean of 0 is 0)}
> \\ &= {\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\Pr\mathopen{}\left(C = 1 \mid X\right)\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(mean of an indicator)}
> \end{aligned}
> \tag{4.8}$$
>
> Substitute the last line into [Equation 4.5](#eq-cc-mean-bias).

> **NOTE:**
>
> **Example 4.5 (The bias from the two baseline groups)**
>
> Under the [mechanism](#def-missing-data-mechanism) of [Example 2.3](#exm-mar), the chance of a [complete case](#def-complete-case) depends only on the baseline group. The next chunk replaces each woman’s year 1 LDL by the mean of her group.
>
> Show R code
>
> ``` downlit
> group_mean <- ave(hers_ldl$LDL1, hers_ldl$high_ldl)
> cov_group <- mean(group_mean * pr_mar) - mean(group_mean) * mean(pr_mar)
> bias_from_groups <- cov_group / mean(pr_mar)
> stopifnot(abs(bias_from_groups - bias_from_covariance) < 1e-8)
> bias_from_groups
> #> [1] -5.71896
> ```
>
> This [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) is the same number as in [Example 4.4](#exm-cc-mean-bias), as [Corollary 4.1](#cor-cc-mean-bias-mar) says. It is negative because the group with the larger mean has the smaller chance of a complete case. The [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) and the bias would be 0 if the two groups had the same mean. They would also be 0 if the two groups had the same chance of a complete case.

# 5 Checking the mechanism

The recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can rule out some [mechanisms](#def-missing-data-mechanism). If a baseline variable is associated with which values are missing, the values aren’t [missing completely at random](#def-mcar) [\[1, Sec. 11.6\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 5.1 (Baseline predictors of a missing LDL value in HERS)**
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
> [Figure 5.1](#fig-hers-missingness) shows a [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) of the [observation indicator](#def-observation-indicator) on baseline variables, using the 2,749 women who have all of them. In the whole study, the year 1 value is missing for 10.5% of women who rated their health poor or fair, and for 4.0% of the other women. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for poor or fair health is 0.42, with a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from 0.30 to 0.60. That confidence interval excludes 1, so the values don’t appear to be [missing completely at random](#def-mcar).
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
> >   ggplot2::labs(x = "Odds ratio for an observed value (log scale)", y = NULL)
> > ```
> >
> > [![Odds ratios with 95% confidence intervals for having an observed year 1 LDL value. Poor or fair health has the lowest odds ratio, near 0.4, followed by nonwhite, near 0.55, and both intervals are under 1. Exercise has the only estimate over 1, near 1.4, and its interval includes 1.](incomplete-data_files/figure-revealjs/hers-missingness-plot-1.png)](incomplete-data_files/figure-revealjs/hers-missingness-plot-1.png "Figure 5.1: Estimated odds ratios and 95% confidence intervals for having an observed year 1 LDL value in HERS.")
> >
> > Figure 5.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) and 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for having an observed year 1 LDL value in HERS.

Mohan and Pearl [\[2, Sec. 4.2\]](#ref-mohan2021graphical) show that [missing at random](#def-mar) has consequences that data can contradict only if two or more variables have missing values. Data can contradict the assumption in that case, but they can never confirm it. Defending it takes knowledge of why values went missing, and a [missingness graph](#def-m-graph) puts that knowledge where readers can question it.

# 6 Correcting for missing values

[Theorem 4.2](#thm-cc-mean-bias) says that the [complete cases](#def-complete-case) can give the wrong [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation). When the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is [missing at random](#def-mar) given [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) that are recorded for everyone, those predictors can correct it. In this section, $Y$ is again the variable with missing values, $R$ is its [observation indicator](#def-observation-indicator), and $X$ stands for the predictors that are recorded for everyone.

The examples in [Chapter 2](#sec-missing-data-mechanisms) treat the HERS women as a whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population). In this section, we treat them as a [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) from a larger population, so even the mean of all their values has a [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error).

To compare a correction with the truth, the examples hide some year 1 LDL values on purpose. Each woman’s value stays recorded with the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) in [Example 2.3](#exm-mar). `LDL1_full` keeps the hidden values, only to check the corrections:

Show R code

``` downlit
set.seed(1291)
hers_sim <- hers_ldl |>
  dplyr::mutate(
    observed = rbinom(dplyr::n(), size = 1, prob = pr_mar) == 1,
    LDL1_full = LDL1,
    LDL1 = ifelse(observed, LDL1_full, NA)
  )
dplyr::count(hers_sim, observed)
```

## 6.1 Averaging over the predictors

> **NOTE:**
>
> **Exercise 6.1 (A mean from two groups)** A study [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) has 60% women and 40% men, and everyone’s sex is recorded. Height is recorded for only some of the people, and is [missing at random](#def-mar) given sex. Among people with a recorded height, the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is 162 cm in women and 176 cm in men.
>
> Find the mean height in the whole population.

> **NOTE:**
>
> *Solution 6.1* (A mean from two groups). By [Theorem 4.1](#thm-cc-conditional), the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) recorded height in each group is also the mean height of everyone in that group. Multiply each mean by its group’s share of the [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population), and add:
>
> $$\begin{aligned}
> 0.6 \cdot 162 + 0.4 \cdot 176
> &= 97.2 + 70.4
> \\ &\quad \text{(multiply)}
> \\ &= 167.6 \text{ cm}
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{6.1}$$

> **NOTE:**
>
> **Theorem 6.1 (Averaging the recorded means over everyone’s predictors gives the population mean)** Suppose $Y$ is [missing at random](#def-mar) given $X$, and every value $x$ of $X$ has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${{\Pr\mathopen{}\left(R = 1 \mid X= x\right)\mathclose{}}}$ of a recorded [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Let $m(x) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid X= x, R = 1\right]\mathclose{}}}$ be the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) among the recorded values at $x$. Then the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}$ is the average of $m(X)$ over the whole [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population):
>
> $${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[m(X)\right]\mathclose{}}
> \tag{6.2}$$

> **NOTE:**
>
> *Proof*. [Definition 2.3](#def-mar) says that $R$ and $Y$ are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) $X$. [Theorem 4.1](#thm-cc-conditional) with $C = R$ therefore gives $m(x) = {{\mathbb{E}\mathopen{}\left[Y \mid X= x\right]\mathclose{}}}$ for every $x$. Then
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \\ &= {\mathbb{E}\mathopen{}\left[m(X)\right]\mathclose{}}
> \\ &\quad \text{(the two conditional means are equal)}
> \end{aligned}
> \tag{6.3}$$

> **NOTE:**
>
> **Example 6.1 (Year 1 LDL from the recorded values)**
>
> Show R code
>
> ``` downlit
> group_size <- table(hers_sim$high_ldl)
> group_share <- prop.table(group_size)
> group_mean <- tapply(hers_sim$LDL1, hers_sim$high_ldl, mean, na.rm = TRUE)
> mean_recorded <- mean(hers_sim$LDL1, na.rm = TRUE)
> mean_standardized <- sum(group_share * group_mean)
> c(recorded = mean_recorded, standardized = mean_standardized)
> #>     recorded standardized 
> #>      126.514      132.013
> ```
>
> The [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the recorded year 1 values is 126.5 mg/dL, and the mean of all the values is 132.3 mg/dL. Averaging the two group [means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) over everyone’s baseline group gives 132.0 mg/dL, as [Theorem 6.1](#thm-standardize-missing) suggests.

## 6.2 Weighting the recorded values

Each recorded person can also stand for the people like them whose values are missing. The same idea adjusts for [confounders](../chapters/causal-inference.llms.md#def-confounder) in [inverse probability weighting](../chapters/causal-inference.llms.md#def-ipw) [\[1, Sec. 11.9.3\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Exercise 6.2 (The people that a recorded person stands for)** A group has 100 people. Each person’s [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is recorded with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.25, whatever the outcome is.
>
> On average, how many people in the group does each recorded person stand for?

> **NOTE:**
>
> *Solution 6.2* (The people that a recorded person stands for). We [expect](https://morrison-lab.github.io/pds/expectation.html#def-expectation) to record $100 \cdot 0.25 = 25$ [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome). The 25 recorded people stand for 100 people, so each one stands for $100 / 25 = 4$ people. That number is $1 / 0.25$, one divided by the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being recorded.

> **NOTE:**
>
> **Theorem 6.2 (Weighting each recorded value by one over its probability of being recorded gives the population mean)** Suppose $Y$ is [missing at random](#def-mar) given $X$, and every value $x$ of $X$ has a positive [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi(x) \stackrel{\text{def}}{=}{{\Pr\mathopen{}\left(R = 1 \mid X= x\right)\mathclose{}}}$ of a recorded [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). Then the [population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}$ is the mean of $Y/ \pi(X)$, with missing values counted as zero:
>
> $${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[\frac{R Y}{\pi(X)}\right]\mathclose{}}
> \tag{6.4}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\frac{R Y}{\pi(X)}\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[\frac{R Y}{\pi(X)} \mid X\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \\ &= {\mathbb{E}\mathopen{}\left[\frac{{{\mathbb{E}\mathopen{}\left[R Y \mid X\right]\mathclose{}}}}{\pi(X)}\right]\mathclose{}}
> \\ &\quad \text{(} \pi(X) \text{ is fixed given } X\text{)}
> \\ &= {\mathbb{E}\mathopen{}\left[\frac{{{\mathbb{E}\mathopen{}\left[R \mid X\right]\mathclose{}}} \, {{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}}{\pi(X)}\right]\mathclose{}}
> \\ &\quad \text{(missing at random)}
> \\ &= {\mathbb{E}\mathopen{}\left[\frac{\pi(X) \, {{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}}{\pi(X)}\right]\mathclose{}}
> \\ &\quad \text{(mean of an indicator)}
> \\ &= {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(} \pi(X)/\pi(X) = 1 \text{)}
> \\ &= {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \end{aligned}
> \tag{6.5}$$

> **NOTE:**
>
> **Example 6.2 (Weighting the recorded LDL values)** We [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of a recorded value by the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) recorded in each baseline group, and give each recorded woman an [inverse probability weight](../chapters/causal-inference.llms.md#def-ipw), one divided by that proportion.
>
> Show R code
>
> ``` downlit
> recorded <- as.numeric(hers_sim$observed)
> pr_recorded <- ave(recorded, hers_sim$high_ldl)
> ipw <- hers_sim$observed / pr_recorded
> mean_ipw <- weighted.mean(hers_sim$LDL1_full, w = ipw)
> mean_ipw
> #> [1] 132.013
> ```
>
> The code multiplies each hidden value by 0, so none of them enters the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). The result is 132.0 mg/dL, the same as in [Example 6.1](#exm-standardize-missing). [Figure 6.1](#fig-ipw-missing) shows that these [weights](../chapters/causal-inference.llms.md#def-ipw) also bring the whole curve close to the curve of all the values.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ipw_groups <- c("all women", "recorded", "recorded, weighted")
> > ipw_colours <- c("#1F82C0", "#D55E00", "#009E73")
> > n_sim <- nrow(hers_sim)
> > weight_all <- rep(1 / n_sim, n_sim)
> > weight_recorded <- hers_sim$observed / sum(hers_sim$observed)
> > weight_ipw <- ipw / sum(ipw)
> > ldl_repeated <- rep(hers_sim$LDL1_full, times = 3)
> > group_repeated <- rep(ipw_groups, each = n_sim)
> > weight_stacked <- c(weight_all, weight_recorded, weight_ipw)
> > data.frame(
> >   ldl = ldl_repeated,
> >   values = group_repeated,
> >   weight = weight_stacked
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = ldl, weight = weight, colour = values, linetype = values) +
> >   ggplot2::geom_density(linewidth = 0.8) +
> >   ggplot2::scale_colour_manual(values = ipw_colours) +
> >   ggplot2::labs(
> >     x = "LDL cholesterol at year 1 (mg/dL)",
> >     y = "Density",
> >     colour = NULL,
> >     linetype = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Three density curves of year 1 LDL cholesterol. The curve for recorded women is shifted to the left of the curve for all women. The curve for recorded women with weights nearly covers the curve for all women.](incomplete-data_files/figure-revealjs/ipw-plot-1.png)](incomplete-data_files/figure-revealjs/ipw-plot-1.png "Figure 6.1: Year 1 LDL cholesterol of all women, of the recorded women, and of the recorded women weighted by one over their probability of being recorded.")
> >
> > Figure 6.1: Year 1 LDL cholesterol of all women, of the recorded women, and of the recorded women weighted by one over their [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of being recorded.

## 6.3 Single imputation

Another approach fills in the missing values and then analyzes everyone.

> **NOTE:**
>
> **Definition 6.1 (Imputation)** An **imputation** replaces a missing value of $Y$ with a substitute value $Z$, worked out from the recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) [\[1, Sec. 11.3.2\]](#ref-vittinghoff2e), [\[8\]](#ref-wiktionary_imputation), [\[9\]](#ref-wikipedia_imputation). The completed variable is
>
> $$\tilde{Y} \stackrel{\text{def}}{=}
> \begin{cases}
> Y& \text{if } R = 1 \\
> Z & \text{if } R = 0
> \end{cases}
> \tag{6.6}$$

> **NOTE:**
>
> **Example 6.3 (Carrying the baseline value forward)**
>
> One woman in [Table 1.1](#tbl-proxy-variable) has a baseline LDL of 229 mg/dL and no year 1 value. We could [impute](#def-imputation) her baseline value, so $Z = 229$. That choice assumes that LDL doesn’t change in a year. In HERS, the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) fell by 12.4 mg/dL among women with both values, so her imputed value is probably too high.

> **NOTE:**
>
> **Definition 6.2 (Single imputation)**
>
> A **single imputation** [imputes](#def-imputation) each missing value once, and then analyzes the completed [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) as if every value had been recorded [\[1, Sec. 11.3.2.1\]](#ref-vittinghoff2e).

> **NOTE:**
>
> **Example 6.4 (Imputing the predicted LDL value)** We fit a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of year 1 LDL on baseline LDL to the recorded values, and [impute](#def-single-imputation) each missing value by its [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value).
>
> Show R code
>
> ``` downlit
> impute_fit <- lm(LDL1 ~ LDL, data = hers_sim)
> ldl_predicted <- predict(impute_fit, newdata = hers_sim)
> ldl_single <- ifelse(hers_sim$observed, hers_sim$LDL1, ldl_predicted)
> mean_and_sd <- function(y) {
>   y_mean <- mean(y)
>   y_sd <- sd(y)
>   c(mean = y_mean, sd = y_sd)
> }
> mean_and_sd(ldl_single)
> #>    mean      sd 
> #> 131.989  31.613
> mean_and_sd(hers_sim$LDL1_full)
> #>     mean       sd 
> #> 132.3248  39.0456
> ```
>
> The [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) is close to the mean of all the values. The [standard deviation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) is too small, because [Figure 6.2](#fig-single-imputation) shows every imputed value on the line, and the recorded values scatter around it. A [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) computed from the completed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) is then too small as well [\[1, Sec. 11.3.2.1\]](#ref-vittinghoff2e).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > value_colours <- c("#D55E00", "#1F82C0")
> > hers_sim |>
> >   dplyr::mutate(
> >     value = ifelse(observed, "recorded", "imputed"),
> >     ldl_single = ldl_single
> >   ) |>
> >   dplyr::arrange(dplyr::desc(value)) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = LDL, y = ldl_single, colour = value) +
> >   ggplot2::geom_point(size = 0.8, alpha = 0.6) +
> >   ggplot2::scale_colour_manual(values = value_colours) +
> >   ggplot2::labs(
> >     x = "Baseline LDL cholesterol (mg/dL)",
> >     y = "Year 1 LDL cholesterol (mg/dL)",
> >     colour = NULL
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Scatter plot of year 1 LDL against baseline LDL. Recorded values form a wide cloud that rises from left to right. Imputed values all lie on a straight line through the middle of the cloud.](incomplete-data_files/figure-revealjs/single-imputation-plot-1.png)](incomplete-data_files/figure-revealjs/single-imputation-plot-1.png "Figure 6.2: Year 1 LDL against baseline LDL,  with each missing value imputed by its predicted value from a linear regression.")
> >
> > Figure 6.2: Year 1 LDL against baseline LDL, with each missing value [imputed](#def-imputation) by its [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) from a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression).

> **NOTE:**
>
> **Theorem 6.3 (Imputing the conditional mean lowers the variance)** Suppose that the values of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ are [missing at random](#def-mar) given the [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$. Let $R$ be the [observation indicator](#def-observation-indicator) of $Y$, and suppose that a value can be missing: ${\Pr\mathopen{}\left(R = 0\right)\mathclose{}} > 0$. Suppose that the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) ${{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}$ is positive for every value of $X$. Each missing value is [imputed](#def-imputation) by its [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}$.
>
> Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the completed outcome $\tilde{Y}$ is smaller than the variance of $Y$. The [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) them is the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(R = 0\right)\mathclose{}}$ of a missing value times the mean conditional variance among the missing values:
>
> $${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} - {\operatorname{Var}\mathopen{}\left(\tilde{Y}\right)\mathclose{}} = {\Pr\mathopen{}\left(R = 0\right)\mathclose{}} {{\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} \mid R = 0\right]\mathclose{}}} \tag{6.7}$$

> **NOTE:**
>
> *Proof*. [Definition 2.3](#def-mar) says that $R$ and $Y$ are [conditionally independent given](https://morrison-lab.github.io/pds/independence.html#def-cind) $X$. Therefore, $R$ changes neither the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) nor the [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) of $Y$ given $X$. Compare the recorded values with the [imputed](#def-imputation) ones:
>
> - **If** $R = 1$: the completed value $\tilde{Y}$ is $Y$. Given $X$, its mean is ${{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}$ and its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is ${{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}$.
> - **If** $R = 0$: the completed value $\tilde{Y}$ is ${{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}$. Given $X$, it is a constant, so its mean is ${{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}$ and its variance is 0.
>
> For both values of $R$:
>
> $${{\mathbb{E}\mathopen{}\left[\tilde{Y} \mid X, R\right]\mathclose{}}} = {{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}} \tag{6.8}$$
>
> $${{\operatorname{Var}\mathopen{}\left(\tilde{Y} \mid X, R\right)\mathclose{}}} = R {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} \tag{6.9}$$
>
> The [law of total variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-total-variance), given $X$ and $R$, gives the variance of the completed [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\tilde{Y}\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(\tilde{Y} \mid X, R\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\tilde{Y} \mid X, R\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(law of total variance)}
> \\ &= {\mathbb{E}\mathopen{}\left[R {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(substitute both conditional moments)}
> \end{aligned}
> \tag{6.10}$$
>
> The same law, given $X$ alone, gives the variance of the outcome:
>
> $${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} = {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}} \tag{6.11}$$
>
> Subtract [Equation 6.10](#eq-prf-single-completed) from [Equation 6.11](#eq-prf-single-outcome):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} - {\operatorname{Var}\mathopen{}\left(\tilde{Y}\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad - \mathopen{}\left({\mathbb{E}\mathopen{}\left[R {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(substitute both variances)}
> \\ &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad - {\mathbb{E}\mathopen{}\left[R {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} - {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(distribute the minus sign)}
> \\ &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} - {\mathbb{E}\mathopen{}\left[R {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(subtract the equal terms)}
> \\ &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} - R {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(linearity of expectation)}
> \\ &= {\mathbb{E}\mathopen{}\left[\mathopen{}\left(1 - R\right)\mathclose{} {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} % <!-- check-macro-expansions: allow: one minus an indicator, not a deviation -->
> \\ &\quad \text{(factor out the conditional variance)}
> \end{aligned}
> \tag{6.12}$$
>
> The factor $1 - R$ is 1 for a missing value and 0 for a recorded one. The [law of iterated expectations](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie), given $R$, splits that mean into those two groups:
>
> $$\begin{aligned}
> &{\mathbb{E}\mathopen{}\left[\mathopen{}\left(1 - R\right)\mathclose{} {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} % <!-- check-macro-expansions: allow: one minus an indicator, not a deviation -->
> \\ &\quad = {\Pr\mathopen{}\left(R = 0\right)\mathclose{}} {{\mathbb{E}\mathopen{}\left[1 \cdot {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} \mid R = 0\right]\mathclose{}}}
> \\ &\qquad + {\Pr\mathopen{}\left(R = 1\right)\mathclose{}} {{\mathbb{E}\mathopen{}\left[0 \cdot {{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} \mid R = 1\right]\mathclose{}}}
> \\ &\qquad \text{(law of iterated expectations)}
> \\ &\quad = {\Pr\mathopen{}\left(R = 0\right)\mathclose{}} {{\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} \mid R = 0\right]\mathclose{}}} + {\Pr\mathopen{}\left(R = 1\right)\mathclose{}} \cdot 0
> \\ &\qquad \text{(multiply by 1 and by 0)}
> \\ &\quad = {\Pr\mathopen{}\left(R = 0\right)\mathclose{}} {{\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}} \mid R = 0\right]\mathclose{}}}
> \\ &\qquad \text{(adding 0)}
> \end{aligned}
> \tag{6.13}$$
>
> The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(R = 0\right)\mathclose{}}$ is positive. The other factor is the mean of a positive quantity, so it is positive too. The completed outcome therefore has the smaller variance.

> **NOTE:**
>
> **Example 6.5 (The spread that single imputation loses in the HERS data)**
>
> [Example 6.4](#exm-single-imputation) [imputes](#def-imputation) the hidden year 1 LDL values by their [predicted values](../chapters/Linear-models-overview.llms.md#def-predicted-value). Those [predictions](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [conditional means](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) in [Theorem 6.3](#thm-single-imputation-variance).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > n_women_sim <- nrow(hers_sim)
> > is_hidden <- !hers_sim$observed
> > n_women_hidden <- sum(is_hidden)
> > share_hidden <- n_women_hidden / n_women_sim
> > squared_errors <- (hers_sim$LDL1_full - ldl_predicted)^2
> > hidden_variance <- mean(squared_errors[is_hidden])
> > recorded_variance <- mean(squared_errors[hers_sim$observed])
> > is_high <- hers_sim$high_ldl == 1
> > high_variance <- mean(squared_errors[is_high])
> > low_variance <- mean(squared_errors[!is_high])
> > variance_full <- var(hers_sim$LDL1_full)
> > variance_from_theorem <- variance_full - share_hidden * hidden_variance
> > sd_full <- sd(hers_sim$LDL1_full)
> > sd_completed <- sd(ldl_single)
> > sd_from_theorem <- sqrt(variance_from_theorem)
> > sd_gap <- abs(sd_completed - sd_from_theorem)
> > spread_headings <- c("Year 1 LDL values", "Standard deviation (mg/dL)")
> > tibble::tribble(
> >   ~values, ~spread,
> >   "All values", sd_full,
> >   "Recorded and imputed values", sd_completed,
> >   "Recorded and imputed values, from the theorem", sd_from_theorem
> > ) |>
> >   knitr::kable(digits = 1, col.names = spread_headings)
> > ```
> >
> > | Year 1 LDL values                             | Standard deviation (mg/dL) |
> > |:----------------------------------------------|---------------------------:|
> > | All values                                    |                       39.0 |
> > | Recorded and imputed values                   |                       31.6 |
> > | Recorded and imputed values, from the theorem |                       32.5 |
> >
> > Table 6.1: [Standard deviation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) of year 1 LDL among the HERS women, before some values are hidden and after each hidden value is [imputed](#def-imputation) by its [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value).
>
> We know the hidden values here, so the [average](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of their [squared prediction errors](https://morrison-lab.github.io/lds/chapters/first-regression-model.html#def-squared-prediction-error) estimates the mean [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) among them: 1181. Of the 2597 women, 1025 have a hidden value. [Equation 6.7](#eq-single-imputation-variance), with the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of all the values in place of ${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}$, gives the third [standard deviation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-sd) in [Table 6.1](#tbl-single-imputation-variance). That value is within 0.9 mg/dL of the second one, which comes from the completed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> In this example, the recorded values alone understate how much [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is lost. Their average squared prediction error is only 867. Women with a baseline LDL above the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) are hidden more often, and their year 1 values are more variable: their average squared prediction error is 1267, compared with 718 for the other women.

## 6.4 Multiple imputation

Repeating the [imputation](#def-imputation) shows how much the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) depend on the values that were filled in.

> **NOTE:**
>
> **Definition 6.3 (Multiple imputation)**
>
> A **multiple imputation** [imputes](#def-imputation) every missing value $M$ times, with new [random](https://morrison-lab.github.io/pds/notation.html#def-random) values each time, so it makes $M$ completed [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). It analyzes each completed data set in the usual way, and combines the $M$ [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [\[1, Sec. 11.5\]](#ref-vittinghoff2e), [\[9\]](#ref-wikipedia_imputation).

### 6.4.1 Combining the results

> **NOTE:**
>
> **Definition 6.4 (Pooled estimate)**
>
> Let $\hat{\Delta}_1, \ldots, \hat{\Delta}_M$ be the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of an [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) $\Delta$ from the $M$ completed [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) of a [multiple imputation](#def-multiple-imputation). The **pooled estimate** is their average [\[10, Sec. 3.8\]](#ref-rms2e):
>
> $$\bar{\Delta} \stackrel{\text{def}}{=}\frac{1}{M}\sum_{k=1}^{M} \hat{\Delta}_k
> \tag{6.14}$$

> **NOTE:**
>
> **Example 6.6 (Body mass index and blood pressure in HERS)**
>
> Vittinghoff et al. [\[1, Sec. 11.5\]](#ref-vittinghoff2e) model blood pressure in HERS. They use $M = 5$ [imputations](#def-multiple-imputation) of missing glucose values, and report five [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for body mass index with their [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error):
>
> Show R code
>
> ``` downlit
> bmi_coef <- c(0.145, 0.149, 0.138, 0.150, 0.152)
> bmi_se <- c(0.083, 0.083, 0.084, 0.083, 0.084)
> bmi_pooled <- mean(bmi_coef)
> bmi_pooled
> #> [1] 0.1468
> ```
>
> The [pooled estimate](#def-pooled-estimate) is $\bar{\Delta} = 0.147$ mmHg per kg/m².

> **NOTE:**
>
> **Definition 6.5 (Within-imputation variance)**
>
> Let ${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\Delta}_k\right)\mathclose{}}$ be the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) from completed [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) $k$ of a [multiple imputation](#def-multiple-imputation). The **within-imputation variance** is the average of the [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [\[10, Sec. 3.8\]](#ref-rms2e):
>
> $$W \stackrel{\text{def}}{=}\frac{1}{M}\sum_{k=1}^{M} {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\Delta}_k\right)\mathclose{}}^2
> \tag{6.15}$$

> **NOTE:**
>
> **Example 6.7 (Within-imputation variance for body mass index)**
>
> For the five analyses in [Example 6.6](#exm-pooled-estimate),
>
> Show R code
>
> ``` downlit
> bmi_within <- mean(bmi_se^2)
> bmi_within
> #> [1] 0.0069558
> ```
>
> so the [within-imputation variance](#def-within-variance) is $W = 0.006956$. Its [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) is 0.0834, a typical [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) from one completed [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

> **NOTE:**
>
> **Definition 6.6 (Between-imputation variance)**
>
> The **between-imputation variance** is the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the $M$ [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) around the [pooled estimate](#def-pooled-estimate) $\bar{\Delta}$ [\[10, Sec. 3.8\]](#ref-rms2e):
>
> $$B \stackrel{\text{def}}{=}\frac{1}{M - 1} {\sum_{k=1}^{M} \mathopen{}\left(\hat{\Delta}_k - \bar{\Delta}\right)\mathclose{}}^2
> \tag{6.16}$$

> **NOTE:**
>
> **Example 6.8 (Between-imputation variance for body mass index)**
>
> For the five [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) in [Example 6.6](#exm-pooled-estimate),
>
> Show R code
>
> ``` downlit
> bmi_between <- var(bmi_coef)
> bmi_between
> #> [1] 3.07e-05
> ```
>
> so the [between-imputation variance](#def-between-variance) is $B = 0.000031$. It is much smaller than the [within-imputation variance](#def-within-variance) in [Example 6.7](#exm-within-variance), so not knowing the missing glucose values adds little uncertainty to this coefficient.

> **NOTE:**
>
> **Definition 6.7 (Total variance of a pooled estimate)**
>
> Let $\bar{\Delta}$ be the [pooled estimate](#def-pooled-estimate) from $M$ [imputations](#def-imputation). The **total variance of a pooled estimate** combines the [within-imputation variance](#def-within-variance) $W$ and the [between-imputation variance](#def-between-variance) $B$ [\[10, Sec. 3.8\]](#ref-rms2e):
>
> $$T \stackrel{\text{def}}{=}W + \frac{M + 1}{M} B
> \tag{6.17}$$
>
> The [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) $\sqrt{T}$ is the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of $\bar{\Delta}$.

> **NOTE:**
>
> **Example 6.9 (Standard error for body mass index)**
>
> From [Example 6.7](#exm-within-variance) and [Example 6.8](#exm-between-variance),
>
> Show R code
>
> ``` downlit
> bmi_total <- bmi_within + (5 + 1) / 5 * bmi_between
> bmi_total
> #> [1] 0.00699264
> ```
>
> so the [total variance](#def-pooled-total-variance) is $T = 0.006993$, and the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) is $\sqrt{T} = 0.084$. Vittinghoff et al. [\[1, Sec. 11.5\]](#ref-vittinghoff2e) report the same value.

### 6.4.2 Imputing in practice

> **NOTE:**
>
> **Example 6.10 (Multiple imputation of year 1 LDL)** We [impute](#def-multiple-imputation) the hidden year 1 values $M = 20$ times from the [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) in [Example 6.4](#exm-single-imputation). Each [imputation](#def-imputation) draws two kinds of [random values](https://morrison-lab.github.io/pds/notation.html#def-random):
>
> - new values of the [residual standard error](https://morrison-lab.github.io/lds/chapters/linear-regression-error.html#def-residual-standard-error) and the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), because we only have [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of them
> - a [residual](https://morrison-lab.github.io/lds/chapters/first-regression-model.html#def-residual) for each woman, because her value wouldn’t fall exactly on the line
>
> Show R code
>
> ``` downlit
> draw_imputation <- function(fit, data) {
>   df <- df.residual(fit)
>   chisq_draw <- rchisq(1, df)
>   sigma_draw <- sigma(fit) * sqrt(df / chisq_draw)
>   coef_estimates <- coef(fit)
>   fit_summary <- summary(fit)
>   coef_variance <- sigma_draw^2 * fit_summary$cov.unscaled
>   coef_draw <- MASS::mvrnorm(n = 1, mu = coef_estimates, Sigma = coef_variance)
>   x <- terms(fit) |>
>     delete.response() |>
>     model.matrix(data = data)
>   fitted_draw <- drop(x %*% coef_draw)
>   n_rows <- nrow(x)
>   fitted_draw + rnorm(n_rows, sd = sigma_draw)
> }
>
> pool_estimates <- function(estimates, std_errors) {
>   within <- mean(std_errors^2)
>   between <- var(estimates)
>   total <- within + (1 + 1 / length(estimates)) * between
>   pooled <- mean(estimates)
>   pooled_se <- sqrt(total)
>   c(estimate = pooled, se = pooled_se)
> }
>
> n_imputations <- 20
> completed <- replicate(n_imputations, {
>   ldl_draw <- draw_imputation(impute_fit, hers_sim)
>   ifelse(hers_sim$observed, hers_sim$LDL1, ldl_draw)
> })
> std_error <- function(y) {
>   n <- length(y)
>   sd(y) / sqrt(n)
> }
> completed_means <- colMeans(completed)
> completed_ses <- apply(completed, 2, std_error)
> ldl_pooled <- pool_estimates(completed_means, completed_ses)
> ldl_pooled
> #>   estimate         se 
> #> 131.917211   0.874394
> ```
>
> [Figure 6.3](#fig-multiple-imputation) compares four analyses of [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) year 1 LDL. The [single imputation](#def-single-imputation) has a shorter [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) than the analysis of all the values, as if we knew more after losing [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [multiple imputation](#def-multiple-imputation) has a longer confidence interval, because it includes the uncertainty from the missing values.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ldl_recorded <- hers_sim$LDL1[hers_sim$observed]
> > analyses <- c(
> >   "all values", "complete cases", "single imputation", "multiple imputation"
> > )
> > plot_order <- rev(analyses)
> > ldl_versions <- list(hers_sim$LDL1_full, ldl_recorded, ldl_single)
> > version_means <- purrr::map_dbl(ldl_versions, mean)
> > version_ses <- purrr::map_dbl(ldl_versions, std_error)
> > analysis_factor <- factor(analyses, levels = plot_order)
> > analysis_means <- c(version_means, ldl_pooled[["estimate"]])
> > analysis_ses <- c(version_ses, ldl_pooled[["se"]])
> > data.frame(
> >   analysis = analysis_factor,
> >   mean = analysis_means,
> >   se = analysis_ses
> > ) |>
> >   ggplot2::ggplot() +
> >   ggplot2::aes(x = mean, y = analysis) +
> >   ggplot2::geom_vline(xintercept = version_means[1], colour = "grey60") +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(x = mean - 1.96 * se, xend = mean + 1.96 * se)
> >   ) +
> >   ggplot2::geom_point(size = 2.5, colour = "#1F82C0") +
> >   ggplot2::labs(x = "Mean LDL at year 1 (mg/dL)", y = NULL)
> > ```
> >
> > [![Four estimates of mean year 1 LDL with intervals. All values, single imputation and multiple imputation are near 132, with the longest interval of the three for multiple imputation and the shortest for single imputation. Complete cases are lower, near 126.5.](incomplete-data_files/figure-revealjs/multiple-imputation-plot-1.png)](incomplete-data_files/figure-revealjs/multiple-imputation-plot-1.png "Figure 6.3: Estimates of mean year 1 LDL with 95% confidence intervals. The vertical line marks the mean of all the values.")
> >
> > Figure 6.3: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of mean year 1 LDL with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The vertical line marks the mean of all the values.

> **NOTE:**
>
> **Theorem 6.4 (Stopping at** $M$ imputations adds the between-imputation variance divided by $M$) Let $\mathbf{D}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Suppose that the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\Delta}_1, \ldots, \hat{\Delta}_M$ from $M \ge 2$ completed [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) are [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) given $\mathbf{D}$, with a finite [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). Let $B$ be the [between-imputation variance](#def-between-variance), with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[B\right]\mathclose{}}$. Then the variance of the [pooled estimate](#def-pooled-estimate) $\bar{\Delta}$ is the variance of the [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) ${{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}$ of one estimate, plus ${\mathbb{E}\mathopen{}\left[B\right]\mathclose{}}$ divided by $M$:
>
> $${\operatorname{Var}\mathopen{}\left(\bar{\Delta}\right)\mathclose{}} = {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + \frac{{\mathbb{E}\mathopen{}\left[B\right]\mathclose{}}}{M}
> \tag{6.18}$$

> **NOTE:**
>
> *Proof*. Given $\mathbf{D}$, the [pooled estimate](#def-pooled-estimate) is the [average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of $M$ [independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) values. [Corollary 2 in Limit theorems (Probability for Data Science)](https://morrison-lab.github.io/pds/limit-theorems.html#cor-mean-iid-moments) gives its [conditional mean](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) and its [conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance):
>
> $${{\mathbb{E}\mathopen{}\left[\bar{\Delta} \mid\mathbf{D}\right]\mathclose{}}} = {{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}
> \tag{6.19}$$
>
> $${{\operatorname{Var}\mathopen{}\left(\bar{\Delta} \mid\mathbf{D}\right)\mathclose{}}} = \frac{1}{M} {{\operatorname{Var}\mathopen{}\left(\hat{\Delta}_1 \mid\mathbf{D}\right)\mathclose{}}}
> \tag{6.20}$$
>
> [Definition 6.6](#def-between-variance) makes $B$ the [sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) of the same $M$ values. A sample variance is an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased), as [Example 12 in Estimation (Statistics for Data Science)](https://morrison-lab.github.io/sds/estimation.html#exm-biased-variance-mle) shows:
>
> $${{\mathbb{E}\mathopen{}\left[B \mid\mathbf{D}\right]\mathclose{}}} = {{\operatorname{Var}\mathopen{}\left(\hat{\Delta}_1 \mid\mathbf{D}\right)\mathclose{}}}
> \tag{6.21}$$
>
> The [law of total variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-total-variance) combines these pieces:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\bar{\Delta}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\bar{\Delta} \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(\bar{\Delta} \mid\mathbf{D}\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(law of total variance)}
> \\ &= {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(\bar{\Delta} \mid\mathbf{D}\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(substitute the conditional mean)}
> \\ &= {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + {\mathbb{E}\mathopen{}\left[\frac{1}{M} {{\operatorname{Var}\mathopen{}\left(\hat{\Delta}_1 \mid\mathbf{D}\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(substitute the conditional variance)}
> \\ &= {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + \frac{1}{M} {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(\hat{\Delta}_1 \mid\mathbf{D}\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(} 1 / M \text{ is constant)}
> \\ &= {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + \frac{1}{M} {\mathbb{E}\mathopen{}\left[{{\mathbb{E}\mathopen{}\left[B \mid\mathbf{D}\right]\mathclose{}}}\right]\mathclose{}}
> \\ &\quad \text{(} B \text{ is unbiased given } \mathbf{D} \text{)}
> \\ &= {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\hat{\Delta}_1 \mid\mathbf{D}\right]\mathclose{}}}\right)\mathclose{}} + \frac{1}{M} {\mathbb{E}\mathopen{}\left[B\right]\mathclose{}}
> \\ &\quad \text{(law of iterated expectations)}
> \end{aligned}
> \tag{6.22}$$

> **NOTE:**
>
> **Example 6.11 (Changing the number of imputations of year 1 LDL)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ldl_within <- mean(completed_ses^2)
> > ldl_between <- var(completed_means)
> > ldl_limit_se <- sqrt(ldl_within + ldl_between)
> > finite_imputations <- tibble::tribble(
> >   ~shown, ~imputations,
> >   "2", 2,
> >   "5", 5,
> >   "20", 20,
> >   "100", 100,
> >   "infinitely many", Inf
> > ) |>
> >   dplyr::mutate(
> >     added = ldl_between / imputations,
> >     se = sqrt(ldl_within + ldl_between + added),
> >     excess = se / ldl_limit_se - 1
> >   )
> > twenty_se <- finite_imputations$se[finite_imputations$imputations == 20]
> > stopifnot(abs(twenty_se - ldl_pooled[["se"]]) < 1e-8)
> > extra_two <- finite_imputations$excess[finite_imputations$imputations == 2]
> > extra_twenty <- finite_imputations$excess[finite_imputations$imputations == 20]
> > finite_columns <- c("Imputations", "$B / M$", "Standard error")
> > finite_imputations |>
> >   dplyr::select(shown, added, se) |>
> >   knitr::kable(digits = 3, col.names = finite_columns, align = "lrr")
> > ```
> >
> > | Imputations     | $B / M$ | Standard error |
> > |:----------------|--------:|---------------:|
> > | 2               |   0.116 |          0.932 |
> > | 5               |   0.046 |          0.894 |
> > | 20              |   0.012 |          0.874 |
> > | 100             |   0.002 |          0.869 |
> > | infinitely many |   0.000 |          0.868 |
> >
> > Table 6.2: Part of the [total variance](#def-pooled-total-variance) that comes from the number of [imputations](#def-imputation), and the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) of mean year 1 LDL (mg/dL).
>
> The [total variance](#def-pooled-total-variance) has the same two parts as the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Theorem 6.4](#thm-finite-imputations):
>
> $$T = \mathopen{}\left(W + B\right)\mathclose{} + \frac{B}{M}
> \tag{6.23}$$
>
> - The part $W + B$ would remain with infinitely many [imputations](#def-imputation).
> - The part $B / M$ is the variance that stopping at $M$ imputations adds.
>
> [Table 6.2](#tbl-finite-imputations) keeps the values of $W$ and $B$ from the 20 imputations in [Example 6.10](#exm-multiple-imputation), and changes only $M$. Two imputations would give a [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) 7.4% larger than infinitely many. Twenty give one that is 0.8% larger, so more imputations would hardly shorten the [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> **Theorem 6.5 (Imputing a predictor without the outcome shrinks its slope)**
>
> Suppose that a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ has values [missing completely at random](#def-mcar), and that its [observation indicator](#def-observation-indicator) is $R$. Suppose that each missing value is [imputed](#def-imputation) by a [random](https://morrison-lab.github.io/pds/notation.html#def-random) draw $Z$ with these properties:
>
> - $Z$ has the same [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) ${\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}$ and the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}$ as $X$.
> - $Z$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [pair](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $R$ and $Y$, where $Y$ is the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome).
>
> Then the [population least squares slope](../chapters/causal-inference.llms.md#def-population-slope) of $Y$ on the completed predictor $\tilde{X}$ is the [slope of](../chapters/causal-inference.llms.md#def-population-slope) $Y$ on $X$ times the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(R = 1\right)\mathclose{}}$ that $X$ is recorded:
>
> $$\beta_{\tilde{X}} = {\Pr\mathopen{}\left(R = 1\right)\mathclose{}} \beta_X \tag{6.24}$$

> **NOTE:**
>
> *Proof*. Because values are [missing completely at random](#def-mcar), $R$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [pair](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $X$ and $Y$. Compare the recorded values with the [imputed](#def-imputation) ones:
>
> - **If** $R = 1$: the completed value $\tilde{X}$ is $X$, which is independent of $R$.
> - **If** $R = 0$: the completed value $\tilde{X}$ is $Z$, which is independent of $R$ and has the same [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) as $X$.
>
> For both values of $R$:
>
> $${{\mathbb{E}\mathopen{}\left[\tilde{X} \mid R\right]\mathclose{}}} = {\mathbb{E}\mathopen{}\left[X\right]\mathclose{}} \tag{6.25}$$
>
> $${{\operatorname{Var}\mathopen{}\left(\tilde{X} \mid R\right)\mathclose{}}} = {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} \tag{6.26}$$
>
> The [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) with the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) depends on $R$:
>
> - **If** $R = 1$: the covariance is ${\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}$.
> - **If** $R = 0$: the covariance is 0, because $Z$ is independent of the pair $R$ and $Y$.
>
> The product of $R$ and ${\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}$ is right for both values:
>
> $${{\operatorname{Cov}\mathopen{}\left(\tilde{X}, Y \mid R\right)\mathclose{}}} = R {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}} \tag{6.27}$$
>
> The completed [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) has the same variance as $X$:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\tilde{X}\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(\tilde{X} \mid R\right)\mathclose{}}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\tilde{X} \mid R\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(law of total variance)}
> \\ &= {\mathbb{E}\mathopen{}\left[{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}\right]\mathclose{}} + {\operatorname{Var}\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(substitute both conditional moments)}
> \\ &= {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(expectation of a constant)}
> \\ &= {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}} + 0
> \\ &\quad \text{(a constant has variance 0)}
> \\ &= {\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}
> \\ &\quad \text{(adding 0)}
> \end{aligned}
> \tag{6.28}$$
>
> [Equation 6.28](#eq-prf-impute-total-var) uses the [law of total variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-total-variance), [Equation 6.25](#eq-prf-impute-mean), and [Equation 6.26](#eq-prf-impute-var). The [law of total covariance](https://morrison-lab.github.io/pds/covariance.html#thm-total-cov), [Equation 6.25](#eq-prf-impute-mean), and [Equation 6.27](#eq-prf-impute-cov) give the covariance:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(\tilde{X}, Y\right)\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Cov}\mathopen{}\left(\tilde{X}, Y \mid R\right)\mathclose{}}}\right]\mathclose{}}
> \\ &\quad + {\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[\tilde{X} \mid R\right]\mathclose{}}}, {{\mathbb{E}\mathopen{}\left[Y \mid R\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(law of total covariance)}
> \\ &= {\mathbb{E}\mathopen{}\left[R {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}\right]\mathclose{}} + {\operatorname{Cov}\mathopen{}\left({\mathbb{E}\mathopen{}\left[X\right]\mathclose{}}, {{\mathbb{E}\mathopen{}\left[Y \mid R\right]\mathclose{}}}\right)\mathclose{}}
> \\ &\quad \text{(substitute both conditional moments)}
> \\ &= {\mathbb{E}\mathopen{}\left[R {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}\right]\mathclose{}} + 0
> \\ &\quad \text{(a constant has covariance 0)}
> \\ &= {\mathbb{E}\mathopen{}\left[R {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}\right]\mathclose{}}
> \\ &\quad \text{(adding 0)}
> \\ &= {\mathbb{E}\mathopen{}\left[R\right]\mathclose{}} {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}
> \\ &\quad \text{(factor out a constant)}
> \\ &= {\Pr\mathopen{}\left(R = 1\right)\mathclose{}} {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}
> \\ &\quad \text{(expectation of an indicator)}
> \end{aligned}
> \tag{6.29}$$
>
> Divide the covariance by the variance:
>
> $$\begin{aligned}
> \beta_{\tilde{X}}
> &= \frac{{\operatorname{Cov}\mathopen{}\left(\tilde{X}, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(\tilde{X}\right)\mathclose{}}}
> \\ &\quad \text{(definition of the slope)}
> \\ &= \frac{{\Pr\mathopen{}\left(R = 1\right)\mathclose{}} {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(\tilde{X}\right)\mathclose{}}}
> \\ &\quad \text{(substitute the covariance)}
> \\ &= \frac{{\Pr\mathopen{}\left(R = 1\right)\mathclose{}} {\operatorname{Cov}\mathopen{}\left(X, Y\right)\mathclose{}}}{{\operatorname{Var}\mathopen{}\left(X\right)\mathclose{}}}
> \\ &\quad \text{(substitute the variance)}
> \\ &= {\Pr\mathopen{}\left(R = 1\right)\mathclose{}} \beta_X
> \\ &\quad \text{(definition of the slope)}
> \end{aligned}
> \tag{6.30}$$

> **NOTE:**
>
> **Theorem 6.6 (Imputing a predictor from its distribution given the outcome keeps its slope)** Suppose that a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $X$ has values [missing completely at random](#def-mcar), and that its [observation indicator](#def-observation-indicator) is $R$. Suppose that each missing value is [imputed](#def-imputation) by a [random](https://morrison-lab.github.io/pds/notation.html#def-random) draw $Z$ from the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) of $X$ given that person’s [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$:
>
> $${{\mathbb{p}\mathopen{}\left(Z = x \mid Y= y, R = 0\right)\mathclose{}}} = {{\mathbb{p}\mathopen{}\left(X= x \mid Y= y\right)\mathclose{}}} \tag{6.31}$$
>
> Then the [population least squares slope](../chapters/causal-inference.llms.md#def-population-slope) of $Y$ on the completed predictor $\tilde{X}$ is the [slope of](../chapters/causal-inference.llms.md#def-population-slope) $Y$ on $X$:
>
> $$\beta_{\tilde{X}} = \beta_X \tag{6.32}$$

> **NOTE:**
>
> *Proof*. Because values are [missing completely at random](#def-mcar), $R$ is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) of the [pair](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $X$ and $Y$. Find the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) of the completed [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) given the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), in the recorded and the [imputed](#def-imputation) values:
>
> - **If** $R = 1$: the completed value $\tilde{X}$ is $X$, and $R$ is independent of $X$ and $Y$, so the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) is ${{\mathbb{p}\mathopen{}\left(X= x \mid Y= y\right)\mathclose{}}}$.
> - **If** $R = 0$: the completed value $\tilde{X}$ is $Z$, and [Equation 6.31](#eq-impute-draw-given-outcome) gives the same distribution.
>
> Both values of $R$ give the same distribution. The distribution given the outcome alone is a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of those two equal distributions, so it is the same as well:
>
> $${{\mathbb{p}\mathopen{}\left(\tilde{X} = x \mid Y= y\right)\mathclose{}}} = {{\mathbb{p}\mathopen{}\left(X= x \mid Y= y\right)\mathclose{}}} \tag{6.33}$$
>
> Multiply by the distribution of the outcome to get the [joint distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-distribution):
>
> $$\begin{aligned}
> {\mathbb{p}\mathopen{}\left(\tilde{X} = x, Y= y\right)\mathclose{}}
> &= {{\mathbb{p}\mathopen{}\left(\tilde{X} = x \mid Y= y\right)\mathclose{}}} {\mathbb{p}\mathopen{}\left(Y= y\right)\mathclose{}}
> \\ &\quad \text{(multiplication rule)}
> \\ &= {{\mathbb{p}\mathopen{}\left(X= x \mid Y= y\right)\mathclose{}}} {\mathbb{p}\mathopen{}\left(Y= y\right)\mathclose{}}
> \\ &\quad \text{(same conditional distribution)}
> \\ &= {\mathbb{p}\mathopen{}\left(X= x, Y= y\right)\mathclose{}}
> \\ &\quad \text{(multiplication rule)}
> \end{aligned}
> \tag{6.34}$$
>
> The pair $\tilde{X}$ and $Y$ has the same joint distribution as the pair $X$ and $Y$. The two pairs therefore have the same [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov), and the two predictors have the same [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). The [slope](../chapters/causal-inference.llms.md#def-population-slope) divides the covariance by the variance, so the two slopes are equal.

> **NOTE:**
>
> **Example 6.12 (Imputing baseline LDL with and without year 1 LDL)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > slope_on <- function(x) {
> >   cov(x, hers_ldl$LDL1) / var(x)
> > }
> >
> > # hide some baseline values, impute them in two ways,
> > # and return the slope from each completed data set
> > slopes_after_imputing <- function() {
> >   n_women <- nrow(hers_ldl)
> >   recorded <- rbinom(n_women, size = 1, prob = pr_mcar) == 1
> >   recorded_ldl <- hers_ldl$LDL[recorded]
> >   without_outcome <- sample(recorded_ldl, n_women, replace = TRUE)
> >   recorded_women <- hers_ldl[recorded, ]
> >   ldl_fit <- lm(LDL ~ LDL1, data = recorded_women)
> >   ldl_fitted <- predict(ldl_fit, newdata = hers_ldl)
> >   ldl_sigma <- sigma(ldl_fit)
> >   with_outcome <- rnorm(n_women, mean = ldl_fitted, sd = ldl_sigma)
> >   without_outcome[recorded] <- recorded_ldl
> >   with_outcome[recorded] <- recorded_ldl
> >   slope_without <- slope_on(without_outcome)
> >   slope_with <- slope_on(with_outcome)
> >   c(slope_without, slope_with)
> > }
> >
> > set.seed(447)
> > n_hidings <- 500
> > slope_all <- slope_on(hers_ldl$LDL)
> > mean_slopes <- replicate(n_hidings, {
> >   slopes_after_imputing()
> > }) |>
> >   rowMeans()
> > slope_values <- c(slope_all, mean_slopes)
> > slope_factors <- c(pr_mcar, 1)
> > slope_gaps <- abs(mean_slopes - slope_factors * slope_all)
> > largest_gap <- max(slope_gaps)
> > slope_sources <- c(
> >   "All values", "Imputed without the outcome", "Imputed with the outcome"
> > )
> > slope_headings <- c("Baseline LDL values", "Slope")
> > tibble::tibble(source = slope_sources, slope = slope_values) |>
> >   knitr::kable(digits = 3, col.names = slope_headings)
> > ```
> >
> > | Baseline LDL values         | Slope |
> > |:----------------------------|------:|
> > | All values                  | 0.611 |
> > | Imputed without the outcome | 0.368 |
> > | Imputed with the outcome    | 0.612 |
> >
> > Table 6.3: [Slope](../chapters/causal-inference.llms.md#def-population-slope) of year 1 LDL on baseline LDL among the HERS women with both values, with all the values and after two ways to [impute](#def-imputation) hidden baseline values.
>
> We hide each woman’s baseline LDL with [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.4, whatever her two LDL values are, so the values are [missing completely at random](#def-mcar). The [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is year 1 LDL. We [impute](#def-imputation) the hidden values in two ways:
>
> - **Without the outcome**: draw one of the recorded baseline values [at random](https://morrison-lab.github.io/pds/probability-basics.html#def-random-choice).
> - **With the outcome**: fit a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) of baseline LDL on year 1 LDL to the recorded values, and add a [random](https://morrison-lab.github.io/pds/notation.html#def-random) draw from a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) to each woman’s [predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value). The draw has mean 0, and its [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) is the [residual standard error](https://morrison-lab.github.io/lds/chapters/linear-regression-error.html#def-residual-standard-error).
>
> [Table 6.3](#tbl-impute-slopes) shows the [slope](../chapters/causal-inference.llms.md#def-population-slope) of year 1 LDL on baseline LDL, averaged over 500 repetitions. According to [Theorem 6.5](#thm-impute-without-outcome), the draws without the outcome multiply the [slope](../chapters/causal-inference.llms.md#def-population-slope) by the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of recording a value: 0.6 times 0.611 is 0.367. According to [Theorem 6.6](#thm-impute-with-outcome), the draws with the outcome keep the slope if they come from the [conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) of the hidden value given year 1 LDL. The [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) only approximates that condition. The [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) in the table are within 0.001 of what [Theorem 6.5](#thm-impute-without-outcome) and [Theorem 6.6](#thm-impute-with-outcome) give.

> **NOTE:**
>
> *Remark 6.1* (Use the outcome to impute a predictor). When a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) has missing values, include the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) in the model that [imputes](#def-imputation) it. Leaving the outcome out [biases](https://morrison-lab.github.io/sds/estimation.html#def-bias) the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the predictor’s association with the outcome [\[1, p. 447\]](#ref-vittinghoff2e). [Theorem 6.5](#thm-impute-without-outcome) gives the size of that bias for one [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) with values [missing completely at random](#def-mcar).

When several variables have missing values, each one can have its own [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) that [imputes](#def-imputation) it from the others. The models take turns until the imputed values settle down [\[1, Sec. 11.5.2.1\]](#ref-vittinghoff2e). The R package [`mice`](https://cran.r-project.org/package=mice) does this [multiple imputation](#def-multiple-imputation) by chained equations, and computes the [pooled estimate](#def-pooled-estimate).

## 6.5 Sensitivity analysis

The corrections so far assume that values are [missing at random](#def-mar), and the recorded [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) can’t confirm that assumption.

> **NOTE:**
>
> **Definition 6.8 (Missing at random sensitivity analysis)**
>
> A **missing at random sensitivity analysis** repeats an analysis under assumptions that depart from [missing at random](#def-mar) by different amounts, to see how much the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) change [\[11\]](#ref-leacy2017delta).

> **NOTE:**
>
> **Definition 6.9 (Delta adjustment)**
>
> For a numeric $Y$, a **delta adjustment** adds a chosen number $\delta$ to each value $Z$ that a [multiple imputation](#def-multiple-imputation) draws under the [missing at random](#def-mar) assumption. The equation shows one group: the number $\delta$ can differ between groups, such as treatment arms, if everyone’s group is recorded [\[11\]](#ref-leacy2017delta):
>
> $$\tilde{Y}_{\delta} \stackrel{\text{def}}{=}
> \begin{cases}
> Y& \text{if } R = 1 \\
> Z + \delta & \text{if } R = 0
> \end{cases}
> \tag{6.35}$$

> **NOTE:**
>
> **Example 6.13 (The effect of hormone therapy on LDL in HERS)** We now [impute](#def-multiple-imputation) the values that HERS really failed to record. We [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [difference](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) in mean year 1 LDL between the hormone therapy arm and the placebo arm, adjusted for baseline LDL, among the women with a baseline value. Perhaps the women in the hormone therapy arm who missed the visit had stopped their pills, so their year 1 LDL was higher than the model [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value). This [sensitivity analysis](#def-mar-sensitivity-analysis) therefore adds $\delta$ to the [imputed](#def-imputation) values in that arm, and 0 to the imputed values in the placebo arm.
>
> Show R code
>
> ``` downlit
> hers_trial <- dplyr::filter(hers_all, !is.na(LDL))
> missing_ht <- is.na(hers_trial$LDL1[hers_trial$HT == 1])
> trial_fit <- lm(LDL1 ~ HT + LDL, data = hers_trial)
> trial_draws <- replicate(n_imputations, {
>   draw_imputation(trial_fit, hers_trial)
> })
> trial_effect <- function(draw, delta) {
>   completed_trial <- hers_trial
>   missing <- is.na(hers_trial$LDL1)
>   completed_trial$LDL1[missing] <- (draw + delta * hers_trial$HT)[missing]
>   fit <- lm(LDL1 ~ HT + LDL, data = completed_trial)
>   fit_summary <- summary(fit)
>   fit_summary$coefficients["HT", 1:2]
> }
> effect_at_delta <- function(delta) {
>   fits <- apply(trial_draws, 2, trial_effect, delta = delta)
>   # pool_estimates() is defined in an earlier example
>   pooled <- pool_estimates(fits[1, ], fits[2, ]) # nolint: object_usage_linter
>   data.frame(
>     delta = delta,
>     estimate = pooled[["estimate"]],
>     se = pooled[["se"]]
>   )
> }
> effects <- seq(0, 50, by = 10) |>
>   lapply(effect_at_delta) |>
>   dplyr::bind_rows()
> effects
> ```
>
> [Figure 6.4](#fig-delta-adjustment) shows an effect of -15.5 mg/dL when the values are [missing at random](#def-mar), $\delta = 0$. With $\delta = 50$ mg/dL, the effect is -12.2 mg/dL. The effect moves so little because few values are missing: 90 of the 1,373 women in the hormone therapy arm, or 6.6%. The whole [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is still under 0. The conclusion therefore holds that hormone therapy reduces LDL, even if the missing values in that arm are 50 mg/dL higher than the model says.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(effects) +
> >   ggplot2::aes(x = delta, y = estimate) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(y = estimate - 1.96 * se, yend = estimate + 1.96 * se)
> >   ) +
> >   ggplot2::geom_point(size = 2.5, colour = "#1F82C0") +
> >   ggplot2::labs(
> >     x = "Added to imputed values in the hormone therapy arm (mg/dL)",
> >     y = "Difference in mean LDL (mg/dL)"
> >   )
> > ```
> >
> > [![Estimated difference in mean LDL with intervals, for added amounts from 0 to 50 mg/dL. The estimate rises steadily from about -15 to about -12, and every interval stays well under 0.](incomplete-data_files/figure-revealjs/delta-adjustment-plot-1.png)](incomplete-data_files/figure-revealjs/delta-adjustment-plot-1.png "Figure 6.4: Estimated effect of hormone therapy on mean year 1 LDL in HERS, adjusted for baseline LDL,  with 95% confidence intervals, after a delta adjustment in the hormone therapy arm.")
> >
> > Figure 6.4: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) effect of hormone therapy on mean year 1 LDL in HERS, adjusted for baseline LDL, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), after a [delta adjustment](#def-delta-adjustment) in the hormone therapy arm.

> **NOTE:**
>
> **Theorem 6.7 (A delta adjustment moves a mean by the missing share of the added amount)** Suppose that $m$ of the $n$ people in a group have a missing [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), and that an [imputation](#def-imputation) fills in those $m$ values. Let ${{\bar{y}}_{0}}$ be the group’s [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) after the imputation, and let ${{\bar{y}}_{\delta}}$ be its mean after a [delta adjustment](#def-delta-adjustment) also adds $\delta$ to each [imputed](#def-imputation) value. The adjustment moves the mean ${{\bar{y}}_{0}}$ by $\delta$ times the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the group with a missing outcome:
>
> $${{\bar{y}}_{\delta}} = {{\bar{y}}_{0}} + \delta \frac{m}{n} \tag{6.36}$$

> **NOTE:**
>
> *Proof*. Let $r_i$ be 1 if person $i$’s [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) is recorded and 0 if it is missing. Let $y_{i0}$ be person $i$’s value after the [imputation](#def-imputation), and let $y_{i\delta}$ be their value after the [delta adjustment](#def-delta-adjustment). The adjustment adds $\delta$ if $r_i = 0$ and adds nothing if $r_i = 1$:
>
> $$y_{i\delta} = y_{i0} + (1 - r_i) \delta \tag{6.37}$$
>
> Average over the group:
>
> $$\begin{aligned}
> {{\bar{y}}_{\delta}}
> &\stackrel{\text{def}}{=}\frac{1}{n}\sum_{i=1}^{n} y_{i\delta}
> \\ &\quad \text{(definition of the mean)}
> \\ &= {\frac{1}{n}\sum_{i=1}^{n} \mathopen{}\left(y_{i0} + (1 - r_i) \delta\right)\mathclose{}}
> \\ &\quad \text{(substitute the value after the adjustment)}
> \\ &= \frac{1}{n}\sum_{i=1}^{n} y_{i0} + \frac{1}{n}\sum_{i=1}^{n} (1 - r_i) \delta
> \\ &\quad \text{(split the sum)}
> \\ &= \frac{1}{n}\sum_{i=1}^{n} y_{i0} + \delta \frac{1}{n}\sum_{i=1}^{n} (1 - r_i)
> \\ &\quad \text{(factor out } \delta \text{)}
> \\ &= {{\bar{y}}_{0}} + \delta \frac{1}{n}\sum_{i=1}^{n} (1 - r_i)
> \\ &\quad \text{(definition of the mean)}
> \\ &= {{\bar{y}}_{0}} + \delta \frac{m}{n}
> \\ &\quad \text{(} m \text{ people have } r_i = 0 \text{)}
> \end{aligned}
> \tag{6.38}$$

> **NOTE:**
>
> **Example 6.14 (The added amount that would remove the effect in HERS)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > in_ht <- hers_trial$HT == 1
> > value_missing <- is.na(hers_trial$LDL1)
> > missing_share <- mean(missing_ht)
> > recorded_mean <- mean(hers_trial$LDL1[in_ht], na.rm = TRUE)
> >
> > # one row for each woman, and one column for each imputation
> > completed_ldl <- trial_draws
> > completed_ldl[!value_missing, ] <- hers_trial$LDL1[!value_missing]
> > placebo_mean <- mean(completed_ldl[!in_ht, ])
> >
> > shifted_mean <- function(delta) {
> >   shifted_ldl <- completed_ldl
> >   shifted_rows <- in_ht & value_missing
> >   shifted_ldl[shifted_rows, ] <- shifted_ldl[shifted_rows, ] + delta
> >   mean(shifted_ldl[in_ht, ])
> > }
> >
> > difference_at_zero <- shifted_mean(0) - placebo_mean
> > removing_delta <- -difference_at_zero / missing_share
> > delta_headings <- c(
> >   "Added (mg/dL)", "Hormone therapy mean", "Placebo mean", "Difference"
> > )
> > added_amounts <- c(0, 50, removing_delta)
> > tibble::tibble(delta = added_amounts) |>
> >   dplyr::mutate(
> >     ht_mean = purrr::map_dbl(delta, shifted_mean),
> >     placebo_mean = placebo_mean,
> >     difference = round(ht_mean - placebo_mean, 6)
> >   ) |>
> >   knitr::kable(digits = 1, col.names = delta_headings)
> > ```
> >
> > | Added (mg/dL) | Hormone therapy mean | Placebo mean | Difference |
> > |--------------:|---------------------:|-------------:|-----------:|
> > |           0.0 |                124.8 |          140 |      -15.2 |
> > |          50.0 |                128.1 |          140 |      -12.0 |
> > |         232.5 |                140.0 |          140 |        0.0 |
> >
> > Table 6.4: [Mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) year 1 LDL in each arm of HERS (mg/dL), averaged over the [imputations](#def-imputation), for three amounts added to the [imputed](#def-imputation) values in the hormone therapy arm.
>
> [Table 6.4](#tbl-delta-shift) uses the same [imputations](#def-imputation) as [Example 6.13](#exm-delta-adjustment), without the adjustment for baseline LDL. The hormone therapy arm has 90 missing values among its 1,373 women. According to [Theorem 6.7](#thm-delta-shift), adding 50 mg/dL to those values moves the arm’s [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) by 50 mg/dL times the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) missing, which is 3.3 mg/dL. The placebo arm keeps its mean, so the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the arms moves by the same amount.
>
> [Theorem 6.7](#thm-delta-shift) also gives the $\delta$ that would make the difference 0. It is the size of the difference at $\delta = 0$, divided by the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) missing: 15.2 / 0.0655, or about 233 mg/dL. The women with missing values would need a mean year 1 LDL that much higher than the model [predicts](../chapters/Linear-models-overview.llms.md#def-predicted-value). The mean of the recorded values in that arm is only 125 mg/dL, so the missing values are not a plausible explanation for the whole effect.

> **NOTE:**
>
> *Remark 6.2* (Binary variables shift on the log-odds scale). If $Y$ is 0 or 1, adding $\delta$ to an [imputed](#def-imputation) value would give values other than 0 and 1. The [delta adjustment](#def-delta-adjustment) then adds $\delta$ to the [log-odds](https://morrison-lab.github.io/pds/probability-basics.html#def-log-odds) that $Y= 1$, before each value is drawn [\[11\]](#ref-leacy2017delta).

# 7 Further reading

- [*Flexible Imputation of Missing Data*](https://stefvanbuuren.name/fimd/) by Stef van Buuren [\[12\]](#ref-van2018flexible) is a free online book about [multiple imputation](#def-multiple-imputation), by an author of the `mice` package.
- Mohan and Pearl [\[2\]](#ref-mohan2021graphical) cover recovery of other quantities from [missingness graphs](#def-m-graph), including some that are [recoverable](#def-recoverable) when values are [missing not at random](#def-mnar).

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

\[8\]

Wiktionary contributors, “Imputation — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/imputation>

\[9\]

Wikipedia contributors, “Imputation (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Imputation_(statistics)>

\[10\]

F. E. Harrell, *Regression modeling strategies: With applications to linear models, logistic regression, and survival analysis*, 2nd ed. Springer, 2015. doi: [10.1007/978-3-319-19425-7](https://doi.org/10.1007/978-3-319-19425-7).

\[11\]

F. P. Leacy, S. Floyd, T. A. Yates, and I. R. White, “Analyses of sensitivity to the missing-at-random assumption using multiple imputation with delta adjustment: Application to a tuberculosis/HIV prevalence survey with incomplete HIV-status data,” *American Journal of Epidemiology*, vol. 185, no. 4, pp. 304–315, 2017, doi: [10.1093/aje/kww107](https://doi.org/10.1093/aje/kww107).

\[12\]

S. Van Buuren, *Flexible imputation of missing data*. CRC press, 2018. Available: <https://stefvanbuuren.name/fimd/>

Back to top
