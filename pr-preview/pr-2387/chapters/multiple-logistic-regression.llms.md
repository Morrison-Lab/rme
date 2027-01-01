# Multiple Logistic Regression

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2027-01-01: 9:43:00 (UTC)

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

A [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) can have several [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors). [Likelihood ratio tests](#def-lrt) compare such models, and [Pearson residuals](#def-pearson-residual) show where a model fits poorly.

> **NOTE:**
>
> From the [Models for Binary Outcomes](../chapters/logistic-regression.llms.md) chapter:
>
> - the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and how to interpret its [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)
>
> From the [Fitting Logistic Regression Models](../chapters/fitting-logistic-regression-models.llms.md) chapter:
>
> - [estimation](../chapters/fitting-logistic-regression-models.llms.md#estimating-logistic-regression-models) and [inference](../chapters/fitting-logistic-regression-models.llms.md#inference-for-logistic-regression-models)

# 1 Multiple logistic regression

## 1.1 Example: coronary heart disease in the WCGS study

### 1.1.1 Coronary heart disease (WCGS) study data

Let’s use the data from the Western Collaborative Group Study (WCGS) (Rosenman et al. [\[1\]](#ref-rosenman1975coronary)) to explore multiple [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression):

*From Vittinghoff et al. [\[2\]](#ref-vittinghoff2e):*

“The **Western Collaborative Group Study (WCGS)** was a large epidemiological study designed to investigate the association between the”type A” behavior pattern and coronary heart disease (CHD)“.

> **NOTE:**
>
> **Exercise 1.1** What is “type A” behavior?

> **NOTE:**
>
> *Solution 1.1*. *From Wikipedia, “Type A and Type B personality theory”:*
>
> “The hypothesis describes Type A individuals as outgoing, ambitious, rigidly organized, highly status-conscious, impatient, anxious, proactive, and concerned with time management….
>
> The hypothesis describes Type B individuals as a contrast to those of Type A. Type B personalities, by definition, are noted to live at lower stress levels. They typically work steadily and may enjoy achievement, although they have a greater tendency to disregard physical or mental stress when they do not achieve.”

#### Study design

*from `?faraway::wcgs`:*

3154 healthy young men aged 39-59 from the San Francisco area were assessed for their personality type. All were free from coronary heart disease at the start of the research. Eight and a half years later change in CHD status was recorded.

*Details (from `faraway::wcgs`)*

The WCGS began in 1960 with 3,524 male volunteers who were employed by 11 California companies. Subjects were 39 to 59 years old and free of heart disease as determined by electrocardiogram. After the initial screening, the study population dropped to 3,154 and the number of companies to 10 because of various exclusions. The cohort comprised both blue- and white-collar employees.

### 1.1.2 Baseline data collection

socio-demographic characteristics:

- age
- education
- marital status
- income
- occupation
- physical and physiological including:
- height
- weight
- blood pressure
- electrocardiogram
- corneal arcus

biochemical measurements:

- cholesterol and lipoprotein fractions;
- medical and family history and use of medications;

behavioral data:

- Type A interview,
- smoking,
- exercise
- alcohol use.

Later surveys added data on:

- anthropometry
- triglycerides
- Jenkins Activity Survey
- caffeine use

The sample mean follow-up time was 8.5 years, with repeat examinations.

### 1.1.3 Load the data

Here, I load the data:

Show R code

``` downlit
### load the data directly from a UCSF website:
library(haven)
url <- paste0(
  # I'm breaking up the url into two chunks for readability
  "https://regression.ucsf.edu/sites/g/files/",
  "tkssra6706/f/wysiwyg/home/data/wcgs.dta"
)
wcgs <- haven::read_dta(url)
```

A copy is also available on [Kaggle](https://www.kaggle.com/datasets/nmd2104/wcgs-data).

[Table 1.1](#tbl-wcgs) shows the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) before any cleaning.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs
> ```
>
> Table 1.1: [Data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) from the Western Collaborative Group Study (WCGS).

### 1.1.4 Data cleaning

Now let’s do some data cleaning

Show R code

``` downlit
library(arsenal) # provides `set_labels()`
library(forcats) # provides `as_factor()`
library(haven)
library(plotly)
wcgs <- wcgs |>
  mutate(
    age = age |>
      arsenal::set_labels("Age (years)"),
    arcus = arcus |>
      as.logical() |>
      arsenal::set_labels("Arcus Senilis"),
    time169 = time169 |>
      as.numeric() |>
      arsenal::set_labels("Observation (follow up) time (days)"),
    dibpat = dibpat |>
      as_factor() |>
      relevel(ref = "Type B") |>
      arsenal::set_labels("Behavioral Pattern"),
    typchd69 = typchd69 |>
      labelled(
        label = "Type of CHD Event",
        labels =
          c(
            "None" = 0,
            "infdeath" = 1,
            "silent" = 2,
            "angina" = 3
          )
      ),

    # turn stata-style labelled variables in to R-style factors:
    across(
      where(is.labelled),
      haven::as_factor
    )
  )
```

### 1.1.5 What’s in the data

[Table 1.2](#tbl-wcgs-demos) summarizes the data.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(gtsummary)
> wcgs |>
>   dplyr::select(
>     -dplyr::all_of(c("id", "uni", "t1"))
>   ) |>
>   gtsummary::tbl_summary(
>     by = "chd69",
>     missing_text = "Missing"
>   ) |>
>   gtsummary::add_p() |>
>   gtsummary::add_overall() |>
>   gtsummary::bold_labels() |> 
>   gtsummary::separate_p_footnotes()
> ```
>
> [TABLE]
>
> Table 1.2: Baseline characteristics by CHD status at end of follow-up

### 1.1.6 Data by age and personality type

For now, we will look at the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between age and personality type (`dibpat`). To make it easier to visualize the data, we summarize the event rates for each combination of age:

Show R code

``` downlit
library(dplyr)
odds <- function(pi) pi / (1 - pi)
chd_grouped_data <-
  wcgs |>
  summarize(
    .by = c(age, dibpat),
    n = sum(chd69 %in% c("Yes", "No")),
    x = sum(chd69 == "Yes")
  ) |>
  mutate(
    `n - x` = n - x,
    `p(chd)` = (x / n) |>
      labelled(label = "CHD Event by 1969"),
    `odds(chd)` = `p(chd)` / (1 - `p(chd)`),
    `logit(chd)` = log(`odds(chd)`)
  )

chd_grouped_data
```

### 1.1.7 Graphical exploration

[Figure 1.1](#fig-chd-graph-prob-scale) shows the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of men who had coronary heart disease (CHD) by 1969, at each age.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `_sec_exm_wcgs.qmd` makes `chd_grouped_data` and `odds()`
> library(ggplot2)
> library(scales)
> size_range <- c(1, 4)
> percent_labels <- scales::label_percent()
> odds_axis <- sec_axis(~ odds(.), name = "odds(CHD Event by 1969)")
> chd_plot_probs <-
>   chd_grouped_data |>
>   ggplot() +
>   aes(
>     x = age,
>     y = `p(chd)`,
>     col = dibpat
>   ) +
>   geom_point(aes(size = n), alpha = .7) +
>   scale_size(range = size_range) +
>   geom_line() +
>   ylab("P(CHD Event by 1969)") +
>   scale_y_continuous(labels = percent_labels, sec.axis = odds_axis) +
>   theme(legend.position = "bottom")
>
> print(chd_plot_probs)
> ```
>
> [![Two jagged lines of the rate of heart disease against age, from 39 to 59 years, one for each behavior pattern. The rate for Type A rises from about 9% at age 39 to 23% at age 59. The rate for Type B is lower at nearly every age, mostly under 10%, and jumps to 24% at age 59. The points for the older ages are smaller.](multiple-logistic-regression_files/figure-html/unnamed-chunk-7-1.png)](multiple-logistic-regression_files/figure-html/unnamed-chunk-7-1.png "Figure 1.1: Proportion of men in the WCGS who had CHD by 1969, by age and behavior pattern. Larger marks stand for more men. The right axis gives the matching odds.")
>
> Figure 1.1: [Proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of men in the WCGS who had CHD by 1969, by age and behavior pattern. Larger marks stand for more men. The right axis gives the matching [odds](../chapters/binary-outcome-associations.llms.md#def-odds).

## 1.2 Odds scale

[Figure 1.2](#fig-chd-odds-scale) shows the same [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) with the vertical axis spaced evenly in the [odds](../chapters/binary-outcome-associations.llms.md#def-odds).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `_fig-chd-graph-prob-scale.qmd` makes `chd_plot_probs` and `odds_axis`
> odds_inv <- function(omega) omega / (1 + omega)
> trans_odds <- trans_new(
>   name = "odds",
>   transform = odds,
>   inverse = odds_inv
> )
>
> chd_plot_odds <- chd_plot_probs +
>   scale_y_continuous(
>     trans = trans_odds, # this line changes the vertical spacing
>     name = chd_plot_probs$labels$y,
>     sec.axis = odds_axis
>   )
>
> print(chd_plot_odds)
> ```
>
> [![The same two lines of the rate of heart disease against age. The ticks for the odds on the right axis are evenly spaced, and the ticks for the rate on the left axis get slightly farther apart toward the top. The shape of the lines hardly changes.](multiple-logistic-regression_files/figure-html/unnamed-chunk-8-1.png)](multiple-logistic-regression_files/figure-html/unnamed-chunk-8-1.png "Figure 1.2: The proportions from Figure 1.1, with the vertical axis spaced evenly in the odds.")
>
> Figure 1.2: The [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) from [Figure 1.1](#fig-chd-graph-prob-scale), with the vertical axis spaced evenly in the [odds](../chapters/binary-outcome-associations.llms.md#def-odds).

## 1.3 Log-odds (logit) scale

In [Figure 1.3](#fig-chd_plot_logit), the vertical axis is spaced evenly in the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> # `_fig-chd-graph-prob-scale.qmd` makes `chd_plot_probs`,
> # and `_fig-chd-odds-scale.qmd` makes `odds_inv()`
> logit <- function(pi) pi |> odds() |> log()
> expit <- function(eta) eta |> exp() |> odds_inv()
> trans_logit <- trans_new(
>   name = "logit",
>   transform = logit,
>   inverse = expit
> )
> rate_ticks <- c(1:10, 15, 20) / 100
> logit_axis <- sec_axis(~ logit(.), name = "log(odds(CHD Event by 1969))")
>
> chd_plot_logit <-
>   chd_plot_probs +
>   scale_y_continuous(
>     trans = trans_logit, # this line changes the vertical spacing
>     name = chd_plot_probs$labels$y,
>     breaks = rate_ticks,
>     minor_breaks = NULL,
>     sec.axis = logit_axis
>   )
>
> print(chd_plot_logit)
> ```
>
> [![The same two lines of the rate of heart disease against age. The ticks for the log-odds on the right axis are evenly spaced, so the low rates are spread out and the high rates are closer together. The line for Type B dips to 0.8% at age 42 and runs off the bottom of the plot at age 56.](multiple-logistic-regression_files/figure-html/unnamed-chunk-9-1.png)](multiple-logistic-regression_files/figure-html/unnamed-chunk-9-1.png "Figure 1.3: The proportions from Figure 1.1, with the vertical axis spaced evenly in the log-odds. The left axis marks every 1% up to 10%, because most of the values are that low. None of the 27 Type B men aged 56 had CHD by 1969, so their log-odds is -\infty and the line leaves the plot there.")
>
> Figure 1.3: The [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) from [Figure 1.1](#fig-chd-graph-prob-scale), with the vertical axis spaced evenly in the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds). The left axis marks every 1% up to 10%, because most of the values are that low. None of the 27 Type B men aged 56 had CHD by 1969, so their log-odds is $-\infty$ and the line leaves the plot there.

### 1.3.1 Logistic regression models for CHD data

For the `wcgs` dataset, let’s consider a **[logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression)** for the outcome of Coronary Heart Disease ($Y$; `chd` in computer output):

- $Y = 1$ if an individual developed CHD by the end of the study;
- $Y = 0$ if they have not developed CHD by the end of the study.

Let’s include an intercept, two covariates, plus their [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction):

- $A$: age at study enrollment (`age`, recorded in years)
- $P$: personality type (`dibpat`):
  - $P = 1$ represents “Type A personality”,
  - $P = 0$ represents “Type B personality”.
- $PA$: the interaction of personality type and age (`dibpat:age`)
- $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= (1, A, P, PA)$

Show R code

``` downlit
chd_glm_contrasts <-
  wcgs |>
  glm(
    "data" = _,
    "formula" = chd69 == "Yes" ~ dibpat * age,
    "family" = binomial(link = "logit")
  )

library(equatiomatic)
equatiomatic::extract_eq(chd_glm_contrasts)
```

$$\log\left[ \frac { P( \operatorname{chd69} = \operatorname{Yes} ) }{ 1 - P( \operatorname{chd69} = \operatorname{Yes} ) } \right] = \alpha + \beta_{1}(\operatorname{dibpat}_{\operatorname{Type\ A}}) + \beta_{2}(\operatorname{age}) + \beta_{3}(\operatorname{dibpat}_{\operatorname{Type\ A}} \times \operatorname{age})$$

Or in more formal notation:

$$\begin{aligned}
Y_i | \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i &\ \sim_{\perp\!\!\!\perp}\ \operatorname{Ber}(\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i))
\\
\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &= \operatorname{expit}(\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}))
\\
\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) &= \beta_0 + \beta_P p + \beta_A a + \beta_{PA} pa
\end{aligned}
\tag{1.1}$$

### 1.3.2 Models superimposed on data

We can graph our fitted models on each scale (probability, [odds](../chapters/binary-outcome-associations.llms.md#def-odds), [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds)).

To draw a [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) around each curve, we compute the [fitted log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) and its [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) at each age. We take a [95% interval on the log-odds scale](../chapters/fitting-logistic-regression-models.llms.md#thm-ci-logodds), then [convert both limits to probabilities](../chapters/fitting-logistic-regression-models.llms.md#thm-ci-prob). The bands are pointwise: the approximate 95% [coverage](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) applies to the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) at any one age, not to the whole curve at once.

Show R code

``` downlit
stopifnot(chd_glm_contrasts$converged)

chd_fit_grid <- tidyr::expand_grid(
  age = seq(min(wcgs$age), max(wcgs$age), by = 0.25),
  dibpat = factor(levels(wcgs$dibpat), levels = levels(wcgs$dibpat))
)
chd_fit_link <- predict(
  chd_glm_contrasts,
  newdata = chd_fit_grid,
  type = "link",
  se.fit = TRUE
)
chd_fit_bands <- chd_fit_grid |>
  mutate(
    fitted = plogis(chd_fit_link$fit),
    lower = plogis(chd_fit_link$fit - qnorm(0.975) * chd_fit_link$se.fit),
    upper = plogis(chd_fit_link$fit + qnorm(0.975) * chd_fit_link$se.fit)
  )

# the same two layers go on all three figures
chd_fit_layers <- list(
  geom_ribbon(
    data = chd_fit_bands,
    aes(x = age, ymin = lower, ymax = upper, fill = dibpat),
    alpha = 0.25,
    inherit.aes = FALSE,
    show.legend = FALSE
  ),
  geom_line(
    data = chd_fit_bands,
    aes(x = age, y = fitted, col = dibpat),
    linewidth = 1,
    inherit.aes = FALSE
  )
)
```

#### probability scale

[Figure 1.4](#fig-fitted-probs-chd) shows the [fitted risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi). Both bands are widest at the oldest ages, where the [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) are highest and the men are fewest.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> print(chd_plot_probs + chd_fit_layers)
> ```
>
> [![Line plot of the probability of a CHD event against age, from 39 to 59 years. The fitted Type A curve lies over the fitted Type B curve at every age. Each curve rises with age and has a shaded band, and the Type A band is the wider one at older ages. Jagged thin lines and points show the observed proportions.](multiple-logistic-regression_files/figure-html/fitted-probs-chd-plot-1.png)](multiple-logistic-regression_files/figure-html/fitted-probs-chd-plot-1.png "Figure 1.4: Fitted CHD risk by age and behavior pattern, on the probability scale, with pointwise 95% confidence bands")
>
> Figure 1.4: [Fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) CHD [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) by age and behavior pattern, on the [probability scale](https://morrison-lab.github.io/pds/probability-basics.html#def-probability), with [pointwise 95% confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

#### odds scale

[Figure 1.5](#fig-fitted-odds-chd) shows the same curves and bands on the [odds scale](../chapters/binary-outcome-associations.llms.md#def-odds).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> print(chd_plot_odds + chd_fit_layers)
> ```
>
> [![Line plot of the probability of a CHD event against age, with the vertical axis spaced in proportion to the odds. The fitted Type A curve and its shaded band rise faster than the fitted Type B curve and its band. Jagged thin lines and points show the observed proportions.](multiple-logistic-regression_files/figure-html/fitted-odds-chd-plot-1.png)](multiple-logistic-regression_files/figure-html/fitted-odds-chd-plot-1.png "Figure 1.5: Fitted CHD odds by age and behavior pattern, on the odds scale, with pointwise 95% confidence bands")
>
> Figure 1.5: [Fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) CHD [odds](../chapters/binary-outcome-associations.llms.md#def-odds) by age and behavior pattern, on the [odds scale](../chapters/binary-outcome-associations.llms.md#def-odds), with [pointwise 95% confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

#### log-odds (logit) scale

[Figure 1.6](#fig-fitted-log-odds) shows them on the [log-odds scale](../chapters/binary-outcome-associations.llms.md#def-logodds), where the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) is a pair of straight lines.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> print(chd_plot_logit + chd_fit_layers)
> ```
>
> [![Line plot of the probability of a CHD event against age, with the vertical axis spaced in proportion to the log-odds. The two fitted curves are straight lines. Each shaded band is narrowest near the middle ages and widens toward both ends. Jagged thin lines and points show the observed proportions.](multiple-logistic-regression_files/figure-html/fitted-log-odds-plot-1.png)](multiple-logistic-regression_files/figure-html/fitted-log-odds-plot-1.png "Figure 1.6: Fitted CHD log-odds by age and behavior pattern, on the log-odds scale, with pointwise 95% confidence bands")
>
> Figure 1.6: [Fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) CHD [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) by age and behavior pattern, on the [log-odds scale](../chapters/binary-outcome-associations.llms.md#def-logodds), with [pointwise 95% confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)

### 1.3.3 Interpreting the model parameters

> **NOTE:**
>
> **Exercise 1.2 (Interpret the coefficients of the WCGS interaction model)** The [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1) has the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(p, a) = \beta_0 + \beta_P p + \beta_A a + \beta_{PA} p a$ on the [log-odds scale](../chapters/binary-outcome-associations.llms.md#def-logodds). Its [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) variable is the product $p a$. The [general procedure for interpreting a regression coefficient](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) applies to this function.
>
> Interpret each of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0$, $\beta_P$, $\beta_A$, and $\beta_{PA}$ on the log-odds scale and on the [odds scale](../chapters/binary-outcome-associations.llms.md#def-odds), in math and in words.

> **NOTE:**
>
> *Solution 1.2* (Interpretations of the coefficients of the WCGS interaction model). The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of CHD at [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) values $(p, a)$ are denoted
>
> $$\omega(p, a) \stackrel{\text{def}}{=}\operatorname{odds}(Y= 1 \mid P = p, A = a) \tag{1.2}$$
>
> These odds are the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds): $\omega(p, a) = {\operatorname{exp}\mathopen{}\left\{\eta(p, a)\right\}\mathclose{}}$.
>
> **[Intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).** At $p = 0$ and $a = 0$, the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is
>
> $$\begin{aligned}
> \eta(0, 0) &= \beta_0 + \beta_P \cdot 0 + \beta_A \cdot 0 + \beta_{PA} \cdot 0 \cdot 0
> \\ &\quad \text{(model equation at } p = 0, a = 0 \text{)}
> \\
> &= \beta_0 + 0 + 0 + 0
> \\ &\quad \text{(multiply by zero)}
> \\
> &= \beta_0
> \\ &\quad \text{(add zeros)}
> \end{aligned}
> \tag{1.3}$$
>
> $\beta_0$ is the log-odds of CHD for a 0-year-old person with a type B personality.
>
> WCGS participants were 39 to 59 years old at enrollment [\[1, p. 872\]](#ref-rosenman1975coronary). Age 0 is far outside the observed [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). This [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is therefore an extrapolation. Centering age at a representative value (replacing $A$ with $A - \bar{A}$) is the standard remedy. The intercept term is then the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) at the mean age. There are [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) near that age.
>
> On the [odds scale](../chapters/binary-outcome-associations.llms.md#def-odds),
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\eta(0, 0)\right\}\mathclose{}}
> && \text{(} \beta_0 \text{ as a log-odds)}
> \\
> &= \omega(0, 0)
> && \text{(exponential of log-odds)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(Y= 1 \mid P = 0, A = 0\right)\mathclose{}}}}{1 - {{\Pr\mathopen{}\left(Y= 1 \mid P = 0, A = 0\right)\mathclose{}}}}
> && \text{(definition of odds)}
> \\
> &= \frac{{{\Pr\mathopen{}\left(Y= 1 \mid P = 0, A = 0\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(Y= 0 \mid P = 0, A = 0\right)\mathclose{}}}}
> && \text{(complement rule)}
> \end{aligned}
> \tag{1.4}$$
>
> ${\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}}$ is the odds of CHD for a 0-year-old person with a type B personality.
>
> The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) in [Equation 1.4](#eq-wcgs-exp-beta0) are also evaluated at age 0, outside the cohort’s ages of 39 to 59 years. Centering age before fitting gives an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) whose odds are evaluated at the mean age instead.
>
> **Age [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).** At $p = 0$, the [derivative of](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) the log-odds with respect to age is
>
> $$\begin{aligned}
> \frac{\partial \eta(0, a)}{\partial a}
> &= \frac{\partial}{\partial a} \mathopen{}\left(\beta_0 + \beta_P \cdot 0 + \beta_A a + \beta_{PA} \cdot 0 \cdot a\right)\mathclose{}
> \\ &\quad \text{(model equation at } p = 0 \text{)}
> \\
> &= \frac{\partial}{\partial a} \mathopen{}\left(\beta_0 + 0 + \beta_A a + 0\right)\mathclose{}
> \\ &\quad \text{(multiply by zero)}
> \\
> &= \frac{\partial}{\partial a} \mathopen{}\left(\beta_0 + \beta_A a\right)\mathclose{}
> \\ &\quad \text{(add zeros)}
> \\
> &= \frac{\partial}{\partial a} \beta_0 + \frac{\partial}{\partial a} \mathopen{}\left(\beta_A a\right)\mathclose{}
> \\ &\quad \text{(derivative of a sum)}
> \\
> &= 0 + \beta_A
> \\ &\quad \text{(differentiate)}
> \\
> &= \beta_A
> \\ &\quad \text{(add zero)}
> \end{aligned}
> \tag{1.5}$$
>
> $\beta_A$ is the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) the log-odds of CHD over age, among people with type B personalities.
>
> The [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) between two ages one year apart is the same number:
>
> $$\begin{aligned}
> &\eta(0, a + 1) - \eta(0, a)
> \\
> &= \mathopen{}\left(\beta_0 + \beta_A (a + 1)\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_A a\right)\mathclose{}
> && \text{(model equation at } p = 0 \text{)}
> \\
> &= \mathopen{}\left(\beta_0 + \beta_A a + \beta_A\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_A a\right)\mathclose{}
> && \text{(distribute } \beta_A \text{)}
> \\
> &= \beta_0 + \beta_A a + \beta_A - \beta_0 - \beta_A a
> && \text{(distribute the minus sign)}
> \\
> &= \beta_A
> && \text{(subtract the equal terms)}
> \end{aligned}
> \tag{1.6}$$
>
> $\beta_A$ is the difference in log-odds of CHD per one-year [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in age, between two people with type B personalities.
>
> The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for a one-year difference in age, among people with personality type $p$, is denoted
>
> $$\text{ϙ}_{\omega}(\Delta a = 1 \mid P = p) \stackrel{\text{def}}{=}\frac{\omega(p, a + 1)}{\omega(p, a)} \tag{1.7}$$
>
> At $p = 0$ this odds ratio is ${\operatorname{exp}\mathopen{}\left\{\beta_A\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{\beta_A\right\}\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\eta(0, a + 1) - \eta(0, a)\right\}\mathclose{}}
> \\ &\quad \text{(} \beta_A \text{ as a difference in log-odds)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta(0, a + 1)\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\eta(0, a)\right\}\mathclose{}}}
> \\ &\quad \text{(exponential of a difference)}
> \\
> &= \frac{\omega(0, a + 1)}{\omega(0, a)}
> \\ &\quad \text{(exponential of log-odds)}
> \\
> &= \text{ϙ}_{\omega}(\Delta a = 1 \mid P = 0)
> \\ &\quad \text{(definition of this odds ratio)}
> \end{aligned}
> \tag{1.8}$$
>
> Among people with type B personalities, the odds of CHD are multiplied by ${\operatorname{exp}\mathopen{}\left\{\beta_A\right\}\mathclose{}}$ per one-year difference in age.
>
> **Personality coefficient.** At $a = 0$, the difference in log-odds between the two personality types is
>
> $$\begin{aligned}
> &\eta(1, 0) - \eta(0, 0)
> \\
> &= \mathopen{}\left(\beta_0 + \beta_P \cdot 1 + \beta_A \cdot 0 + \beta_{PA} \cdot 1 \cdot 0\right)\mathclose{} - \beta_0
> && \text{(model equation)}
> \\
> &= \mathopen{}\left(\beta_0 + \beta_P\right)\mathclose{} - \beta_0
> && \text{(simplify the products)}
> \\
> &= \beta_P
> && \text{(} \beta_0 - \beta_0 = 0 \text{)}
> \end{aligned}
> \tag{1.9}$$
>
> $\beta_P$ is the difference in log-odds of CHD between a 0-year-old person with a type A personality and a 0-year-old person with a type B personality.
>
> On the odds scale,
>
> $$\begin{aligned}
> {\operatorname{exp}\mathopen{}\left\{\beta_P\right\}\mathclose{}}
> &= {\operatorname{exp}\mathopen{}\left\{\eta(1, 0) - \eta(0, 0)\right\}\mathclose{}}
> && \text{(} \beta_P \text{ as a difference in log-odds)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta(1, 0)\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\eta(0, 0)\right\}\mathclose{}}}
> && \text{(exponential of a difference)}
> \\
> &= \frac{\omega(1, 0)}{\omega(0, 0)}
> && \text{(exponential of log-odds)}
> \end{aligned}
> \tag{1.10}$$
>
> ${\operatorname{exp}\mathopen{}\left\{\beta_P\right\}\mathclose{}}$ is the odds ratio of CHD for a 0-year-old person with a type A personality versus a 0-year-old person with a type B personality.
>
> **[Interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient).** At $p = 1$, the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) the log-odds over age is
>
> $$\begin{aligned}
> \frac{\partial \eta(1, a)}{\partial a}
> &= \frac{\partial}{\partial a} \mathopen{}\left(\beta_0 + \beta_P \cdot 1 + \beta_A a + \beta_{PA} \cdot 1 \cdot a\right)\mathclose{}
> \\ &\quad \text{(model at } p = 1 \text{)}
> \\
> &= \frac{\partial}{\partial a} \mathopen{}\left(\beta_0 + \beta_P + \beta_A a + \beta_{PA} a\right)\mathclose{}
> \\ &\quad \text{(multiply by one)}
> \\
> &= \frac{\partial}{\partial a} \beta_0 + \frac{\partial}{\partial a} \beta_P + \frac{\partial}{\partial a} \mathopen{}\left(\beta_A a\right)\mathclose{} + \frac{\partial}{\partial a} \mathopen{}\left(\beta_{PA} a\right)\mathclose{}
> \\ &\quad \text{(derivative of a sum)}
> \\
> &= 0 + 0 + \beta_A + \beta_{PA}
> \\ &\quad \text{(differentiate)}
> \\
> &= {{\color{red}{\beta_A + \beta_{PA}}}}
> \\ &\quad \text{(add zeros)}
> \end{aligned}
> \tag{1.11}$$
>
> The [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) at $p = 0$ is ${{\color{teal}{\beta_A}}}$, by [Equation 1.5](#eq-wcgs-intxn-betaA). The difference between the two slopes is
>
> $$\begin{aligned}
> \frac{\partial \eta(1, a)}{\partial a} - \frac{\partial \eta(0, a)}{\partial a}
> &= \mathopen{}\left({{\color{red}{\beta_A + \beta_{PA}}}}\right)\mathclose{} - {{\color{teal}{\beta_A}}}
> && \text{(substitute the two slopes)}
> \\
> &= \beta_{PA}
> && \text{(} \beta_A - \beta_A = 0 \text{)}
> \end{aligned}
> \tag{1.12}$$
>
> $\beta_{PA}$ is the difference in the slopes of log-odds over age between people with type A personalities and people with type B personalities.
>
> Among people with type A personalities, the difference in log-odds per one-year difference in age is
>
> $$\begin{aligned}
> &\eta(1, a + 1) - \eta(1, a)
> \\
> &= \mathopen{}\left(\beta_0 + \beta_P + (\beta_A + \beta_{PA}) (a + 1)\right)\mathclose{} - \mathopen{}\left(\beta_0 + \beta_P + (\beta_A + \beta_{PA}) a\right)\mathclose{}
> \\ &\quad \text{(model)}
> \\
> &= \beta_0 + \beta_P + (\beta_A + \beta_{PA}) (a + 1) - \beta_0 - \beta_P - (\beta_A + \beta_{PA}) a
> \\ &\quad \text{(distribute the minus sign)}
> \\
> &= (\beta_A + \beta_{PA}) (a + 1) - (\beta_A + \beta_{PA}) a
> \\ &\quad \text{(subtract the equal terms)}
> \\
> &= \beta_A + \beta_{PA}
> \\ &\quad \text{(factor)}
> \end{aligned}
> \tag{1.13}$$
>
> The odds ratio in this group is
>
> $$\begin{aligned}
> &\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 1)
> \\
> &= \frac{\omega(1, a + 1)}{\omega(1, a)}
> && \text{(definition of this odds ratio)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\eta(1, a + 1) - \eta(1, a)\right\}\mathclose{}}
> && \text{(ratio of exponentials)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_A + \beta_{PA}\right\}\mathclose{}}
> && \text{(substitute the difference)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_{PA}\right\}\mathclose{}} \cdot{\operatorname{exp}\mathopen{}\left\{\beta_A\right\}\mathclose{}}
> && \text{(exponential of a sum)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\beta_{PA}\right\}\mathclose{}} \cdot\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 0)
> && \text{(} {\operatorname{exp}\mathopen{}\left\{\beta_A\right\}\mathclose{}} \text{ as an odds ratio)}
> \end{aligned}
> \tag{1.14}$$
>
> Dividing both sides by $\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 0)$ gives
>
> $${\operatorname{exp}\mathopen{}\left\{\beta_{PA}\right\}\mathclose{}} =
> \frac
> {\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 1)}
> {\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 0)}
> \tag{1.15}$$
>
> ${\operatorname{exp}\mathopen{}\left\{\beta_{PA}\right\}\mathclose{}}$ is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two odds ratios per one-year difference in age: the one for people with type A personalities over the one for people with type B personalities.

> **NOTE:**
>
> **Theorem 1.1 (The intercept term is the log-odds of CHD at age 0 for type B personalities)**
>
> In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(p, a)$, the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0$ is the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of CHD for a person of age 0 with a type B personality ($P = 0$):
>
> $$\beta_0 = \eta(0, 0)
> \tag{1.16}$$

> **NOTE:**
>
> *Proof*. [Equation 1.3](#eq-wcgs-intxn-beta0), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Corollary 1.1 (The exponential of the intercept term is the odds of CHD at age 0 for type B personalities)** In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega(p, a)$ of [Equation 1.2](#eq-wcgs-odds-pa), the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_0$ is the odds of CHD for a person of age 0 with a type B personality ($P = 0$):
>
> $${\operatorname{exp}\mathopen{}\left\{\beta_0\right\}\mathclose{}} = \omega(0, 0)
> \tag{1.17}$$

> **NOTE:**
>
> *Proof*. [Theorem 1.1](#thm-wcgs-intercept) gives $\beta_0$ as a [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds). The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) are the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of these log-odds. [Equation 1.4](#eq-wcgs-exp-beta0), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Example 1.1 (The fitted intercept term matches the predicted log-odds at age 0)**
>
> [Table 1.3](#tbl-wcgs-intercept) takes the [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model (`chd_glm_contrasts`) and compares it with the model’s [prediction](../chapters/Linear-models-overview.llms.md#def-predicted-value) for a person of age 0 with a type B personality.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > intercept_points <- data.frame(dibpat = "Type B", age = 0)
> > intercept_logodds <- predict(chd_glm_contrasts, newdata = intercept_points)
> > intercept_risk <- predict(
> >   chd_glm_contrasts,
> >   newdata = intercept_points,
> >   type = "response"
> > )
> > intercept_odds <- intercept_risk / (1 - intercept_risk)
> > intercept_est <- coef(chd_glm_contrasts)[["(Intercept)"]]
> > exp_intercept_est <- exp(intercept_est)
> >
> > tibble::tribble(
> >   ~Scale, ~`From the coefficient`, ~`From the predictions`,
> >   "Log-odds", intercept_est, intercept_logodds,
> >   "Odds", exp_intercept_est, intercept_odds
> > ) |>
> >   dplyr::mutate(dplyr::across(-Scale, \(value) signif(value, 4))) |>
> >   knitr::kable()
> > ```
> >
> > | Scale    | From the coefficient | From the predictions |
> > |:---------|---------------------:|---------------------:|
> > | Log-odds |            -5.803000 |            -5.803000 |
> > | Odds     |             0.003018 |             0.003018 |
> >
> > Table 1.3: The [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model, and the [predicted](../chapters/Linear-models-overview.llms.md#def-predicted-value) [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) and [odds](../chapters/binary-outcome-associations.llms.md#def-odds) of CHD at age 0 with a type B personality.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) give the same numbers. The [odds](../chapters/binary-outcome-associations.llms.md#def-odds) are tiny. Age 0 is far outside the ages in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). This [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is an extrapolation.

> **NOTE:**
>
> **Theorem 1.2 (The age coefficient is the slope of the log-odds of CHD over age for type B personalities)**
>
> In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(p, a)$, the age [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_A$ is the [slope of](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of CHD over age, among people with type B personalities ($P = 0$). At every age $a$, it is also the [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) for one more year of age:
>
> $$\begin{aligned}
> \beta_A
> &= \frac{\partial \eta(0, a)}{\partial a}
> && \text{(slope)}
> \\
> &= \eta(0, a + 1) - \eta(0, a)
> && \text{(one-year difference)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> *Proof*. [Equation 1.5](#eq-wcgs-intxn-betaA) and [Equation 1.6](#eq-wcgs-betaA-difference), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derive the two equalities.

> **NOTE:**
>
> **Corollary 1.2 (The exponential of the age coefficient is the odds ratio per year of age for type B personalities)** In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) $\text{ϙ}_{\omega}(\Delta a = 1 \mid P = p)$ of [Equation 1.7](#eq-wcgs-or-age), the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the age [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_A$ is this odds ratio for a one-year [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in age, among people with type B personalities ($P = 0$):
>
> $${\operatorname{exp}\mathopen{}\left\{\beta_A\right\}\mathclose{}} = \text{ϙ}_{\omega}(\Delta a = 1 \mid P = 0)
> \tag{1.19}$$

> **NOTE:**
>
> *Proof*. [Theorem 1.2](#thm-wcgs-age-slope) gives $\beta_A$ as a [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds). The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of this difference in log-odds. [Equation 1.8](#eq-wcgs-exp-betaA), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Example 1.2 (The fitted age coefficient matches the change in predicted log-odds from age 50 to 51)**
>
> [Table 1.4](#tbl-wcgs-age-slope) takes the age [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model (`chd_glm_contrasts`) and compares it with the model’s [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) for people of ages 50 and 51 with type B personalities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ages_compared <- c(50, 51)
> > age_points <- data.frame(dibpat = "Type B", age = ages_compared)
> > age_logodds <- predict(chd_glm_contrasts, newdata = age_points)
> > age_risk <- predict(
> >   chd_glm_contrasts,
> >   newdata = age_points,
> >   type = "response"
> > )
> > age_odds <- age_risk / (1 - age_risk)
> > age_logodds_diff <- age_logodds[[2]] - age_logodds[[1]]
> > age_odds_ratio <- age_odds[[2]] / age_odds[[1]]
> > age_est <- coef(chd_glm_contrasts)[["age"]]
> > exp_age_est <- exp(age_est)
> >
> > tibble::tribble(
> >   ~Scale, ~`From the coefficient`, ~`From the predictions`,
> >   "Difference in log-odds", age_est, age_logodds_diff,
> >   "Odds ratio", exp_age_est, age_odds_ratio
> > ) |>
> >   dplyr::mutate(dplyr::across(-Scale, \(value) signif(value, 4))) |>
> >   knitr::kable()
> > ```
> >
> > | Scale                  | From the coefficient | From the predictions |
> > |:-----------------------|---------------------:|---------------------:|
> > | Difference in log-odds |              0.06156 |              0.06156 |
> > | Odds ratio             |              1.06300 |              1.06300 |
> >
> > Table 1.4: The age [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model, and the [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) and [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of CHD between ages 51 and 50 with a type B personality.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) give the same numbers.

> **NOTE:**
>
> **Theorem 1.3 (The personality coefficient is a difference in log-odds of CHD at age 0)**
>
> In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(p, a)$, the personality [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_P$ is the [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) of CHD between type A ($P = 1$) and type B ($P = 0$) personalities at age 0:
>
> $$\beta_P = \eta(1, 0) - \eta(0, 0)
> \tag{1.20}$$

> **NOTE:**
>
> *Proof*. [Equation 1.9](#eq-wcgs-intxn-betaP), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Corollary 1.3 (The exponential of the personality coefficient is the odds ratio of CHD at age 0)** In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega(p, a)$ of [Equation 1.2](#eq-wcgs-odds-pa), the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the personality [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_P$ is the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of CHD that compares type A ($P = 1$) with type B ($P = 0$) personalities at age 0:
>
> $${\operatorname{exp}\mathopen{}\left\{\beta_P\right\}\mathclose{}} = \frac{\omega(1, 0)}{\omega(0, 0)}
> \tag{1.21}$$

> **NOTE:**
>
> *Proof*. [Theorem 1.3](#thm-wcgs-personality) gives $\beta_P$ as a [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds). The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of this difference in log-odds. [Equation 1.10](#eq-wcgs-exp-betaP), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Example 1.3 (The fitted personality coefficient matches a difference in predicted log-odds at age 0)**
>
> [Table 1.5](#tbl-wcgs-personality) takes the personality [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model (`chd_glm_contrasts`) and compares it with the model’s [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) for people of age 0 with each personality type.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > types_compared <- c("Type B", "Type A")
> > personality_points <- data.frame(dibpat = types_compared, age = 0)
> > personality_logodds <- predict(chd_glm_contrasts, newdata = personality_points)
> > personality_risk <- predict(
> >   chd_glm_contrasts,
> >   newdata = personality_points,
> >   type = "response"
> > )
> > personality_odds <- personality_risk / (1 - personality_risk)
> > personality_diff <- personality_logodds[[2]] - personality_logodds[[1]]
> > personality_or <- personality_odds[[2]] / personality_odds[[1]]
> > personality_est <- coef(chd_glm_contrasts)[["dibpatType A"]]
> > exp_personality_est <- exp(personality_est)
> >
> > tibble::tribble(
> >   ~Scale, ~`From the coefficient`, ~`From the predictions`,
> >   "Difference in log-odds", personality_est, personality_diff,
> >   "Odds ratio", exp_personality_est, personality_or
> > ) |>
> >   dplyr::mutate(dplyr::across(-Scale, \(value) signif(value, 4))) |>
> >   knitr::kable()
> > ```
> >
> > | Scale                  | From the coefficient | From the predictions |
> > |:-----------------------|---------------------:|---------------------:|
> > | Difference in log-odds |               0.3044 |               0.3044 |
> > | Odds ratio             |               1.3560 |               1.3560 |
> >
> > Table 1.5: The personality [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model, and the [difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) and [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) of CHD between type A and type B personalities at age 0.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) give the same numbers.

> **NOTE:**
>
> **Theorem 1.4 (The interaction coefficient is a difference between two slopes of the log-odds over age)**
>
> In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\eta(p, a)$, the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{PA}$ is the [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between two [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) $\frac{\partial \eta(p, a)}{\partial a}$ of the [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) over age, type A personalities ($P = 1$) minus type B personalities ($P = 0$):
>
> $$\beta_{PA} = \frac{\partial \eta(1, a)}{\partial a} - \frac{\partial \eta(0, a)}{\partial a}
> \tag{1.22}$$

> **NOTE:**
>
> *Proof*. [Equation 1.12](#eq-wcgs-intxn-betaPA), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Corollary 1.4 (The exponential of the interaction coefficient is a ratio of two odds ratios)** In the [model](../chapters/logistic-regression.llms.md#def-logistic-regression) of [Equation 1.1](#eq-wcgs-model-1), with the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) $\text{ϙ}_{\omega}(\Delta a = 1 \mid P = p)$ of [Equation 1.7](#eq-wcgs-or-age), the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) $\beta_{PA}$ is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of two odds ratios for a one-year [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) in age: the one for type A personalities ($P = 1$) over the one for type B personalities ($P = 0$):
>
> $${\operatorname{exp}\mathopen{}\left\{\beta_{PA}\right\}\mathclose{}} =
> \frac
> {\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 1)}
> {\text{ϙ}_{\omega}(\Delta a = 1 \mid P = 0)}
> \tag{1.23}$$

> **NOTE:**
>
> *Proof*. [Theorem 1.4](#thm-wcgs-interaction) gives $\beta_{PA}$ as a [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between two [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope). The [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) is the [exponential](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of this difference. [Equation 1.15](#eq-wcgs-exp-betaPA), in the solution to [Exercise 1.2](#exr-logistic-coef-interp), derives this equation.

> **NOTE:**
>
> **Example 1.4 (The fitted interaction coefficient matches a difference between two changes in log-odds)**
>
> [Table 1.6](#tbl-wcgs-interaction) takes the [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model (`chd_glm_contrasts`) and compares it with the model’s [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) for people of ages 50 and 51 with each personality type.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > intxn_points <- tibble::tribble(
> >   ~dibpat, ~age,
> >   "Type B", 50,
> >   "Type B", 51,
> >   "Type A", 50,
> >   "Type A", 51
> > )
> > intxn_logodds <- predict(chd_glm_contrasts, newdata = intxn_points)
> > intxn_risk <- predict(
> >   chd_glm_contrasts,
> >   newdata = intxn_points,
> >   type = "response"
> > )
> > intxn_odds <- intxn_risk / (1 - intxn_risk)
> > change_type_b <- intxn_logodds[[2]] - intxn_logodds[[1]]
> > change_type_a <- intxn_logodds[[4]] - intxn_logodds[[3]]
> > change_diff <- change_type_a - change_type_b
> > or_type_b <- intxn_odds[[2]] / intxn_odds[[1]]
> > or_type_a <- intxn_odds[[4]] / intxn_odds[[3]]
> > or_ratio <- or_type_a / or_type_b
> > intxn_est <- coef(chd_glm_contrasts)[["dibpatType A:age"]]
> > exp_intxn_est <- exp(intxn_est)
> >
> > tibble::tribble(
> >   ~Scale, ~`From the coefficient`, ~`From the predictions`,
> >   "Difference between changes in log-odds", intxn_est, change_diff,
> >   "Ratio of odds ratios", exp_intxn_est, or_ratio
> > ) |>
> >   dplyr::mutate(dplyr::across(-Scale, \(value) signif(value, 4))) |>
> >   knitr::kable()
> > ```
> >
> > | Scale | From the coefficient | From the predictions |
> > |:---|---:|---:|
> > | Difference between changes in log-odds | 0.01034 | 0.01034 |
> > | Ratio of odds ratios | 1.01000 | 1.01000 |
> >
> > Table 1.6: The [interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) of the [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) WCGS model, and the matching comparisons of [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) and of [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) of CHD per year of age, type A minus type B or type A over type B.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [predictions](../chapters/Linear-models-overview.llms.md#def-predicted-value) give the same numbers. The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) per year of age is 1.0746 for type A personalities and 1.0635 for type B personalities. The first of these divided by the second is the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of odds ratios in [Table 1.6](#tbl-wcgs-interaction).

See [Section 5.1.1](https://link.springer.com/chapter/10.1007/978-1-4614-1353-0_5#Sec2_5) of Vittinghoff et al. [\[2\]](#ref-vittinghoff2e) for another perspective, also using the `wcgs` data as an example.

### 1.3.4 Interpreting the model parameter estimates

[Table 1.7](#tbl-model-corner-point) shows the fitted model.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(parameters)
> chd_glm_contrasts |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter             | Log-Odds |  SE  |     95% CI     |   z   |    p    |
> |:----------------------|:--------:|:----:|:--------------:|:-----:|:-------:|
> | (Intercept)           |  -5.80   | 0.98 | (-7.73, -3.90) | -5.95 | \< .001 |
> | dibpat (Type A)       |   0.30   | 1.18 | (-2.02, 2.63)  | 0.26  |  0.797  |
> | age                   |   0.06   | 0.02 |  (0.02, 0.10)  | 3.01  |  0.003  |
> | dibpat (Type A) × age |   0.01   | 0.02 | (-0.04, 0.06)  | 0.42  |  0.674  |
>
> Table 1.7: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease (CHD) in the Western Collaborative Group Study (WCGS), with type B personality as the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level).

We can get the corresponding [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) ($\text{e}^{\hat{\beta}}$s) by passing `exponentiate = TRUE` to [`parameters()`](https://easystats.github.io/parameters/reference/model_parameters.html), as in [Table 1.8](#tbl-chd-glm-contrasts-OR).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> chd_glm_contrasts |>
>   parameters(exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter             | Odds Ratio |    SE    |      95% CI      |   z   |    p    |
> |:----------------------|:----------:|:--------:|:----------------:|:-----:|:-------:|
> | (Intercept)           |  3.02e-03  | 2.94e-03 | (4.40e-04, 0.02) | -5.95 | \< .001 |
> | dibpat (Type A)       |    1.36    |   1.61   |  (0.13, 13.88)   | 0.26  |  0.797  |
> | age                   |    1.06    |   0.02   |   (1.02, 1.11)   | 3.01  |  0.003  |
> | dibpat (Type A) × age |    1.01    |   0.02   |   (0.96, 1.06)   | 0.42  |  0.674  |
>
> Table 1.8: Exponentiated [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease (CHD) in the Western Collaborative Group Study (WCGS), with type B personality as the [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level).

### 1.3.5 Stratified parametrization

We could instead use a stratified parametrization, which gives each personality type its own intercept and its own age slope. Its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is:

$$\eta(p, a) \stackrel{\text{def}}{=}
\gamma_B (1 - p) + \gamma_A p + \delta_B (1 - p) a + \delta_A p a
\tag{1.24}$$

In [Equation 1.24](#eq-wcgs-model-strat), $\gamma_B$ and $\gamma_A$ are the stratum-specific [intercept terms](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), and $\delta_B$ and $\delta_A$ are the stratum-specific age slopes.

Show R code

``` downlit
chd_glm_strat <- glm(
  "formula" = chd69 == "Yes" ~ dibpat + dibpat:age - 1,
  "data" = wcgs,
  "family" = binomial(link = "logit")
)
```

[Table 1.9](#tbl-chd-strat) shows the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> chd_glm_strat |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter             | Log-Odds |  SE  |     95% CI     |   z   |    p    |
> |:----------------------|:--------:|:----:|:--------------:|:-----:|:-------:|
> | dibpat (Type B)       |  -5.80   | 0.98 | (-7.73, -3.90) | -5.95 | \< .001 |
> | dibpat (Type A)       |  -5.50   | 0.67 | (-6.83, -4.19) | -8.18 | \< .001 |
> | dibpat (Type B) × age |   0.06   | 0.02 |  (0.02, 0.10)  | 3.01  |  0.003  |
> | dibpat (Type A) × age |   0.07   | 0.01 |  (0.05, 0.10)  | 5.24  | \< .001 |
>
> Table 1.9: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease (CHD) in the Western Collaborative Group Study (WCGS), with a separate [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and age [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for each personality type.

Again, we can get the corresponding [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) ($\text{e}^{\beta}$s) by passing `exponentiate = TRUE` to [`parameters()`](https://easystats.github.io/parameters/reference/model_parameters.html), as in [Table 1.10](#tbl-chd-glm-strat-OR).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> chd_glm_strat |>
>   parameters(exponentiate = TRUE) |>
>   print_md()
> ```
>
> | Parameter             | Odds Ratio |    SE    |      95% CI      |   z   |    p    |
> |:----------------------|:----------:|:--------:|:----------------:|:-----:|:-------:|
> | dibpat (Type B)       |  3.02e-03  | 2.94e-03 | (4.40e-04, 0.02) | -5.95 | \< .001 |
> | dibpat (Type A)       |  4.09e-03  | 2.75e-03 | (1.08e-03, 0.02) | -8.18 | \< .001 |
> | dibpat (Type B) × age |    1.06    |   0.02   |   (1.02, 1.11)   | 3.01  |  0.003  |
> | dibpat (Type A) × age |    1.07    |   0.01   |   (1.05, 1.10)   | 5.24  | \< .001 |
>
> Table 1.10: Exponentiated [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease (CHD) in the Western Collaborative Group Study (WCGS), with a separate [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and age [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) for each personality type.

Compare with [Table 1.7](#tbl-model-corner-point).

> **NOTE:**
>
> **Exercise 1.3** How would you compute the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the stratified parametrization ([Equation 1.24](#eq-wcgs-model-strat)) from the coefficients of the corner-point parametrization ([Equation 1.1](#eq-wcgs-model-1))?

> **NOTE:**
>
> *Solution 1.3*. Model 1 is the corner-point (reference/contrast) parametrization fitted in `chd_glm_contrasts`, with linear predictor ([Equation 1.1](#eq-wcgs-model-1)):
>
> $$\eta(p, a) = \beta_0 + \beta_P p + \beta_A a + \beta_{PA} pa$$
>
> Model 2 is the stratified parametrization fitted in `chd_glm_strat`, with linear predictor [Equation 1.24](#eq-wcgs-model-strat).
>
> The two parametrizations span the same set of linear-predictor functions, so both models have the same fitted linear predictor $\eta(p, a)$. We can therefore recover the model 2 coefficients by equating the two expressions for $\eta(p, a)$ within each personality-type stratum.
>
> **Type B stratum (**$p = 0$):
>
> In model 1 ([Equation 1.1](#eq-wcgs-model-1)):
>
> $$\begin{aligned}
> \eta(0, a)
> &= \beta_0 + \beta_P \cdot 0 + \beta_A a + \beta_{PA} \cdot 0 \cdot a
> && \text{(substitute } p = 0\text{)}
> \\
> &= \beta_0 + 0 + \beta_A a + 0
> && \text{(multiply by 0)}
> \\
> &= \beta_0 + \beta_A a
> && \text{(drop the zero terms)}
> \end{aligned}$$
>
> In model 2 ([Equation 1.24](#eq-wcgs-model-strat)):
>
> $$\begin{aligned}
> \eta(0, a)
> &= \gamma_B (1 - 0) + \gamma_A \cdot 0 + \delta_B (1 - 0) a + \delta_A \cdot 0 \cdot a
> && \text{(substitute } p = 0\text{)}
> \\
> &= \gamma_B \cdot 1 + \gamma_A \cdot 0 + \delta_B \cdot 1 \cdot a + \delta_A \cdot 0 \cdot a
> && \text{(} 1 - 0 = 1 \text{)}
> \\
> &= \gamma_B + 0 + \delta_B a + 0
> && \text{(multiply by 1 and by 0)}
> \\
> &= \gamma_B + \delta_B a
> && \text{(drop the zero terms)}
> \end{aligned}$$
>
> Equating the two expressions for $\eta(0, a)$, for all ages $a$:
>
> $$\gamma_B + \delta_B a = \beta_0 + \beta_A a
> \tag{1.25}$$
>
> Setting $a = 0$ in [Equation 1.25](#eq-wcgs-strat-match-b):
>
> $$\begin{aligned}
> \gamma_B + \delta_B \cdot 0
> &= \beta_0 + \beta_A \cdot 0
> && \text{(substitute } a = 0\text{)}
> \\
> \gamma_B + 0
> &= \beta_0 + 0
> && \text{(multiply by 0)}
> \\
> \gamma_B
> &= \beta_0
> && \text{(drop the zero terms)}
> \end{aligned}$$
>
> Subtracting $\gamma_B = \beta_0$ from both sides of [Equation 1.25](#eq-wcgs-strat-match-b) and then setting $a = 1$:
>
> $$\begin{aligned}
> \delta_B a
> &= \beta_A a
> && \text{(subtract } \gamma_B = \beta_0 \text{ from both sides)}
> \\
> \delta_B \cdot 1
> &= \beta_A \cdot 1
> && \text{(substitute } a = 1\text{)}
> \\
> \delta_B
> &= \beta_A
> && \text{(multiply by 1)}
> \end{aligned}$$
>
> **Type A stratum (**$p = 1$):
>
> In model 1 ([Equation 1.1](#eq-wcgs-model-1)):
>
> $$\begin{aligned}
> \eta(1, a)
> &= \beta_0 + \beta_P \cdot 1 + \beta_A a + \beta_{PA} \cdot 1 \cdot a
> && \text{(substitute } p = 1\text{)}
> \\
> &= \beta_0 + \beta_P + \beta_A a + \beta_{PA} a
> && \text{(multiply by 1)}
> \\
> &= (\beta_0 + \beta_P) + (\beta_A + \beta_{PA}) a
> && \text{(group the constant terms; factor out } a \text{)}
> \end{aligned}$$
>
> In model 2 ([Equation 1.24](#eq-wcgs-model-strat)):
>
> $$\begin{aligned}
> \eta(1, a)
> &= \gamma_B (1 - 1) + \gamma_A \cdot 1 + \delta_B (1 - 1) a + \delta_A \cdot 1 \cdot a
> && \text{(substitute } p = 1\text{)}
> \\
> &= \gamma_B \cdot 0 + \gamma_A \cdot 1 + \delta_B \cdot 0 \cdot a + \delta_A \cdot 1 \cdot a
> && \text{(} 1 - 1 = 0 \text{)}
> \\
> &= 0 + \gamma_A + 0 + \delta_A a
> && \text{(multiply by 0 and by 1)}
> \\
> &= \gamma_A + \delta_A a
> && \text{(drop the zero terms)}
> \end{aligned}$$
>
> Equating the two expressions for $\eta(1, a)$ and applying the same two steps as in the Type B stratum (set $a = 0$; then subtract the intercepts and set $a = 1$):
>
> $$\begin{aligned}
> \gamma_A &= \beta_0 + \beta_P
> \\
> \delta_A &= \beta_A + \beta_{PA}
> \end{aligned}$$
>
> **Summary of the conversion:**
>
> $$\begin{aligned}
> \gamma_B &= \beta_0
> \\
> \gamma_A &= \beta_0 + \beta_P
> \\
> \delta_B &= \beta_A
> \\
> \delta_A &= \beta_A + \beta_{PA}
> \end{aligned}
> \tag{1.26}$$
>
> Solving [Equation 1.26](#eq-wcgs-strat-from-contrast) for the model 1 coefficients inverts the conversion, so either parametrization determines the other:
>
> $$\begin{aligned}
> \beta_0 &= \gamma_B
> && \text{(first equation of the summary)}
> \\
> \beta_P &= \gamma_A - \gamma_B
> && \text{(subtract the first equation from the second)}
> \\
> \beta_A &= \delta_B
> && \text{(third equation)}
> \\
> \beta_{PA} &= \delta_A - \delta_B
> && \text{(subtract the third equation from the fourth)}
> \end{aligned}$$
>
> **Numerical check:** applying [Equation 1.26](#eq-wcgs-strat-from-contrast) to the fitted model 1 coefficients ([Table 1.7](#tbl-model-corner-point)) reproduces the fitted model 2 coefficients ([Table 1.9](#tbl-chd-strat)):
>
> Show R code
>
> ``` downlit
> b <- coef(chd_glm_contrasts)
>
> gamma_delta <- c(
>   "dibpatType B" = unname(b["(Intercept)"]),
>   "dibpatType A" = unname(b["(Intercept)"] + b["dibpatType A"]),
>   "dibpatType B:age" = unname(b["age"]),
>   "dibpatType A:age" = unname(b["age"] + b["dibpatType A:age"])
> )
>
> cbind(
>   "converted from model 1" = gamma_delta,
>   "model 2 (fitted directly)" = coef(chd_glm_strat)[names(gamma_delta)]
> )
> #>                  converted from model 1 model 2 (fitted directly)
> #> dibpatType B                 -5.8032532                -5.8032532
> #> dibpatType A                 -5.4988618                -5.4988618
> #> dibpatType B:age              0.0615634                 0.0615634
> #> dibpatType A:age              0.0719071                 0.0719071
> ```

> **NOTE:**
>
> **Theorem 1.5 (The coefficients of the corner-point and stratified parametrizations determine each other)** Let $\beta_0$, $\beta_P$, $\beta_A$, and $\beta_{PA}$ be the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [corner-point parametrization](../chapters/linear-models-categorical-covariates.llms.md#def-corner-point-parametrization) ([Equation 1.1](#eq-wcgs-model-1)). Let $\gamma_B$ and $\gamma_A$ be the stratum-specific [intercept terms](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), and let $\delta_B$ and $\delta_A$ be the stratum-specific age [slopes](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope), of the stratified parametrization of the same [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) ([Equation 1.24](#eq-wcgs-model-strat)).
>
> Each Type B coefficient of the stratified parametrization is a corner-point coefficient, and each Type A coefficient is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of two corner-point coefficients:
>
> $$\begin{aligned}
> \gamma_B &= \beta_0
> \\
> \gamma_A &= \beta_0 + \beta_P
> \\
> \delta_B &= \beta_A
> \\
> \delta_A &= \beta_A + \beta_{PA}
> \end{aligned}
> \tag{1.27}$$
>
> Equivalently, the corner-point coefficients of personality type and of its [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) with age are the [differences](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) between the Type A and Type B coefficients:
>
> $$\begin{aligned}
> \beta_0 &= \gamma_B
> \\
> \beta_P &= \gamma_A - \gamma_B
> \\
> \beta_A &= \delta_B
> \\
> \beta_{PA} &= \delta_A - \delta_B
> \end{aligned}
> \tag{1.28}$$

> **NOTE:**
>
> *Proof*. This proof is the solution to [Exercise 1.3](#exr-strat-to-contrast), worked in [Solution 1.3](#sol-strat-to-contrast).

> **NOTE:**
>
> **Example 1.5 (Converting the fitted WCGS coefficients)** The code below applies [Theorem 1.5](#thm-wcgs-strat-from-contrast) to the coefficients of the fitted corner-point model (`chd_glm_contrasts`), and compares the result with the coefficients of the model fitted directly with the stratified parametrization (`chd_glm_strat`):
>
> Show R code
>
> ``` downlit
> ex_b <- coef(chd_glm_contrasts)
> ex_converted <- c(
>   "dibpatType B" = unname(ex_b["(Intercept)"]),
>   "dibpatType A" = unname(ex_b["(Intercept)"] + ex_b["dibpatType A"]),
>   "dibpatType B:age" = unname(ex_b["age"]),
>   "dibpatType A:age" = unname(ex_b["age"] + ex_b["dibpatType A:age"])
> )
> ex_direct <- coef(chd_glm_strat)[names(ex_converted)]
> ex_max_gap <- max(abs(ex_converted - ex_direct))
> ```
>
> The largest difference between the converted coefficients and the directly fitted ones is 8.9e-15, which is zero up to numerical error.

# 2 Model comparisons for logistic models

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Diagnostics and Goodness of Fit*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-13.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture5_Diagnostics_Logistic_Regression.pdf)) covers the [deviance goodness-of-fit test](#def-deviance-test) and the [Hosmer-Lemeshow test](#def-hosmer-lemeshow) [\[3\]](#ref-rocke2021epi204).

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Saturated Models and Deviance*](https://www.youtube.com/watch?v=9T0wlKdew6I) explains [saturated models](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model), [null deviance](../chapters/linear-models-fit-and-selection.llms.md#def-null-deviance), and residual deviance [\[4\]](#ref-starmer-statquest).

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Logistic Regression Details Pt 3: R-squared and p-value*](https://www.youtube.com/watch?v=xxFYro8QuXA) explains a likelihood-based pseudo-$R^2$ for [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) and the [likelihood ratio test](#def-lrt) of the fitted model against the intercept-only model [\[4\]](#ref-starmer-statquest).

## 2.1 Deviance test

> **NOTE:**
>
> **Definition 2.1 (Deviance goodness-of-fit test (deviance test))**
>
> Suppose the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have $q$ distinct [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), and our model has $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Let $\ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ be the maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of our model, and let $\ell_{\mathrm{sat}}$ be the maximized log-likelihood of the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model), which has one parameter per covariate pattern. The **deviance goodness-of-fit test**, also called the **deviance test**, uses the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of our model as its [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) [\[5\]](#ref-wikipedia_deviance_statistics):
>
> $$D \stackrel{\text{def}}{=}2{\mathopen{}\left(\ell_{\mathrm{sat}} - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} \tag{2.1}$$
>
> If our model is correct and there are enough data, then $D \ \dot{\sim} \ \chi^2(q - p)$. We compare $D$ to that $\chi^2$ distribution, and a large $D$ suggests that our model is wrong.

> **NOTE:**
>
> *Remark 2.1* (Interpreting the deviance test). A significant [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) for this deviance statistic indicates that there’s some detectable pattern in the data that our model isn’t flexible enough to catch.

> **CAUTION:**
>
> The deviance statistic needs to have a large amount of data **for each covariate pattern** for the $\chi^2$ approximation to hold. A guideline from Dobson and Barnett [\[6, Sec. 7.5, p. 163\]](#ref-dobson4e) is that if there are $q$ distinct covariate patterns $x_1...,x_q$, with $n_1,...,n_q$ observations per pattern, then the expected frequencies $n_k \cdot \pi(x_k)$ should be at least 1 for every pattern $k\in 1:q$.

If you have covariates measured on a continuous scale, you may not be able to use the [deviance tests](#def-deviance-test) to assess goodness of fit.

> **NOTE:**
>
> **Example 2.1 (Deviance test for the WCGS CHD model)** Our CHD model `chd_glm_contrasts` was fit to individual-level observations, but its covariate patterns are just the combinations of personality type (`dibpat`) and whole-year `age`, so we can refit the same model to the grouped data and perform the [deviance test](#def-deviance-test):
>
> Show R code
>
> ``` downlit
> wcgs_gof_grouped <-
>   wcgs |>
>   summarize(
>     .by = c(dibpat, age),
>     n = n(),
>     chd = sum(chd69 == "Yes"),
>     no_chd = sum(chd69 == "No")
>   )
>
> logit_family <- binomial(link = "logit")
> chd_glm_gof_grouped <- glm(
>   "formula" = cbind(chd, no_chd) ~ dibpat * age,
>   "data" = wcgs_gof_grouped,
>   "family" = logit_family
> )
>
> deviance_gof <- deviance(chd_glm_gof_grouped)
> q_gof <- nrow(wcgs_gof_grouped)
> coef_gof <- coef(chd_glm_gof_grouped)
> p_gof <- length(coef_gof)
> pval_deviance_gof <- pchisq(
>   deviance_gof,
>   df = q_gof - p_gof,
>   lower.tail = FALSE
> )
> min_exp_freq <- min(wcgs_gof_grouped$n * fitted(chd_glm_gof_grouped))
> c(deviance = deviance_gof, df = q_gof - p_gof, p_value = pval_deviance_gof)
> #> deviance       df  p_value 
> #>  44.9963  38.0000   0.2023
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_gof_plot <- wcgs_gof_grouped
> > wcgs_gof_plot$observed <- wcgs_gof_plot$chd / wcgs_gof_plot$n
> > wcgs_gof_plot$fitted <- fitted(chd_glm_gof_grouped)
> >
> > ggplot(wcgs_gof_plot) +
> >   aes(x = age) +
> >   geom_point(aes(y = observed, size = n), alpha = 0.5) +
> >   geom_line(aes(y = fitted), color = "#0072B2", linewidth = 0.8) +
> >   facet_wrap(~dibpat) +
> >   labs(
> >     x = "Age (years)",
> >     y = "Risk of coronary heart disease",
> >     size = "Men"
> >   ) +
> >   theme(legend.position = "bottom")
> > ```
> >
> > [![Two panels, one for each personality type, showing the risk of coronary heart disease against age from 39 to 59. Dots of different sizes scatter around a rising curve in each panel. The Type A curve is higher than the Type B curve at every age.](multiple-logistic-regression_files/figure-html/deviance-test-wcgs-plot-1.png)](multiple-logistic-regression_files/figure-html/deviance-test-wcgs-plot-1.png "Figure 2.1: Risk of coronary heart disease in the WCGS data, by age and personality type. Each dot is the observed proportion for one covariate pattern, and the curves are the fitted values of the model.")
> >
> > Figure 2.1: [Risk](https://morrison-lab.github.io/pds/loss-risk.html#def-risk) of coronary heart disease in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), by age and personality type. Each dot is the observed [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) for one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), and the curves are the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) of the model.
>
> [Figure 2.1](#fig-deviance-test-wcgs) compares the grouped data with the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model). The [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) $D$ is large when the dots are far from the curves, and the larger dots matter more.
>
> The smallest expected event frequency across the covariate patterns is $\min_k {\mathopen{}\left\{ n_k \cdot \hat{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k) \right\}\mathclose{}} = 1.74$, which is at least 1, so these grouped data meet the minimum-expected-frequency guideline from Dobson and Barnett [\[6, Sec. 7.5, p. 163\]](#ref-dobson4e) for using the $\chi^2$ approximation.
>
> The grouped data have $q = 42$ distinct covariate patterns, and the model has $p = 4$ parameters, so the deviance statistic $D = 45$ has $q - p = 38$ degrees of freedom. The corresponding [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is $p(\chi^2(38) > 45) = 0.202$, so the deviance test finds no significant evidence of lack of fit for this model.

> **NOTE:**
>
> **Theorem 2.1 (The saturated model for binary outcomes fits each covariate pattern with its observed proportion)**
>
> Suppose that the [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt). The [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) are numbered $k = 1, \ldots, q$. Let $n_k$ be the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with pattern $k$, and let $y_k$ be the number of them with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) 1. The [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) gives pattern $k$ its own [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_k$ of outcome 1. The [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of $\pi_k$ is the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion):
>
> $$\hat{\pi}_{\text{sat}, k} = \frac{y_k}{n_k}
> \tag{2.2}$$

> **NOTE:**
>
> *Proof*. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) adds one part for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern):
>
> $$\ell= \sum_{k=1}^{q} \mathopen{}\left[y_k {\operatorname{log}\mathopen{}\left\{\pi_k\right\}\mathclose{}} + \mathopen{}\left(n_k - y_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \pi_k\right\}\mathclose{}}\right]\mathclose{}
> \tag{2.3}$$
>
> Each [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) appears in one part only, so we can [maximize](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) each part on its own.
>
> - *Some [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are 1 and some are 0.* The [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) part $k$ is
>
>   $$\begin{aligned}
>   \frac{y_k}{\pi_k} - \frac{n_k - y_k}{1 - \pi_k}
>   &= \frac{y_k \mathopen{}\left(1 - \pi_k\right)\mathclose{} - \mathopen{}\left(n_k - y_k\right)\mathclose{} \pi_k}{\pi_k \mathopen{}\left(1 - \pi_k\right)\mathclose{}}
>   \\ &\quad \text{(common denominator)}
>   \\ &= \frac{y_k - n_k \pi_k}{\pi_k \mathopen{}\left(1 - \pi_k\right)\mathclose{}}
>   \\ &\quad \text{(expand and collect)}
>   \end{aligned}
>   \tag{2.4}$$
>
>   It is positive while $\pi_k$ is below $y_k / n_k$, and negative above it. So part $k$ is largest at $y_k / n_k$.
>
> - *No outcome is 1.* Part $k$ is $n_k {\operatorname{log}\mathopen{}\left\{1 - \pi_k\right\}\mathclose{}}$, which is largest at $\pi_k = 0$.
>
> - *Every outcome is 1.* Part $k$ is $n_k {\operatorname{log}\mathopen{}\left\{\pi_k\right\}\mathclose{}}$, which is largest at $\pi_k = 1$.
>
> Each time, the largest value is at $y_k / n_k$.

> **NOTE:**
>
> **Example 2.2 (The saturated model for coronary heart disease in the WCGS)**
>
> [Example 2.1](#exm-deviance-test-wcgs) groups the men by personality type and age. This code fits the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) to the same groups, with one [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) for each group:
>
> Show R code
>
> ``` downlit
> wcgs_saturated_data <- wcgs_gof_grouped |>
>   dplyr::mutate(
>     age_group = factor(age),
>     observed = chd / n
>   )
> chd_glm_saturated <- glm(
>   formula = observed ~ dibpat * age_group,
>   data = wcgs_saturated_data,
>   family = logit_family,
>   weights = n
> )
> wcgs_saturated_data |>
>   dplyr::mutate(fitted = fitted(chd_glm_saturated)) |>
>   dplyr::filter(age %in% 50:52) |>
>   dplyr::arrange(dibpat, age) |>
>   dplyr::select(dibpat, age, n, chd, observed, fitted)
> ```
>
> According to [Theorem 2.1](#thm-saturated-mle), the last two [columns](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) must agree, and they do. [Figure 2.1](#fig-deviance-test-wcgs) shows these [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as dots, one dot for each of the 42 groups.

> **NOTE:**
>
> **Theorem 2.2 (The deviance of a logistic regression model depends only on the observed and fitted counts)**
>
> Suppose that a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) has the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\hat{\pi}_k$ at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$. The patterns are numbered $k = 1, \ldots, q$. Let $n_k$ be the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with pattern $k$, and let $y_k$ be the number of them with outcome 1. The [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) is twice a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the patterns of each [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) [count](https://morrison-lab.github.io/sds/data.html#def-count) times the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of its [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) to the fitted one:
>
> $$D = 2 \sum_{k=1}^{q} \mathopen{}\left[y_k {\operatorname{log}\mathopen{}\left\{\frac{y_k}{n_k \hat{\pi}_k}\right\}\mathclose{}}
> + \mathopen{}\left(n_k - y_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{\frac{n_k - y_k}{n_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}\right\}\mathclose{}}\right]\mathclose{}
> \tag{2.5}$$
>
> A count of 0 adds 0 to the sum.

> **NOTE:**
>
> *Proof*. [Theorem 2.1](#thm-saturated-mle) gives the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) the [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $y_k / n_k$. Its probability of [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) 0 is then $\mathopen{}\left(n_k - y_k\right)\mathclose{} / n_k$. Both models have the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) in [Equation 2.3](#eq-saturated-binary-loglik), at their own fitted probabilities:
>
> $$\begin{aligned}
> D
> &= 2{\mathopen{}\left(\ell_{\mathrm{sat}} - {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(definition of the deviance)}
> \\ &= 2 \sum_{k=1}^{q} \mathopen{}\left[y_k {\operatorname{log}\mathopen{}\left\{\frac{y_k}{n_k}\right\}\mathclose{}} + \mathopen{}\left(n_k - y_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{\frac{n_k - y_k}{n_k}\right\}\mathclose{}}\right]\mathclose{}
> \\ &\qquad - 2 \sum_{k=1}^{q} \mathopen{}\left[y_k {\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}} + \mathopen{}\left(n_k - y_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(log-likelihood of each model)}
> \\ &= 2 \sum_{k=1}^{q} y_k \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{\frac{y_k}{n_k}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{}
> \\ &\qquad + 2 \sum_{k=1}^{q} \mathopen{}\left(n_k - y_k\right)\mathclose{} \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{\frac{n_k - y_k}{n_k}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: the count is one factor of each term, not the whole term -->
> \\ &\quad \text{(collect the terms with each count)}
> \\ &= 2 \sum_{k=1}^{q} \mathopen{}\left[y_k {\operatorname{log}\mathopen{}\left\{\frac{y_k}{n_k \hat{\pi}_k}\right\}\mathclose{}}
> + \mathopen{}\left(n_k - y_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{\frac{n_k - y_k}{n_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(a difference of logs is the log of the ratio)}
> \end{aligned}
> \tag{2.6}$$

> **NOTE:**
>
> **Example 2.3 (One group of men gives the largest part of the WCGS model’s deviance)** This code finds each group’s part of the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) in [Example 2.1](#exm-deviance-test-wcgs), with [Equation 2.5](#eq-saturated-deviance):
>
> Show R code
>
> ``` downlit
> count_part <- function(observed, fitted) {
>   dplyr::if_else(
>     observed == 0,
>     true = 0,
>     false = observed * log(observed / fitted)
>   )
> }
> deviance_parts <- wcgs_gof_grouped |>
>   dplyr::mutate(
>     fitted_chd = n * fitted(chd_glm_gof_grouped),
>     chd_part = count_part(chd, fitted_chd),
>     no_chd_part = count_part(no_chd, n - fitted_chd),
>     part = 2 * (chd_part + no_chd_part)
>   )
> deviance_by_hand <- sum(deviance_parts$part)
> c(
>   by_hand = deviance_by_hand,
>   from_glm = deviance_gof
> )
> #>  by_hand from_glm 
> #>  44.9963  44.9963
> ```
>
> [Figure 2.2](#fig-saturated-deviance-wcgs) shows the parts.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > age_label <- "Age (years)"
> > part_label <- "Part of the deviance"
> > ggplot(deviance_parts) +
> >   aes(
> >     x = age,
> >     y = part
> >   ) +
> >   geom_col(fill = "#0072B2") +
> >   facet_wrap("dibpat") +
> >   labs(
> >     x = age_label,
> >     y = part_label
> >   )
> > ```
> >
> > [![Two panels of bars, one panel for each personality type, showing each group's part of the deviance against age from 39 to 59. The bars do not follow a pattern with age. The highest bar is for the Type A men aged 49, at about 7.0.](multiple-logistic-regression_files/figure-html/saturated-deviance-wcgs-plot-1.png)](multiple-logistic-regression_files/figure-html/saturated-deviance-wcgs-plot-1.png "Figure 2.2: The part of the deviance that comes from each group of men in the WCGS data, by age and personality type.")
> >
> > Figure 2.2: The part of the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) that comes from each group of men in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), by age and personality type.
>
> The largest part comes from the Type A men aged 49. The [fitted](../chapters/Linear-models-overview.llms.md#def-fitted-value) number with coronary heart disease among these 67 men is 8.2, and the [observed](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) number is 16. That one group gives 7.0 of the 45, or 15%.

The [deviance test](#def-deviance-test) needs grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). According to [Theorem 2.3](#thm-ungrouped-deviance-fitted), the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of ungrouped data cannot replace the grouped one.

> **NOTE:**
>
> **Theorem 2.3 (The deviance of ungrouped binary data is determined by the fitted probabilities)** Suppose that a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for $n$ [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) $y_1, \ldots, y_{n}$ has the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. For [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, let $\hat{\pi}_i$ be the [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value), which [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\Pr\mathopen{}\left(Y_i = 1\right)\mathclose{}}$.
>
> The [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) against the [subject-specific saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-subject-specific-saturated-model) is a [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) of the fitted values alone:
>
> $$-2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> = -2 \sum_{i=1}^n\mathopen{}\left[\hat{\pi}_i {\operatorname{log}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}} + \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_i\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability or an outcome, not a deviation -->
> \tag{2.7}$$

> **NOTE:**
>
> *Proof*. According to [Theorem: The deviance of ungrouped binary data is minus twice the log-likelihood](../chapters/linear-models-fit-and-selection.llms.md#thm-ungrouped-binary-deviance), this [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) is $-2{\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}$. Let $\hat{\varepsilon}_i$ be the [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$, which is its [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_i$ minus its [fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\pi}_i$. Substitute $y_i = \hat{\pi}_i + \hat{\varepsilon}_i$ into the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik):
>
> $$\begin{aligned}
> {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}}
> &= \sum_{i=1}^n\mathopen{}\left[y_i {\operatorname{log}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}} + \mathopen{}\left(1 - y_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_i\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability or an outcome, not a deviation -->
> \\ &\quad \text{(add the log-likelihoods of the observations)}
> \\
> &= \sum_{i=1}^n\mathopen{}\left[\mathopen{}\left(\hat{\pi}_i + \hat{\varepsilon}_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}} + \mathopen{}\left(1 - \hat{\pi}_i - \hat{\varepsilon}_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_i\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability or an outcome, not a deviation -->
> \\ &\quad \text{(substitute for } y_i \text{)}
> \\
> &= \sum_{i=1}^n\mathopen{}\left[\hat{\pi}_i {\operatorname{log}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}} + \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_i\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability or an outcome, not a deviation -->
> + \sum_{i=1}^n\hat{\varepsilon}_i \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_i\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(collect the terms with } \hat{\varepsilon}_i \text{)}
> \\
> &= \sum_{i=1}^n\mathopen{}\left[\hat{\pi}_i {\operatorname{log}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}} + \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_i\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability or an outcome, not a deviation -->
> + \sum_{i=1}^n\hat{\varepsilon}_i {\operatorname{logit}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}}
> \\ &\quad \text{(definition of the logit function)}
> \end{aligned}
> \tag{2.8}$$
>
> The last [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is 0. To see why, let $x_{ij}$ be the value of [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) $j$ for observation $i$, with $x_{i0} = 1$ for the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term). The model says that ${\operatorname{logit}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}}$ is the [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\sum_{j=0}^p x_{ij} \hat{\beta}_{j}$ of the covariates:
>
> $$\begin{aligned}
> \sum_{i=1}^n\hat{\varepsilon}_i {\operatorname{logit}\mathopen{}\left\{\hat{\pi}_i\right\}\mathclose{}}
> &= \sum_{i=1}^n\hat{\varepsilon}_i \sum_{j=0}^p x_{ij} \hat{\beta}_{j}
> && \text{(logistic regression model)}
> \\
> &= \sum_{j=0}^p \hat{\beta}_{j} \sum_{i=1}^nx_{ij} \hat{\varepsilon}_i
> && \text{(reorder the sums)}
> \\
> &= \sum_{j=0}^p \hat{\beta}_{j} \cdot 0
> && \text{(score equations)}
> \\
> &= 0
> && \text{(add)}
> \end{aligned}
> \tag{2.9}$$
>
> The third row uses [Theorem: At the maximum likelihood estimate, the residuals times each covariate sum to zero](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-equations). So only the first sum in the last row of [Equation 2.8](#eq-ungrouped-loglik-split) is left, and $-2$ times that sum is the right side of [Equation 2.7](#eq-ungrouped-deviance-fitted).

> **NOTE:**
>
> **Example 2.4 (A model that fits badly has an unremarkable ungrouped deviance)**
>
> We fit two [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The first model has only an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term), so it gives every man the same [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability). The second model is the model of [Example 2.1](#exm-deviance-test-wcgs), with personality type, age, and their [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction). We fit each model to the grouped data and to the individual men:
>
> Show R code
>
> ``` downlit
> chd_null_each <- glm(chd69 == "Yes" ~ 1, family = "binomial", data = wcgs)
> chd_null_grouped <- glm(
>   cbind(chd, no_chd) ~ 1,
>   family = "binomial",
>   data = wcgs_gof_grouped
> )
> stopifnot(chd_null_each$converged, chd_null_grouped$converged)
> stopifnot(chd_glm_contrasts$converged, chd_glm_gof_grouped$converged)
>
> deviance_from_fitted <- function(model) {
>   p <- fitted(model)
>   terms <- p * log(p) + (1 - p) * log(1 - p)
>   -2 * sum(terms)
> }
> null_from_fitted <- deviance_from_fitted(chd_null_each)
> full_from_fitted <- deviance_from_fitted(chd_glm_contrasts)
> stopifnot(abs(null_from_fitted - chd_null_each$deviance) < 1e-6)
> stopifnot(abs(full_from_fitted - chd_glm_contrasts$deviance) < 1e-6)
> c(intercept_only = null_from_fitted, interaction = full_from_fitted)
> #> intercept_only    interaction 
> #>        1781.24        1703.98
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > tail_prob <- function(model) {
> >   pchisq(model$deviance, df = model$df.residual, lower.tail = FALSE)
> > }
> > null_p <- tail_prob(chd_null_grouped)
> > stopifnot(null_p < 0.001)
> >
> > deviance_fits <- tibble::tribble(
> >   ~model, ~data, ~fit,
> >   "Intercept only", "Grouped", chd_null_grouped,
> >   "Intercept only", "Ungrouped", chd_null_each,
> >   "Personality, age, and interaction", "Grouped", chd_glm_gof_grouped,
> >   "Personality, age, and interaction", "Ungrouped", chd_glm_contrasts
> > )
> > deviance_columns <- c(
> >   "Model", "Data", "Deviance", "Residual df", "Tail probability"
> > )
> > deviance_fits |>
> >   dplyr::mutate(
> >     deviance = purrr::map_dbl(fit, "deviance"),
> >     df = purrr::map_dbl(fit, "df.residual"),
> >     tail = purrr::map_dbl(fit, tail_prob),
> >     tail = format.pval(tail, digits = 2, eps = 0.001)
> >   ) |>
> >   dplyr::select(-fit) |>
> >   knitr::kable(
> >     digits = 1,
> >     col.names = deviance_columns
> >   )
> > ```
> >
> > | Model | Data | Deviance | Residual df | Tail probability |
> > |:---|:---|---:|---:|:---|
> > | Intercept only | Grouped | 122.3 | 41 | \<0.001 |
> > | Intercept only | Ungrouped | 1781.2 | 3153 | 1.0 |
> > | Personality, age, and interaction | Grouped | 45.0 | 38 | 0.2 |
> > | Personality, age, and interaction | Ungrouped | 1704.0 | 3150 | 1.0 |
> >
> > Table 2.1: [Deviances](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of two [logistic regression models](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with the upper tail [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) of the $\chi^2$ distribution with the [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) (df). The grouped data have one deviance term for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The ungrouped data have one for each man.
>
> The two printed numbers come from the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) alone. They equal the ungrouped [deviances](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) in [Table 2.1](#tbl-ungrouped-deviance-fitted), as [Theorem 2.3](#thm-ungrouped-deviance-fitted) says.
>
> The grouped deviance shows that the intercept-only model fits badly. Its [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is less than 0.001. The ungrouped deviance of the same model is smaller than its [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist), and the $\chi^2$ tail [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) is close to 1 for both models. An ungrouped deviance therefore cannot show that a model fits badly. Dunn and Smyth [\[7, p. 354\]](#ref-dunn2018generalized) give the same reason: for binary data, the [residual deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) is “determined entirely by the fitted values”.

## 2.2 Hosmer-Lemeshow test

If our covariate patterns produce groups that are too small, a reasonable solution is to make bigger groups by merging some of the covariate-pattern groups together.

> **NOTE:**
>
> **Definition 2.2 (Hosmer-Lemeshow statistic)**
>
> Hosmer and Lemeshow [\[8\]](#ref-hosmer1980goodness) proposed that we group the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) by their [predicted probabilities](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) according to the model of interest. Typically, we make about $g = 10$ groups of approximately equal size [\[6, Sec. 7.5, pp. 163–164\]](#ref-dobson4e). For each group $c$, let:
>
> - $n_c$ be the number of observations
> - $s_c$ be the observed [number of events](https://morrison-lab.github.io/sds/data.html#def-count), so that $n_c - s_c$ is the observed number of non-events
> - $\hat{s}_c$ be the [expected](https://morrison-lab.github.io/pds/expectation.html#def-expectation) number of events, which is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\pi}_i$ for the observations in the group, so that $n_c - \hat{s}_c$ is the expected number of non-events
>
> The **Hosmer-Lemeshow statistic** compares the observed and expected numbers of both the events and the non-events [\[9\]](#ref-wiktionary_statistic):
>
> $$X^2 \stackrel{\text{def}}{=}\sum_{c=1}^{g} \mathopen{}\left[\frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{\hat{s}_c} + \frac{\mathopen{}\left[\mathopen{}\left(n_c - s_c\right)\mathclose{} - \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}\right]\mathclose{}^2}{n_c - \hat{s}_c}\right]\mathclose{} \tag{2.10}$$
>
> In Dobson and Barnett [\[6, Sec. 7.8, p. 169\]](#ref-dobson4e), the observed frequencies are $o$ and the expected frequencies are $e$.

> **NOTE:**
>
> **Definition 2.3 (Hosmer-Lemeshow test)** If each group has enough [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in it, the [Hosmer-Lemeshow statistic](#def-hosmer-lemeshow-stat) approximately follows a $\chi^2$ distribution. Simulations found that it has approximately $g-2$ degrees of freedom [\[6, Sec. 7.5, p. 164\]](#ref-dobson4e). The **Hosmer-Lemeshow test** compares the [statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) to that distribution, using a [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) $V$ that has it [\[10\]](#ref-wikipedia_hosmer-lemeshow_test). The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is:
>
> $$\text{p-value} \stackrel{\text{def}}{=}{\Pr\mathopen{}\left(V\ge X^2\right)\mathclose{}} \tag{2.11}$$
>
> A small p-value indicates a lack of fit.

> **NOTE:**
>
> *Remark 2.2* (Leaving out the non-events makes the statistic too small).
>
> In each group of the [Hosmer-Lemeshow statistic](#def-hosmer-lemeshow-stat), the events and the non-events miss their expected numbers by the same amount, in opposite directions:
>
> $$\begin{aligned}
> \mathopen{}\left(n_c - s_c\right)\mathclose{} - \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}
> &= n_c - s_c - n_c + \hat{s}_c
> && \text{(distribute)}
> \\ &= -s_c + \hat{s}_c
> && \text{(} n_c - n_c = 0 \text{)}
> \\ &= -{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}
> && \text{(factor out } -1 \text{)}
> \end{aligned}
> \tag{2.12}$$
>
> So we can combine the two terms for group $c$ in [Equation 2.10](#eq-hosmer-lemeshow):
>
> $$\begin{aligned}
> &\frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{\hat{s}_c} + \frac{\mathopen{}\left[\mathopen{}\left(n_c - s_c\right)\mathclose{} - \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}\right]\mathclose{}^2}{n_c - \hat{s}_c}
> \\ &= \frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{\hat{s}_c} + \frac{\mathopen{}\left[-{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}\right]\mathclose{}^2}{n_c - \hat{s}_c}
> && \text{(substitute)}
> \\ &= \frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{\hat{s}_c} + \frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{n_c - \hat{s}_c}
> && \text{(square of a negative)}
> \\ &= {\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2 \mathopen{}\left(\frac{1}{\hat{s}_c} + \frac{1}{n_c - \hat{s}_c}\right)\mathclose{}
> && \text{(factor)}
> \\ &= {\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2 \mathopen{}\left(\frac{n_c - \hat{s}_c}{\hat{s}_c \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}} + \frac{\hat{s}_c}{\hat{s}_c \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}}\right)\mathclose{}
> && \text{(common denominator)}
> \\ &= {\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2 \cdot\frac{n_c - \hat{s}_c + \hat{s}_c}{\hat{s}_c \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}}
> && \text{(add the fractions)}
> \\ &= {\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2 \cdot\frac{n_c}{\hat{s}_c \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{}}
> && \text{(} -\hat{s}_c + \hat{s}_c = 0 \text{)}
> \\ &= \frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{\hat{s}_c \mathopen{}\left(n_c - \hat{s}_c\right)\mathclose{} / n_c}
> && \text{(divide top and bottom by } n_c \text{)}
> \\ &= \frac{{\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2}{\hat{s}_c \mathopen{}\left(1 - \hat{s}_c / n_c\right)\mathclose{}}
> && \text{(divide each term by } n_c \text{)}
> \end{aligned}
> \tag{2.13}$$
>
> Some books and software give the [statistic](#def-hosmer-lemeshow-stat) with this single term per group. The [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) is smaller than $\hat{s}_c$, so adding up ${\mathopen{}\left(s_c - \hat{s}_c\right)\mathclose{}}^2 / \hat{s}_c$ without the non-events gives a smaller number than the statistic unless $s_c = \hat{s}_c$ in every group.

> **NOTE:**
>
> **Example 2.5 (Hosmer-Lemeshow test for the WCGS CHD model)** To run a [Hosmer-Lemeshow test](#def-hosmer-lemeshow) of our CHD model, we have to choose how to group the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) by their [predicted probabilities](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability):
>
> Show R code
>
> ``` downlit
> wcgs_hl <-
>   wcgs |>
>   mutate(
>     event = chd69 == "Yes",
>     pred_prob = fitted(chd_glm_contrasts)
>   )
> pred_prob_summary <-
>   wcgs_hl |>
>   summarize(
>     participants = n(),
>     distinct_pred_probs = n_distinct(pred_prob),
>     max_pred_prob = max(pred_prob)
>   )
> pred_prob_summary
> ```
>
> Show R code
>
> ``` downlit
> n_patterns <- pred_prob_summary$distinct_pred_probs
> max_pred_pct <- 100 * pred_prob_summary$max_pred_prob
> n_equal_width <- ceiling(max_pred_pct / 10)
> ```
>
> We could cut the predicted probabilities at 10%, 20%, and so on, but no participant has a predicted probability above $23\%$, so that grouping would leave only $3$ groups. Instead, we use ten groups, cut at the [deciles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) of the predicted probabilities. Ten groups are the usual choice, and the deciles make their sizes as equal as possible. The sizes still differ, because the participants share only $42$ distinct predicted probabilities.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > count_hl_groups <- function(data, breaks) {
> >   data |>
> >     mutate(
> >       group = cut(pred_prob, breaks = breaks, include.lowest = TRUE)
> >     ) |>
> >     summarize(
> >       .by = group,
> >       n = n(),
> >       events_obs = sum(event),
> >       events_exp = sum(pred_prob)
> >     ) |>
> >     mutate(
> >       nonevents_obs = n - events_obs,
> >       nonevents_exp = n - events_exp,
> >       contribution = (events_obs - events_exp)^2 / events_exp +
> >         (nonevents_obs - nonevents_exp)^2 / nonevents_exp
> >     ) |>
> >     arrange(group)
> > }
> >
> > decile_probs <- seq(0, 1, by = 0.1)
> > decile_breaks <- quantile(wcgs_hl$pred_prob, probs = decile_probs)
> > hl_table <- count_hl_groups(wcgs_hl, breaks = decile_breaks)
> >
> > hl_table |>
> >   select(
> >     group, n, events_obs, events_exp,
> >     nonevents_obs, nonevents_exp, contribution
> >   ) |>
> >   knitr::kable(
> >     digits = c(0, 0, 0, 1, 0, 1, 2),
> >     col.names = c(
> >       "Predicted probability", "Participants",
> >       "Events observed", "Events expected",
> >       "Non-events observed", "Non-events expected",
> >       "Term in the statistic"
> >     )
> >   )
> > ```
> >
> > | Predicted probability | Participants | Events observed | Events expected | Non-events observed | Non-events expected | Term in the statistic |
> > |:---|---:|---:|---:|---:|---:|---:|
> > | \[0.0322,0.0363\] | 407 | 16 | 13.9 | 391 | 393.1 | 0.33 |
> > | (0.0363,0.0409\] | 239 | 7 | 9.5 | 232 | 229.5 | 0.68 |
> > | (0.0409,0.0487\] | 310 | 14 | 14.1 | 296 | 295.9 | 0.00 |
> > | (0.0487,0.0633\] | 413 | 27 | 24.1 | 386 | 388.9 | 0.37 |
> > | (0.0633,0.069\] | 237 | 17 | 16.0 | 220 | 221.0 | 0.07 |
> > | (0.069,0.0774\] | 306 | 20 | 23.0 | 286 | 283.0 | 0.41 |
> > | (0.0774,0.0942\] | 371 | 27 | 32.6 | 344 | 338.4 | 1.04 |
> > | (0.0942,0.114\] | 282 | 30 | 29.9 | 252 | 252.1 | 0.00 |
> > | (0.114,0.147\] | 275 | 48 | 36.8 | 227 | 238.2 | 3.93 |
> > | (0.147,0.222\] | 314 | 51 | 57.2 | 263 | 256.8 | 0.82 |
> >
> > Table 2.2: Observed and expected CHD events and non-events in the WCGS study, by decile of [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability)
>
> Show R code
>
> ``` downlit
> hl_g <- nrow(hl_table)
> hl_x2 <- sum(hl_table$contribution)
> hl_pval <- pchisq(hl_x2, df = hl_g - 2, lower.tail = FALSE)
> hl_events_only <-
>   sum((hl_table$events_obs - hl_table$events_exp)^2 / hl_table$events_exp)
> c("statistic" = hl_x2, "p-value" = hl_pval)
> #> statistic   p-value 
> #>  7.642395  0.469158
> ```
>
> Adding up the last set of values in [Table 2.2](#tbl-hosmer-lemeshow-wcgs) gives $X^2 = 7.64$. With $g = 10$ groups, we compare it to a $\chi^2(8)$ [distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist), and the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is $p(\chi^2(8) > 7.64) = 0.47$, so we find no [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) lack of fit. The events alone would add up to only $6.78$.
>
> The `performance_hosmer()` function from the [{performance}](https://easystats.github.io/performance/) package does the same calculation.
>
> [Figure 2.3](#fig-hosmer-lemeshow-wcgs) compares the observed and expected events graphically.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > hl_table |>
> >   ggplot(aes(x = group)) +
> >   geom_line(aes(y = events_exp, group = "Expected", col = "Expected")) +
> >   geom_point(aes(y = events_exp, size = n, col = "Expected")) +
> >   geom_line(aes(y = events_obs, group = "Observed", col = "Observed")) +
> >   geom_point(aes(y = events_obs, size = n, col = "Observed")) +
> >   scale_size(range = c(1, 4)) +
> >   labs(
> >     x = "Predicted probability",
> >     y = "Number of CHD events",
> >     col = "Count",
> >     size = "Group size"
> >   ) +
> >   theme(axis.text.x = element_text(angle = 45, hjust = 1))
> > ```
> >
> > [![Line chart of the number of CHD events in ten groups ordered by predicted probability. The observed and expected counts both rise from about 15 events in the lowest group to over 50 in the highest. The two lines stay close, except in the ninth group, where 48 events were observed and about 37 were expected.](multiple-logistic-regression_files/figure-html/hosmer-lemeshow-plot-1.png)](multiple-logistic-regression_files/figure-html/hosmer-lemeshow-plot-1.png "Figure 2.3: Observed and expected numbers of CHD events in the WCGS study,  by decile of predicted probability")
> >
> > Figure 2.3: Observed and expected numbers of CHD events in the WCGS study, by decile of [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability)

> **NOTE:**
>
> *Remark 2.3* (Limitations of the Hosmer-Lemeshow test). Vittinghoff et al. [\[2, Sec. 5.4.3.2, p. 178\]](#ref-vittinghoff2e) list several limitations of the [Hosmer-Lemeshow test](#def-hosmer-lemeshow):
>
> - **Low [power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power)**: it often misses a misspecified model, so a large [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) does not show that the model fits well.
> - **Dependence on the grouping**: changing the number of groups $g$, or the values that separate them, can change the [statistic](#def-hosmer-lemeshow-stat) and its p-value for the same [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model). An analyst could pick the grouping that gives the most favorable p-value, so ten groups are generally recommended.
> - **Small discrepancies in large studies**: with enough participants, a small p-value can come from a lack of fit too small to matter.
>
> They recommend it only as a crude screen, alongside an examination of [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) and influential [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). Hosmer et al. [\[11\]](#ref-hosmer1997comparison) compare the [Hosmer-Lemeshow test](#def-hosmer-lemeshow) with several alternatives.

> **NOTE:**
>
> **Example 2.6 (Changing the number of groups for the WCGS CHD model)**
>
> To see how much the grouping matters, we repeat the [Hosmer-Lemeshow test](#def-hosmer-lemeshow) for our CHD model with 5, 8, 10, and 20 groups. These numbers of groups are arbitrary choices on both sides of the usual ten. Each time, we cut at evenly spaced [quantiles](https://morrison-lab.github.io/sds/nonparametric-models.html#def-sample-quantile) of the [predicted probabilities](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability), so that the groups are about equal in size. [Table 2.3](#tbl-hosmer-lemeshow-groups) compares the four tests.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > test_hl <- function(g) {
> >   probs <- seq(0, 1, length.out = g + 1)
> >   breaks <- quantile(wcgs_hl$pred_prob, probs = probs)
> >   groups <- count_hl_groups(wcgs_hl, breaks = breaks)
> >   x2 <- sum(groups$contribution)
> >   tibble(
> >     g = g,
> >     x2 = x2,
> >     df = g - 2,
> >     p_value = pchisq(x2, df = g - 2, lower.tail = FALSE)
> >   )
> > }
> >
> > hl_by_g <- purrr::map(c(5, 8, 10, 20), test_hl)
> > hl_by_g_table <- bind_rows(hl_by_g)
> >
> > hl_by_g_table |>
> >   knitr::kable(
> >     digits = c(0, 2, 0, 2),
> >     col.names = c("Groups", "Statistic", "Degrees of freedom", "p-value")
> >   )
> > ```
> >
> > | Groups | Statistic | Degrees of freedom | p-value |
> > |-------:|----------:|-------------------:|--------:|
> > |      5 |      1.16 |                  3 |    0.76 |
> > |      8 |      8.42 |                  6 |    0.21 |
> > |     10 |      7.64 |                  8 |    0.47 |
> > |     20 |     18.16 |                 18 |    0.45 |
> >
> > Table 2.3: [Hosmer-Lemeshow tests](#def-hosmer-lemeshow) of the WCGS CHD model with different numbers of groups
>
> All four use the same model and the same participants, but the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) changes from $0.21$ to $0.76$.

## 2.3 Comparing models

The deviance test ([Definition 2.1](#def-deviance-test)) and the Hosmer-Lemeshow test ([Definition 2.3](#def-hosmer-lemeshow)) assess the fit of a single model in absolute terms. To choose between two competing models, we can instead compare their fits against each other, using criteria that trade off fit against complexity:

- the [Akaike information criterion (AIC)](https://morrison-lab.github.io/sds/model-validation.html#def-aic) [\[12\]](#ref-akaike1974new):

  $$\text{AIC} = -2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + 2 p^{*} \tag{2.14}$$

- the [Bayesian information criterion (BIC)](https://morrison-lab.github.io/sds/model-validation.html#def-bic) [\[13\]](#ref-schwarz1978estimating):

  $$\text{BIC} = -2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} \tag{2.15}$$

Here ${\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}}$ is the [maximized](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), $p^{*}$ is the number of [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter), and $n$ is the [number of observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). A smaller value of either criterion is better.

The next comparison needs two models of a particular kind.

> **NOTE:**
>
> **Definition 2.4 (Nested regression models)**
>
> Two [regression models](../chapters/Intro-to-GLMs.llms.md#def-regression-model) for the same [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) are **nested** if constraining the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of one of them turns it into the other [\[14\]](#ref-wikipedia_statistical_model). The constrained one is the [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model), and it is nested in the other one, the [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model), as for [nested linear models](../chapters/linear-models-fit-and-selection.llms.md#def-nested-lm).

> **NOTE:**
>
> **Example 2.7 (Nested and non-nested models of coronary heart disease)**
>
> The model in [Equation 1.1](#eq-wcgs-model-1) has this [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for personality type $p$ and age $a$:
>
> $$\eta(p, a) = \beta_0 + \beta_P p + \beta_A a + \beta_{PA} pa \tag{2.16}$$
>
> Setting $\beta_{PA} = 0$ removes the [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction):
>
> $$\eta(p, a) = \beta_0 + \beta_P p + \beta_A a \tag{2.17}$$
>
> So the model in [Equation 2.17](#eq-nested-wcgs-reduced) is [nested](#def-nested-regression) in the model in [Equation 2.16](#eq-nested-wcgs-full).
>
> Now replace age with height $h$:
>
> $$\eta(p, h) = \beta_0 + \beta_P p + \beta_H h \tag{2.18}$$
>
> The models in [Equation 2.17](#eq-nested-wcgs-reduced) and [Equation 2.18](#eq-nested-wcgs-height) are not nested. A constraint on the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of a model never adds a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) to it. Each of these models has a predictor that the other one lacks, so no constraint on either model gives the other.

A larger maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is not, by itself, evidence that one model is better than another: adding parameters to a model can never decrease its maximized log-likelihood, so the more complex of two nested models always fits at least as well. For [nested models](#def-nested-regression), the [likelihood ratio test](#def-lrt) accounts for this complexity difference by testing whether the improvement in fit is larger than chance alone would produce:

> **NOTE:**
>
> **Definition 2.5 (Likelihood ratio test statistic)**
>
> Suppose a [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) with $p_{\text{red}}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is [nested](#def-nested-regression) in a [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) with $p_{\text{full}} > p_{\text{red}}$ coefficients. Let $\hat{\theta}_{\text{full}}$ and $\hat{\theta}_{\text{red}}$ be the [maximum likelihood estimates](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) of the full and reduced models, respectively. The **likelihood ratio test statistic** is twice the gap between the two maximized [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) [\[15\]](#ref-wikipedia_likelihood_ratio_test):
>
> $$\Lambda\stackrel{\text{def}}{=}2{\mathopen{}\left(\ell_{\text{full}}(\hat{\theta}_{\text{full}}) - \ell_{\text{red}}(\hat{\theta}_{\text{red}})\right)\mathclose{}} \tag{2.19}$$

> **NOTE:**
>
> **Definition 2.6 (Likelihood ratio test (LRT))**
>
> The **likelihood ratio test (LRT)** checks the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that the [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) is adequate [\[15\]](#ref-wikipedia_likelihood_ratio_test). Under that hypothesis, the [likelihood ratio test statistic](#def-lrt-statistic) satisfies $\Lambda\ \dot{\sim} \ \chi^2(p_{\text{full}} - p_{\text{red}})$ by [Wilks’ theorem](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks). It rejects the reduced model when $\Lambda$ is large relative to that $\chi^2$ distribution.

See also [the likelihood ratio test for linear models](../chapters/linear-models-fit-and-selection.llms.md#sec-linreg-LRT).

> **NOTE:**
>
> **Example 2.8 (Testing the WCGS interaction term with a likelihood ratio test)** Our CHD model `chd_glm_contrasts` includes a `dibpat:age` [interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term). Does that interaction term improve the fit enough to justify its extra parameter? Let’s fit the nested model without the interaction term and compare the two models with a [likelihood ratio test](#def-lrt).
>
> Show R code
>
> ``` downlit
> logit_family <- binomial(link = "logit")
> chd_glm_additive <-
>   wcgs |>
>   glm(
>     "data" = _,
>     "formula" = chd69 == "Yes" ~ dibpat + age,
>     "family" = logit_family
>   )
>
> lrt_chd <- anova(
>   chd_glm_additive,
>   chd_glm_contrasts,
>   test = "LRT"
> )
> lrt_chd
> ```
>
> Show R code
>
> ``` downlit
>
> llik_full_chd <- logLik(chd_glm_contrasts) |> as.numeric()
> llik_red_chd <- logLik(chd_glm_additive) |> as.numeric()
> lambda_chd <- lrt_chd$Deviance[2]
> df_chd <- lrt_chd$Df[2]
> pval_lrt_chd <- lrt_chd$`Pr(>Chi)`[2]
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > lrt_grid <- wcgs |>
> >   distinct(dibpat, age)
> >
> > add_risk <- function(fit, name) {
> >   lrt_grid$risk <- predict(fit, newdata = lrt_grid, type = "response")
> >   lrt_grid$model <- name
> >   lrt_grid
> > }
> >
> > risk_full <- add_risk(chd_glm_contrasts, "Full (with interaction)")
> > risk_reduced <- add_risk(chd_glm_additive, "Reduced (no interaction)")
> > risk_both <- bind_rows(risk_full, risk_reduced)
> > type_colors <- c("#0072B2", "#D55E00")
> >
> > ggplot(risk_both) +
> >   aes(x = age, y = risk, color = dibpat, linetype = model) +
> >   geom_line(linewidth = 0.8) +
> >   scale_color_manual(values = type_colors) +
> >   labs(
> >     x = "Age (years)",
> >     y = "Predicted risk",
> >     color = "Personality",
> >     linetype = "Model"
> >   ) +
> >   theme(legend.position = "bottom", legend.box = "vertical")
> > ```
> >
> > [![Predicted risk of coronary heart disease against age from 39 to 59, with a solid and a dashed curve for each personality type. All four curves rise with age, and the Type A pair is higher than the Type B pair. Within each pair, the solid and dashed curves stay close together.](multiple-logistic-regression_files/figure-html/lrt-wcgs-plot-1.png)](multiple-logistic-regression_files/figure-html/lrt-wcgs-plot-1.png "Figure 2.4: Risk of coronary heart disease by age and personality type in the WCGS data, predicted by the full model and the reduced model.")
> >
> > Figure 2.4: [Risk](https://morrison-lab.github.io/pds/loss-risk.html#def-risk) of coronary heart disease by age and personality type in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), [predicted](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) by the [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) and the [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model).
>
> In [Figure 2.4](#fig-lrt-wcgs), the two models give nearly the same curve for each personality type.
>
> Here the [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) is:
>
> $$\begin{aligned}
> \Lambda
> &\stackrel{\text{def}}{=}2{\mathopen{}\left(\ell_{\text{full}}(\hat{\theta}_{\text{full}}) - \ell_{\text{red}}(\hat{\theta}_{\text{red}})\right)\mathclose{}}
> \\ &\quad \text{(definition of the LRT statistic)}
> \\ &= 2 \times (-851.99 - (-852.08))
> \\ &\quad \text{(substituting the two maximized log-likelihoods)}
> \\ &= 2 \times 0.09
> \\ &\quad \text{(subtraction)}
> \\ &= 0.18
> \\ &\quad \text{(multiplication)}
> \end{aligned}
> \tag{2.20}$$
>
> The [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) has $p_{\text{full}} = 4$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) has $p_{\text{red}} = 3$, so the null distribution is $\chi^2(p_{\text{full}} - p_{\text{red}}) = \chi^2(1)$, and the [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is $p(\chi^2(1) > 0.18) = 0.674$. The LRT finds no significant evidence that the interaction term improves the fit.
>
> The `lrtest()` function from the [{lmtest}](https://cran.r-project.org/package=lmtest) package performs the same test:
>
> Show R code
>
> ``` downlit
> lmtest::lrtest(chd_glm_contrasts, chd_glm_additive)
> ```
>
> [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) and [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) can also compare these two models:
>
> Show R code
>
> ``` downlit
> AIC(chd_glm_additive, chd_glm_contrasts)
> ```
>
> Show R code
>
> ``` downlit
> BIC(chd_glm_additive, chd_glm_contrasts)
> ```
>
> Both criteria are lower for the additive model (AIC: $1710.16$ vs $1711.98$; BIC: $1728.33$ vs $1736.21$), agreeing with the LRT that the interaction term is not worth its extra parameter.

> **NOTE:**
>
> **Theorem 2.4 (The likelihood ratio test statistic is the drop in deviance)**
>
> Suppose a [reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) is [nested](#def-nested-regression) in a [full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model), and both are fit to the same [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Let $D_{\text{red}}$ and $D_{\text{full}}$ be their [deviances](../chapters/linear-models-fit-and-selection.llms.md#def-deviance), measured against one [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model). The [likelihood ratio test statistic](#def-lrt-statistic) is the [deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) of the reduced model minus that of the full model:
>
> $$\Lambda= D_{\text{red}} - D_{\text{full}}
> \tag{2.21}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> &D_{\text{red}} - D_{\text{full}}
> \\ &\quad= 2{\mathopen{}\left(\ell_{\mathrm{sat}} - \ell_{\text{red}}(\hat{\theta}_{\text{red}})\right)\mathclose{}} - 2{\mathopen{}\left(\ell_{\mathrm{sat}} - \ell_{\text{full}}(\hat{\theta}_{\text{full}})\right)\mathclose{}}
> \\ &\quad \quad \text{(definition of the deviance)}
> \\ &\quad= 2\ell_{\text{full}}(\hat{\theta}_{\text{full}}) - 2\ell_{\text{red}}(\hat{\theta}_{\text{red}})
> \\ &\quad \quad \text{(} 2\ell_{\mathrm{sat}}- 2\ell_{\mathrm{sat}}= 0 \text{)}
> \\ &\quad= 2{\mathopen{}\left(\ell_{\text{full}}(\hat{\theta}_{\text{full}}) - \ell_{\text{red}}(\hat{\theta}_{\text{red}})\right)\mathclose{}}
> \\ &\quad \quad \text{(factor out the 2)}
> \\ &\quad= \Lambda
> \\ &\quad \quad \text{(definition of the statistic)}
> \end{aligned}
> \tag{2.22}$$

> **NOTE:**
>
> **Example 2.9 (Grouping the men changes each deviance but not the drop)**
>
> The two models in [Example 2.8](#exm-lrt-wcgs) can be fit to single men or to the groups of [Example 2.1](#exm-deviance-test-wcgs). This code finds the [deviances](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) both ways:
>
> Show R code
>
> ``` downlit
> chd_glm_additive_grouped <- update(
>   chd_glm_gof_grouped,
>   formula = . ~ dibpat + age
> )
> reduced_deviance <- list(
>   single = chd_glm_additive,
>   grouped = chd_glm_additive_grouped
> ) |>
>   purrr::map_dbl(deviance)
> full_deviance <- list(
>   single = chd_glm_contrasts,
>   grouped = chd_glm_gof_grouped
> ) |>
>   purrr::map_dbl(deviance)
> deviance_drop <- reduced_deviance - full_deviance
> men_labels <- names(deviance_drop)
> tibble::tibble(
>   men = men_labels,
>   reduced = reduced_deviance,
>   full = full_deviance,
>   drop = deviance_drop
> )
> ```
>
> The two [saturated models](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) are not the same: one has a [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) for each man, and the other has one for each group. [Theorem 2.4](#thm-deviance-drop) holds for either one, so both drops equal the [likelihood ratio test statistic](#def-lrt-statistic) in [Equation 2.20](#eq-lrt-wcgs), 0.18.

# 3 Residual-based diagnostics

> **TIP:**
>
> David Rocke’s Epi 204 lecture [*Diagnostics and Goodness of Fit*](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-2021-04-13.mp4) ([slides](https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/Lecture5_Diagnostics_Logistic_Regression.pdf)) covers residuals, [leverage](#def-leverage-glm), and influence diagnostics for grouped and ungrouped logistic models, and [overdispersion](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion) [\[3\]](#ref-rocke2021epi204).

> **TIP:**
>
> Josh Starmer’s StatQuest video [*Deviance Residuals*](https://www.youtube.com/watch?v=JC56jS2gVUE) explains how [deviance residuals](#def-deviance-residual-logistic) are computed and used [\[4\]](#ref-starmer-statquest).

## 3.1 Logistic regression residuals only work for grouped data

The residual and [leverage](#def-leverage-glm) diagnostics in this section follow the logistic-regression diagnostics developed by Pregibon [\[16\]](#ref-pregibon1981logistic); see also Dobson and Barnett [\[6, Ch. 7\]](#ref-dobson4e) and Vittinghoff et al. [\[2, Ch. 5\]](#ref-vittinghoff2e) for textbook treatments.

Show R code

``` downlit
library(haven)
url <- paste0(
  # I'm breaking up the url into two chunks for readability
  "https://regression.ucsf.edu/sites/g/files/",
  "tkssra6706/f/wysiwyg/home/data/wcgs.dta"
)
library(here) # provides the `here()` function
library(fs) # provides the `path()` function
here::here() |>
  fs::path("Data/wcgs.rda") |>
  load()
chd_glm_contrasts <-
  wcgs |>
  glm(
    "data" = _,
    "formula" = chd69 == "Yes" ~ dibpat * age,
    "family" = binomial(link = "logit")
  )
```

[Figure 3.1](#fig-resid-dx-wcgs-ungrouped) shows the diagnostic plots that [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws for this model. The dots form two groups in each panel, one for each value of the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> panels <- c(2, 2)
> par(mfrow = panels)
> plot(chd_glm_contrasts)
> ```
>
> [![Four panels: Pearson residuals against predicted values, Q-Q plot, scale-location, and residuals against leverage. In every panel the points fall into two separate groups. In the first panel, one band falls from about 5.5 to 1.9, and the other falls from about -0.2 to -0.5.](multiple-logistic-regression_files/figure-html/resid-dx-wcgs-ungrouped-plot-1.png)](multiple-logistic-regression_files/figure-html/resid-dx-wcgs-ungrouped-plot-1.png "Figure 3.1: Diagnostic plots for the CHD model, fitted to individual-level data")
>
> Figure 3.1: Diagnostic plots for the CHD model, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to individual-level [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set)

Residuals only work if there is more than one observation for most covariate patterns.

Here we will create the grouped-data version of our CHD model from the WCGS study:

Show R code

``` downlit
library(dplyr)
wcgs_grouped <-
  wcgs |>
  summarize(
    .by = c(dibpat, age),
    n = n(),
    chd = sum(chd69 == "Yes"),
    no_chd = sum(chd69 == "No")
  ) |> 
  mutate(p_chd = chd/n)

chd_glm_contrasts_grouped <- glm(
  "formula" = cbind(chd, no_chd) ~ dibpat*age,
  "data" = wcgs_grouped,
  "family" = binomial(link = "logit")
)
chd_glm_contrasts_grouped |> equatiomatic::extract_eq()
```

$$\log\left[ \frac { P( \operatorname{chd} ) }{ 1 - P( \operatorname{chd} ) } \right] = \alpha + \beta_{1}(\operatorname{dibpat}_{\operatorname{Type\ A}}) + \beta_{2}(\operatorname{age}) + \beta_{3}(\operatorname{dibpat}_{\operatorname{Type\ A}} \times \operatorname{age})$$

[Table 3.1](#tbl-chd-model-wcgs-grouped-data) shows the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model).

> **NOTE:**
>
> Show R code
>
> ``` downlit
> library(parameters)
> chd_glm_contrasts_grouped |>
>   parameters() |>
>   print_md()
> ```
>
> | Parameter             | Log-Odds |  SE  |     95% CI     |   z   |    p    |
> |:----------------------|:--------:|:----:|:--------------:|:-----:|:-------:|
> | (Intercept)           |  -5.80   | 0.98 | (-7.73, -3.90) | -5.95 | \< .001 |
> | dibpat (Type A)       |   0.30   | 1.18 | (-2.02, 2.63)  | 0.26  |  0.797  |
> | age                   |   0.06   | 0.02 |  (0.02, 0.10)  | 3.01  |  0.003  |
> | dibpat (Type A) × age |   0.01   | 0.02 | (-0.04, 0.06)  | 0.42  |  0.674  |
>
> Table 3.1: [Estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) for coronary heart disease (CHD) in the Western Collaborative Group Study (WCGS), [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to [counts](https://morrison-lab.github.io/sds/data.html#def-count) grouped by personality type and age.

[Figure 3.2](#fig-wcgs-model-grouped-data) draws the [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) with the observed [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs_grouped_points <- wcgs_grouped |> mutate(group_col = dibpat)
> plot_terms <- c("age", "dibpat")
> chd_glm_contrasts_grouped |>
>   sjPlot::plot_model(type = "pred", terms = plot_terms) +
>   geom_point(data = wcgs_grouped_points, aes(x = age, y = p_chd))
> ```
>
> [![Fitted probability of CHD against age, from 38 to 60 years, for two behavioral patterns. The Type A curve rises from about 6% to 23%, and the Type B curve rises from about 3% to 11%. Shaded confidence bands widen at older ages, and the observed proportions scatter around the curves.](multiple-logistic-regression_files/figure-html/wcgs-model-grouped-data-plot-1.png)](multiple-logistic-regression_files/figure-html/wcgs-model-grouped-data-plot-1.png "Figure 3.2: Predicted probabilities of CHD from the grouped wcgs data, with 95% confidence bands, and the observed proportions as dots")
>
> Figure 3.2: [Predicted probabilities](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) of CHD from the grouped `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), with 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval), and the observed [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as dots

[Figure 3.3](#fig-resid-dx-wcgs-grouped) shows the same diagnostics as [Figure 3.1](#fig-resid-dx-wcgs-ungrouped), for the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):

> **NOTE:**
>
> Show R code
>
> ``` downlit
> panels <- c(2, 2)
> par(mfrow = panels)
> plot(chd_glm_contrasts_grouped)
> ```
>
> [![Four panels: Pearson residuals against predicted values, Q-Q plot, scale-location, and residuals against leverage. In the first panel the residuals scatter between about -1.7 and 2.9 around a nearly flat smooth curve. In the Q-Q panel the points lie close to the reference line.](multiple-logistic-regression_files/figure-html/resid-dx-wcgs-grouped-plot-1.png)](multiple-logistic-regression_files/figure-html/resid-dx-wcgs-grouped-plot-1.png "Figure 3.3: Diagnostic plots for the CHD model, fitted to data grouped by covariate pattern")
>
> Figure 3.3: Diagnostic plots for the CHD model, [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) grouped by [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern)

## 3.2 (Response) residuals

For [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$, with [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k$, in a model with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) $\hat{\pi}_k$ of an [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) is

$$\begin{aligned}
\hat{\pi}_k
&= {\mathop{\widehat{\Pr}}\nolimits\mathopen{}\left(Y= 1 \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}
&& \text{(meaning of the predicted probability)}
\\ &= {\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}
&& \text{(logistic regression model)}
\\ &= {\operatorname{expit}\mathopen{}\left\{\hat{\beta}_0 + \sum_{j=1}^{p-1} \hat{\beta}_j x_{kj}\right\}\mathclose{}}
&& \text{(write out the linear predictor)}
\end{aligned}
\tag{3.1}$$

> **NOTE:**
>
> **Definition 3.1 (Response residual)**
>
> Let ${\bar{y}}_k$ be the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$, and let $\hat{\pi}_k$ be the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) in [Equation 3.1](#eq-pattern-fitted-prob). The **response residual** $\hat{\varepsilon}_k$ for pattern $k$ is their [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference):
>
> $$\hat{\varepsilon}_k \stackrel{\text{def}}{=}{\bar{y}}_k - \hat{\pi}_k \tag{3.2}$$

> **NOTE:**
>
> **Example 3.1 (Response residuals for the WCGS CHD model)** We can plot these [response residuals](#def-response-residual-logistic) $\hat{\varepsilon}_k$ against the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) $\hat{\pi}_k$:
>
> Show R code
>
> ``` downlit
> odds <- function(pi) pi/(1-pi)
> logit <- function(pi) log(odds(pi))
> wcgs_grouped <-
>   wcgs_grouped |>
>   mutate(
>     fitted = chd_glm_contrasts_grouped |> fitted(),
>     fitted_logit = fitted |> logit(),
>     response_resids = chd_glm_contrasts_grouped |> resid(type = "response")
>   )
>
> wcgs_response_resid_plot <-
>   wcgs_grouped |>
>   ggplot(
>     mapping = aes(
>       x = fitted,
>       y = response_resids
>     )
>   ) +
>   geom_point(
>     aes(col = dibpat)
>   ) +
>   geom_hline(yintercept = 0) +
>   geom_smooth( #<1>
>     se = TRUE, #<1>
>     method.args = list( #<1>
>       span = 2 / 3, #<1>
>       degree = 1, #<1>
>       family = "symmetric", #<1>
>       iterations = 3
>     ), #<1>
>     method = stats::loess
>   ) #<1>
> ```
>
> 1  
> Don’t worry about these options for now; I chose them to match [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) as closely as I can. `plot.glm` and `autoplot` use [`stats::lowess`](https://rdrr.io/r/stats/lowess.html) instead of [`stats::loess`](https://rdrr.io/r/stats/loess.html); [`stats::lowess`](https://rdrr.io/r/stats/lowess.html) is older, hard to use with `geom_smooth`, and hard to match exactly with [`stats::loess`](https://rdrr.io/r/stats/loess.html); see https://support.bioconductor.org/p/2323/.\]
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_response_resid_plot
> > ```
> >
> > [![Response residuals against fitted probabilities from about 0.03 to 0.22, with points colored by behavioral pattern. The residuals lie between about -0.09 and 0.13, and they are closest to zero at the smallest fitted probabilities. The smooth curve stays near zero, inside a gray band.](multiple-logistic-regression_files/figure-html/wcgs-resid-manual-plot-1.png)](multiple-logistic-regression_files/figure-html/wcgs-resid-manual-plot-1.png "Figure 3.4: Response residuals of the CHD model against its fitted values, with a smooth curve and its 95% confidence band")
> >
> > Figure 3.4: [Response residuals](#def-response-residual-logistic) of the CHD model against its [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value), with a smooth curve and its 95% [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval)
>
> We can see a slight fan-shape in [Figure 3.4](#fig-wcgs-resid-manual): [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) on the right have larger [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) (as expected since $var(\bar y) = \pi(1-\pi)/n$ is maximized when $\pi = 0.5$).

## 3.3 Pearson residuals

The fan-shape in the [response residuals](#def-response-residual-logistic) plot isn’t necessarily a concern here, since we haven’t made an assumption of constant residual [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), as we did for linear regression.

However, we might want to divide by the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) in order to make the graph easier to interpret. Here’s one way to do that:

> **NOTE:**
>
> **Definition 3.2 (Pearson residual, chi-squared residual)**
>
> The **Pearson residual** $X_k$ for [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$, also called the **chi-squared residual**, is the pattern’s [response residual](#def-response-residual-logistic) ${\bar{y}}_k - \hat{\pi}_k$, divided by the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left({\bar{y}}_k\right)\mathclose{}}$ of the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) ${\bar{y}}_k$ [\[6, p. 166\]](#ref-dobson4e):
>
> $$X_k \stackrel{\text{def}}{=}\frac{{\bar{y}}_k - \hat{\pi}_k}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left({\bar{y}}_k\right)\mathclose{}}},
> \qquad
> {\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left({\bar{y}}_k\right)\mathclose{}} = \sqrt{\frac{\hat{\pi}_k {\mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}}{n_k}}
> \tag{3.3}$$
>
> where $n_k$ is the number of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with pattern $k$.

> **NOTE:**
>
> **Example 3.2 (Pearson residuals for the WCGS CHD model)** Let’s take a look at the Pearson residuals ([Definition 3.2](#def-pearson-residual)) for our CHD model from the WCGS data (graphed against the [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) on the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) scale):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot(chd_glm_contrasts_grouped, which = 1)
> > ```
> >
> > [![Pearson residuals against predicted values on the logit scale, from about -3.4 to -1.3. The residuals scatter between about -1.7 and 2.9 with similar spread throughout, and the smooth curve stays near zero.](multiple-logistic-regression_files/figure-html/pearson-resid-wcgs-plot-1.png)](multiple-logistic-regression_files/figure-html/pearson-resid-wcgs-plot-1.png "Figure 3.5: Pearson residuals of the CHD model against its fitted values on the logit scale, with one dot per covariate pattern")
> >
> > Figure 3.5: [Pearson residuals](#def-pearson-residual) of the CHD model against its [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) on the [logit scale](../chapters/binary-outcome-associations.llms.md#def-logit-fn), with one dot per [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern)
>
> In [Figure 3.5](#fig-pearson-resid-wcgs), the fan-shape is gone, and these [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) don’t show any obvious signs of model fit issues.

> **NOTE:**
>
> **Example 3.3 (Counterexample: Pearson residuals for the beetles model)** If we create the same plot for the `beetles` model, we see some strong evidence of a lack of fit; this plot is a **counterexample** to a well-fitting model:
>
> Show R code
>
> ``` downlit
> library(glmx)
> library(dplyr)
> data(BeetleMortality)
> beetles <- BeetleMortality |>
>   mutate(
>     pct = died / n,
>     survived = n - died,
>     dose_c = dose - mean(dose)
>   )
> beetles_glm_grouped <- beetles |>
>   glm(
>     formula = cbind(died, survived) ~ dose,
>     family = "binomial"
>   )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot(beetles_glm_grouped, which = 1)
> > ```
> >
> > [![Pearson residuals against predicted values for eight dose groups. The smooth curve is U-shaped: the residuals are above 1 at both ends and fall to about -1.6 in the middle.](multiple-logistic-regression_files/figure-html/pearson-resid-beetles-plot-1.png)](multiple-logistic-regression_files/figure-html/pearson-resid-beetles-plot-1.png "Figure 3.6: Pearson residuals of the beetles model against its fitted values on the logit scale")
> >
> > Figure 3.6: [Pearson residuals](#def-pearson-residual) of the `beetles` model against its [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) on the [logit scale](../chapters/binary-outcome-associations.llms.md#def-logit-fn)
>
> The clear pattern in [Figure 3.6](#fig-pearson-resid-beetles) signals that the straight-line [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) model does not fit the beetle-mortality data well.

### 3.3.1 Pearson residuals with individual (ungrouped) data

What happens if we try to compute residuals without grouping the data by covariate pattern?

Show R code

``` downlit
chd_glm_strat <- glm(
  "formula" = chd69 == "Yes" ~ dibpat + dibpat:age - 1,
  "data" = wcgs,
  "family" = binomial(link = "logit")
)
```

> **NOTE:**
>
> Show R code
>
> ``` downlit
> plot(chd_glm_strat, which = 1)
> ```
>
> [![Pearson residuals against predicted values on the logit scale. The points form two smooth bands: one falls from about 5.5 to 1.9, and the other falls from about -0.2 to -0.5. No points lie between the bands.](multiple-logistic-regression_files/figure-html/pearson-resid-wcgs-ungrouped-plot-1.png)](multiple-logistic-regression_files/figure-html/pearson-resid-wcgs-ungrouped-plot-1.png "Figure 3.7: Pearson residuals against fitted values on the logit scale, for the CHD model with one dot per person")
>
> Figure 3.7: [Pearson residuals](#def-pearson-residual) against [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) on the [logit scale](../chapters/binary-outcome-associations.llms.md#def-logit-fn), for the CHD model with one dot per person

The plot in [Figure 3.7](#fig-pearson-resid-wcgs-ungrouped) is meaningless: with ungrouped (individual-level) data, R treats each person as a separate group ($n_k = 1$), so each residual can take only one of two possible values, both determined by the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) $\hat{\pi}_k$ (one value when $y_k = 1$ and another when $y_k = 0$). With a single binary [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) per group, the residuals have no meaningful reference distribution to assess the model fit against. This lack of a reference distribution is why [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) residuals only work for grouped data, with multiple observations per covariate pattern.

> **NOTE:**
>
> **Proposition 3.1 (The Pearson residual of one binary outcome is determined by the outcome and the estimated odds)** Suppose that a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) treats each [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) $y_i$ as its own group. The index $i$ then has the role of the pattern index $k$ in [Equation 3.3](#eq-pearson-residual), and the group size is $n_i = 1$. Let $\hat{\pi}_i$ be the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) that $y_i = 1$, and let $\hat{\omega}_i = \hat{\pi}_i / \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](../chapters/binary-outcome-associations.llms.md#def-odds). The [Pearson residual](#def-pearson-residual) $X_i$ has one of two values:
>
> $$X_i =
> \begin{cases}
> 1 / \sqrt{\hat{\omega}_i} & \text{if } y_i = 1
> \\
> -\sqrt{\hat{\omega}_i} & \text{if } y_i = 0
> \end{cases}
> \tag{3.4}$$

> **NOTE:**
>
> *Proof*. With $n_i = 1$, the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) is the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y_i$ itself, so the [Pearson residual](#def-pearson-residual) is:
>
> $$X_i = \frac{y_i - \hat{\pi}_i}{\sqrt{\hat{\pi}_i \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{3.5}$$
>
> - **The outcome is 1.** The [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) is $1 - \hat{\pi}_i$:
>
>   $$\begin{aligned}
>   X_i
>   &= \frac{1 - \hat{\pi}_i}{\sqrt{\hat{\pi}_i \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
>   && \text{(substitute } y_i = 1 \text{)}
>   \\
>   &= \sqrt{\frac{1 - \hat{\pi}_i}{\hat{\pi}_i}}
>   && \text{(divide top and bottom by } \sqrt{1 - \hat{\pi}_i} \text{)}
>   \\
>   &= \frac{1}{\sqrt{\hat{\omega}_i}}
>   && \text{(definition of the estimated odds)}
>   \end{aligned}
>   \tag{3.6}$$
>
> - **The outcome is 0.** The numerator is $-\hat{\pi}_i$:
>
>   $$\begin{aligned}
>   X_i
>   &= \frac{-\hat{\pi}_i}{\sqrt{\hat{\pi}_i \mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
>   && \text{(substitute } y_i = 0 \text{)}
>   \\
>   &= -\sqrt{\frac{\hat{\pi}_i}{1 - \hat{\pi}_i}}
>   && \text{(divide top and bottom by } \sqrt{\hat{\pi}_i} \text{)}
>   \\
>   &= -\sqrt{\hat{\omega}_i}
>   && \text{(definition of the estimated odds)}
>   \end{aligned}
>   \tag{3.7}$$

> **NOTE:**
>
> **Example 3.4 (The two curves of ungrouped Pearson residuals in the WCGS data)**
>
> [Figure 3.7](#fig-pearson-resid-wcgs-ungrouped) shows two curves. [Table 3.2](#tbl-ungrouped-pearson-resid) gives one [point](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) on each curve for the smallest, the [median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median), and the largest [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > strat_prob <- fitted(chd_glm_strat)
> > strat_odds <- strat_prob / (1 - strat_prob)
> > strat_pearson <- resid(chd_glm_strat, type = "pearson")
> > strat_formula <- ifelse(
> >   chd_glm_strat$y == 1,
> >   1 / sqrt(strat_odds),
> >   -sqrt(strat_odds)
> > )
> > strat_gap <- (strat_pearson - strat_formula) |>
> >   abs() |>
> >   max()
> > stopifnot(chd_glm_strat$converged, strat_gap < 1e-6)
> >
> > strat_columns <- c(
> >   "Predicted probability", "Estimated odds",
> >   "Residual with CHD", "Residual without CHD"
> > )
> > chosen_quantiles <- c(0, 0.5, 1)
> > chosen_probs <- quantile(
> >   strat_prob,
> >   probs = chosen_quantiles,
> >   names = FALSE
> > )
> > tibble::tibble(
> >   prob = chosen_probs,
> >   odds = prob / (1 - prob),
> >   with_chd = 1 / sqrt(odds),
> >   without_chd = -sqrt(odds)
> > ) |>
> >   knitr::kable(digits = 3, col.names = strat_columns)
> > ```
> >
> > | Predicted probability | Estimated odds | Residual with CHD | Residual without CHD |
> > |----------------------:|---------------:|------------------:|---------------------:|
> > |                 0.032 |          0.033 |             5.480 |               -0.182 |
> > |                 0.069 |          0.074 |             3.673 |               -0.272 |
> > |                 0.222 |          0.285 |             1.874 |               -0.534 |
> >
> > Table 3.2: [Pearson residuals](#def-pearson-residual) of single men in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) who did or did not develop coronary heart disease (CHD), from [Equation 3.4](#eq-ungrouped-pearson-resid).
>
> The largest [residual](#def-pearson-residual) in the figure is 5.48. It belongs to a man who developed coronary heart disease although his predicted probability was only 0.032. A small predicted probability always gives such a man a large residual, even if the model is correct.

### 3.3.2 Residuals plot by hand

If you want to check your understanding of what these residual plots are, try building them yourself:

Show R code

``` downlit
wcgs_grouped <-
  wcgs_grouped |>
  mutate(
    fitted = chd_glm_contrasts_grouped |> fitted(),
    fitted_logit = fitted |> logit(),
    resids = chd_glm_contrasts_grouped |> resid(type = "pearson")
  )

wcgs_resid_plot1 <-
  wcgs_grouped |>
  ggplot(
    mapping = aes(
      x = fitted_logit,
      y = resids
    )
  ) +
  geom_point(
    aes(col = dibpat)
  ) +
  geom_hline(yintercept = 0) +
  geom_smooth(
    se = FALSE,
    method.args = list(
      span = 2 / 3,
      degree = 1,
      family = "symmetric",
      iterations = 3,
      surface = "direct"
    ),
    method = stats::loess
  )
# plot.glm and autoplot use stats::lowess, which is hard to use with
# geom_smooth and hard to match exactly;
# see https://support.bioconductor.org/p/2323/
```

[Figure 3.8](#fig-pearson-resid-by-hand) shows the result:

> **NOTE:**
>
> Show R code
>
> ``` downlit
> wcgs_resid_plot1
> ```
>
> [![Pearson residuals against fitted logits from about -3.4 to -1.3, with points colored by behavioral pattern. The residuals scatter between about -1.7 and 2.9, and the smooth curve stays near zero.](multiple-logistic-regression_files/figure-html/pearson-resid-by-hand-plot-1.png)](multiple-logistic-regression_files/figure-html/pearson-resid-by-hand-plot-1.png "Figure 3.8: Pearson residuals of the CHD model against its fitted values on the logit scale, drawn with ggplot()")
>
> Figure 3.8: [Pearson residuals](#def-pearson-residual) of the CHD model against its [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) on the [logit scale](../chapters/binary-outcome-associations.llms.md#def-logit-fn), drawn with [`ggplot()`](https://ggplot2.tidyverse.org/reference/ggplot.html)

### 3.3.3 Pearson chi-squared goodness of fit test

> **NOTE:**
>
> **Definition 3.3 (Pearson chi-squared statistic for covariate patterns)**
>
> Suppose the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have $q$ distinct [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The **Pearson chi-squared statistic** $X^2$ is a [test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) for goodness of fit. It is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the patterns’ [Pearson residuals](#def-pearson-residual) $X_k$ [\[6, p. 166\]](#ref-dobson4e):
>
> $$X^2 \stackrel{\text{def}}{=}\sum_{k=1}^{q} {\mathopen{}\left(X_k\right)\mathclose{}}^{2} \tag{3.8}$$

Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that the model in question is correct (i.e., sufficiently complex), the [Pearson statistic](#def-pearson-chisq-logistic) approximately follows a $\chi^2$ distribution:

$$X^2 \ \dot{\sim} \ \chi^2(q - p) \tag{3.9}$$

where $p$ is the number of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). The approximation needs enough [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) in each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).

> **NOTE:**
>
> **Example 3.5 (Pearson goodness-of-fit test of the CHD model)**
>
> We compute the [Pearson statistic](#def-pearson-chisq-logistic) for our CHD model and compare it with the $\chi^2(q - p)$ [distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist):
>
> Show R code
>
> ``` downlit
> x_pearson <- chd_glm_contrasts_grouped |>
>   resid(type = "pearson")
> chisq_stat <- sum(x_pearson^2)
> chisq_df <- df.residual(chd_glm_contrasts_grouped)
> pval <- pchisq(chisq_stat, lower.tail = FALSE, df = chisq_df)
>
> expected_chd <- wcgs_grouped$n * fitted(chd_glm_contrasts_grouped)
> smallest_expected_chd <- min(expected_chd)
>
> c(
>   statistic = chisq_stat,
>   df = chisq_df,
>   p_value = pval,
>   smallest_expected = smallest_expected_chd
> )
> #>         statistic                df           p_value smallest_expected 
> #>         43.012965         38.000000          0.265236          1.740525
> ```
>
> The [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is 0.27, so the [test](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) finds no [statistically significant](https://morrison-lab.github.io/sds/inference.html#def-statistically-significant) lack of fit at the 0.05 level. The $\chi^2$ approximation is likely to be poor if some [expected counts](https://morrison-lab.github.io/sds/categorical-tests.html#def-expected-count) are less than 1 [\[6, p. 163\]](#ref-dobson4e). The smallest expected count of CHD [events](https://morrison-lab.github.io/pds/probability-basics.html#def-event) in a pattern is 1.7, so our CHD model meets that condition.

> **NOTE:**
>
> **Corollary 3.1 (The ungrouped Pearson statistic of an intercept-only model is the sample size)** Fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with only an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) to $n$ [binary outcomes](https://morrison-lab.github.io/sds/data.html#def-binary-var) by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle). Suppose that $s$ of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) are 1, with at least one 1 and at least one 0. If each outcome is its own group, the [Pearson statistic](#def-pearson-chisq-logistic) $X^2$ is $n$:
>
> $$X^2 = n
> \tag{3.10}$$

> **NOTE:**
>
> *Proof*. The model gives every [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) the same [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\hat{\omega}$. According to [Theorem: The estimated odds are the number of events divided by the number of non-events](../chapters/binary-outcome-associations.llms.md#thm-est-odds), $\hat{\omega}= s/ \mathopen{}\left(n- s\right)\mathclose{}$. Use the two values in [Proposition 3.1](#prp-ungrouped-pearson-resid):
>
> $$\begin{aligned}
> X^2
> &= \sum_{i=1}^n{\mathopen{}\left(X_i\right)\mathclose{}}^{2}
> \\ &\quad \text{(definition of the Pearson statistic)}
> \\
> &= s\cdot\frac{1}{\hat{\omega}} + \mathopen{}\left(n- s\right)\mathclose{} \cdot\hat{\omega}% <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\ &\quad \text{(square and add)}
> \\
> &= s\cdot\frac{n- s}{s} + \mathopen{}\left(n- s\right)\mathclose{} \cdot\frac{s}{n- s} % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\ &\quad \text{(substitute for } \hat{\omega}\text{)}
> \\
> &= \mathopen{}\left(n- s\right)\mathclose{} + s% <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\ &\quad \text{(} s/ s= 1 \text{ and } \mathopen{}\left(n- s\right)\mathclose{} / \mathopen{}\left(n- s\right)\mathclose{} = 1 \text{)} % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\
> &= n
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{3.11}$$

> **NOTE:**
>
> **Example 3.6 (Pearson statistics of an intercept-only model for the WCGS data)**
>
> A model with only an [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) ignores personality type and age. We fit it to the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) and to the individual men:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > pearson_null_each <- glm(chd69 == "Yes" ~ 1, family = "binomial", data = wcgs)
> > pearson_null_grouped <- glm(
> >   cbind(chd, no_chd) ~ 1,
> >   family = "binomial",
> >   data = wcgs_grouped
> > )
> > stopifnot(pearson_null_each$converged, pearson_null_grouped$converged)
> >
> > pearson_statistic <- function(model) {
> >   residuals <- resid(model, type = "pearson")
> >   sum(residuals^2)
> > }
> > pearson_each <- pearson_statistic(pearson_null_each)
> > stopifnot(abs(pearson_each - nrow(wcgs)) < 1e-6)
> >
> > pearson_null_columns <- c("Data", "Pearson statistic", "Residual df", "P-value")
> > tibble::tribble(
> >   ~data, ~fit,
> >   "Grouped by personality type and age", pearson_null_grouped,
> >   "Individual men", pearson_null_each
> > ) |>
> >   dplyr::mutate(
> >     statistic = purrr::map_dbl(fit, pearson_statistic),
> >     df = purrr::map_dbl(fit, "df.residual"),
> >     p_value = pchisq(statistic, df = df, lower.tail = FALSE),
> >     p_value = format.pval(p_value, digits = 2, eps = 0.001)
> >   ) |>
> >   dplyr::select(-fit) |>
> >   knitr::kable(digits = 1, col.names = pearson_null_columns)
> > ```
> >
> > | Data                                | Pearson statistic | Residual df | P-value |
> > |:------------------------------------|------------------:|------------:|:--------|
> > | Grouped by personality type and age |             130.8 |          41 | \<0.001 |
> > | Individual men                      |            3154.0 |        3153 | 0.49    |
> >
> > Table 3.3: [Pearson statistics](#def-pearson-chisq-logistic) of an intercept-only model for coronary heart disease in the WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [p-values](https://morrison-lab.github.io/sds/inference.html#def-p-value) come from the $\chi^2$ distribution with the [residual degrees of freedom](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) (df).
>
> In [Table 3.3](#tbl-ungrouped-pearson-null), the grouped [statistic](#def-pearson-chisq-logistic) shows that the model fits badly. The ungrouped statistic is the number of men, as [Corollary 3.1](#cor-ungrouped-pearson-null) says, so it cannot show any lack of fit. Dunn and Smyth [\[7, p. 354\]](#ref-dunn2018generalized) warn that goodness-of-fit [tests](https://morrison-lab.github.io/sds/inference.html#sec-hypothesis-tests) “are not meaningful” for binary data.

> **NOTE:**
>
> **Definition 3.4 (Weighted hat matrix for a GLM)**
>
> Consider a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) that is [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) to $q$ [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) and has $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Let $\mathbf{X}$ be its [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), with one [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) for each pattern, and let $\mathbf{W}$ be a [diagonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) with one weight for each pattern. For [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), the weights are the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $n_k \hat{\pi}_k {\mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}$ of the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) [counts](https://morrison-lab.github.io/sds/data.html#def-count):
>
> $$\underbrace{\mathbf{W}}_{q \times q} \stackrel{\text{def}}{=}{\operatorname{diag}\mathopen{}\left(n_k \hat{\pi}_k {\mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}\right)\mathclose{}}
> \tag{3.12}$$
>
> The **weighted hat matrix** is
>
> $$\underbrace{\mathbf{H}}_{q \times q}
> \stackrel{\text{def}}{=}
> \underbrace{\mathbf{W}^{1/2}}_{q \times q}
> \underbrace{\mathbf{X}}_{q \times p}
> {\mathopen{}\left(\underbrace{{\mathbf{X}}^{\top} \mathbf{W} \mathbf{X}}_{p \times p}\right)\mathclose{}}^{-1}
> \underbrace{{{\mathbf{X}}^{\top}}}_{p \times q} % <!-- check-macro-expansions: allow: this transpose is one factor of the hat matrix, not an inner product -->
> \underbrace{\mathbf{W}^{1/2}}_{q \times q}
> \tag{3.13}$$

> **NOTE:**
>
> **Definition 3.5 (Leverage for a GLM)**
>
> Let $\mathbf{H}$ be the [weighted hat matrix](#def-weighted-hat-matrix-glm). The **leverage** $h_{k}$ of [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ is the $k$-th [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of $\mathbf{H}$:
>
> $$h_{k} \stackrel{\text{def}}{=}\mathbf{H}_{kk} \tag{3.14}$$
>
> This definition generalizes the [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) of a linear model to the weighted hat matrix.

> **NOTE:**
>
> *Remark 3.1* (The weighted hat matrix as the GLM analog of the linear-model hat matrix). This weighted hat matrix is the GLM analog of [the linear-model hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix); the weight matrix $\mathbf{W}$ reduces to the identity in the ordinary-least-squares case.

Especially for small [data sets](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), we might want to adjust our [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) for [leverage](#def-leverage-glm), since [outliers](../chapters/linear-model-diagnostics.llms.md#def-lm-outlier) in the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors) change the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the residuals.

> **NOTE:**
>
> **Definition 3.6 (Standardized Pearson residual)**
>
> The **standardized Pearson residual** $r_{P_k}$ of [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ is its [Pearson residual](#def-pearson-residual) $X_k$, corrected for its [leverage](#def-leverage-glm) $h_{k}$ [\[6, p. 166\]](#ref-dobson4e):
>
> $$r_{P_k} \stackrel{\text{def}}{=}\frac{X_k}{\sqrt{1 - h_{k}}} \tag{3.15}$$

> **NOTE:**
>
> *Remark 3.2* (Standardized Pearson residuals in R diagnostic plots). The functions [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) and `plot.lm()` use these for some of their graphs.

## 3.4 Deviance residuals

### 3.4.1 Deviance residual of a covariate pattern

> **NOTE:**
>
> **Definition 3.7 (Deviance residual)**
>
> Let $\ell_{\mathrm{sat}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k)$ be the part of the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model)’s maximized [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) $\ell_{\mathrm{sat}}$ that comes from [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$. Summing over the $q$ covariate patterns gives the whole log-likelihood:
>
> $$\ell_{\mathrm{sat}}\stackrel{\text{def}}{=}\sum_{k=1}^{q} \ell_{\mathrm{sat}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k) \tag{3.16}$$
>
> The **deviance residual** for covariate pattern $k$ is [\[17\]](#ref-wiktionary_deviance), [\[18\]](#ref-wiktionary_residual)
>
> $$d_k \stackrel{\text{def}}{=}\operatorname{sign}(y_k - n_k \hat{\pi}_k)
> \sqrt{2 \mathopen{}\left[\ell_{\mathrm{sat}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k)\right]\mathclose{}} \tag{3.17}$$

> **NOTE:**
>
> **Theorem 3.1 (The deviance residual is a Pearson residual with another probability in its standard error)** Suppose that [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) has $n_k$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with at least one [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and at least one non-event. Let ${\bar{y}}_k$ be the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of events, and let $\hat{\pi}_k$ be the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability). If ${\bar{y}}_k$ and $\hat{\pi}_k$ are not equal, then a [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $c_k$ between them gives the [deviance residual](#def-deviance-residual-logistic) $d_k$:
>
> $$d_k = \frac{{\bar{y}}_k - \hat{\pi}_k}{\sqrt{c_k \mathopen{}\left(1 - c_k\right)\mathclose{} / n_k}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{3.18}$$

> **NOTE:**
>
> *Proof*. [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ has $y_k = n_k {\bar{y}}_k$ [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and $n_k \mathopen{}\left(1 - {\bar{y}}_k\right)\mathclose{}$ non-events. The [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) gives the pattern the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) ${\bar{y}}_k$. The [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two parts of the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is:
>
> $$\begin{aligned}
> &\ell_{\mathrm{sat}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k)
> \\[1ex]
> &= n_k \mathopen{}\left[{\bar{y}}_k {\operatorname{log}\mathopen{}\left\{{\bar{y}}_k\right\}\mathclose{}} + \mathopen{}\left(1 - {\bar{y}}_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - {\bar{y}}_k\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad - n_k \mathopen{}\left[{\bar{y}}_k {\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}} + \mathopen{}\left(1 - {\bar{y}}_k\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(binomial log-likelihoods, whose constants cancel)}
> \\
> &= n_k \, g({\bar{y}}_k)
> \\ &\quad \text{(collect the terms)}
> \end{aligned}
> \tag{3.19}$$
>
> Here $g$ is the [function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function):
>
> $$g(t) \stackrel{\text{def}}{=}t \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} + \mathopen{}\left(1 - t\right)\mathclose{} \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{3.20}$$
>
> Its value at $t = \hat{\pi}_k$ is 0. Its first two [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) are:
>
> $$\begin{aligned}
> g'(t)
> &= \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} + 1 - \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} - 1
> \\ &\quad \text{(product rule and chain rule)}
> \\
> &= \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{} - \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{1 - t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(} 1 - 1 = 0 \text{)}
> \\
> &= \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{t\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - t\right\}\mathclose{}}\right]\mathclose{} - \mathopen{}\left[{\operatorname{log}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{1 - \hat{\pi}_k\right\}\mathclose{}}\right]\mathclose{}
> \\ &\quad \text{(reorder)}
> \\
> &= {\operatorname{logit}\mathopen{}\left\{t\right\}\mathclose{}} - {\operatorname{logit}\mathopen{}\left\{\hat{\pi}_k\right\}\mathclose{}}
> \\ &\quad \text{(definition of the logit function)}
> \\
> g''(t)
> &= \frac{1}{t \mathopen{}\left(1 - t\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(derivative of the logit function)}
> \end{aligned}
> \tag{3.21}$$
>
> The first derivative is also 0 at $t = \hat{\pi}_k$. According to [Taylor’s theorem with the Lagrange remainder](https://en.wikipedia.org/wiki/Taylor%27s_theorem), some $c_k$ between ${\bar{y}}_k$ and $\hat{\pi}_k$ gives:
>
> $$\begin{aligned}
> g({\bar{y}}_k)
> &= g(\hat{\pi}_k) + g'(\hat{\pi}_k) {\mathopen{}\left({\bar{y}}_k - \hat{\pi}_k\right)\mathclose{}} + \frac{1}{2} g''(c_k) {\mathopen{}\left({\bar{y}}_k - \hat{\pi}_k\right)\mathclose{}}^2
> \\ &\quad \text{(Taylor's theorem)}
> \\
> &= \frac{1}{2} g''(c_k) {\mathopen{}\left({\bar{y}}_k - \hat{\pi}_k\right)\mathclose{}}^2
> \\ &\quad \text{(the first two terms are 0)}
> \\
> &= \frac{{\mathopen{}\left({\bar{y}}_k - \hat{\pi}_k\right)\mathclose{}}^2}{2 c_k \mathopen{}\left(1 - c_k\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(second derivative at } c_k \text{)}
> \end{aligned}
> \tag{3.22}$$
>
> The sign of $y_k - n_k \hat{\pi}_k$ is the sign of ${\bar{y}}_k - \hat{\pi}_k$. Substitute into the [definition of](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-definition) the [deviance residual](#def-deviance-residual-logistic):
>
> $$\begin{aligned}
> d_k
> &= \operatorname{sign}({\bar{y}}_k - \hat{\pi}_k) \sqrt{2 n_k \, g({\bar{y}}_k)}
> \\ &\quad \text{(definition of the deviance residual)}
> \\
> &= \operatorname{sign}({\bar{y}}_k - \hat{\pi}_k) \sqrt{\frac{n_k {\mathopen{}\left({\bar{y}}_k - \hat{\pi}_k\right)\mathclose{}}^2}{c_k \mathopen{}\left(1 - c_k\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(substitute for } g({\bar{y}}_k) \text{)}
> \\
> &= \frac{{\bar{y}}_k - \hat{\pi}_k}{\sqrt{c_k \mathopen{}\left(1 - c_k\right)\mathclose{} / n_k}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(take the square root and combine it with the sign)}
> \end{aligned}
> \tag{3.23}$$

> **NOTE:**
>
> **Corollary 3.2 (The ratio of the deviance residual to the Pearson residual approaches 1 as the observed proportion approaches the predicted probability)** Under the conditions of [Theorem 3.1](#thm-deviance-pearson-resid), let $X_k$ be the [Pearson residual](#def-pearson-residual) of the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern), and let $d_k$ be its [deviance residual](#def-deviance-residual-logistic). Their [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) is:
>
> $$\frac{d_k}{X_k} = \sqrt{\frac{\hat{\pi}_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}{c_k \mathopen{}\left(1 - c_k\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \tag{3.24}$$
>
> This ratio approaches 1 as the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) ${\bar{y}}_k$ approaches the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) $\hat{\pi}_k$.

> **NOTE:**
>
> *Proof*. Divide [Equation 3.18](#eq-deviance-pearson-resid) by [Equation 3.3](#eq-pearson-residual):
>
> $$\begin{aligned}
> \frac{d_k}{X_k}
> &= \frac{{\bar{y}}_k - \hat{\pi}_k}{\sqrt{c_k \mathopen{}\left(1 - c_k\right)\mathclose{} / n_k}} \cdot\frac{\sqrt{\hat{\pi}_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{} / n_k}}{{\bar{y}}_k - \hat{\pi}_k} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(divide by the Pearson residual)}
> \\
> &= \frac{\sqrt{\hat{\pi}_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{} / n_k}}{\sqrt{c_k \mathopen{}\left(1 - c_k\right)\mathclose{} / n_k}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(divide top and bottom by } {\bar{y}}_k - \hat{\pi}_k \text{)}
> \\
> &= \frac{\sqrt{\hat{\pi}_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}}{\sqrt{c_k \mathopen{}\left(1 - c_k\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(multiply top and bottom by } \sqrt{n_k} \text{)}
> \\
> &= \sqrt{\frac{\hat{\pi}_k \mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}{c_k \mathopen{}\left(1 - c_k\right)\mathclose{}}} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
> \\ &\quad \text{(a ratio of square roots is the square root of the ratio)}
> \end{aligned}
> \tag{3.25}$$
>
> The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $c_k$ is between ${\bar{y}}_k$ and $\hat{\pi}_k$. It therefore approaches $\hat{\pi}_k$ as ${\bar{y}}_k$ does, and the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) approaches 1.

> **NOTE:**
>
> **Example 3.7 (Deviance and Pearson residuals of the grouped WCGS data)** [Figure 3.9](#fig-deviance-pearson-resid) compares the two [residuals](#def-deviance-residual-logistic) of our CHD model for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern):
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > resid_pairs <- wcgs_grouped
> > resid_pairs$predicted <- fitted(chd_glm_contrasts_grouped)
> > resid_pairs$pearson <- resid(chd_glm_contrasts_grouped, type = "pearson")
> > resid_pairs$deviance <- resid(chd_glm_contrasts_grouped, type = "deviance")
> > resid_pairs$both_outcomes <- resid_pairs$chd > 0 & resid_pairs$no_chd > 0
> > stopifnot(chd_glm_contrasts_grouped$converged)
> >
> > outcome_colors <- c(`TRUE` = "#0072B2", `FALSE` = "#D55E00")
> > outcome_labels <- c(`TRUE` = "Yes", `FALSE` = "No")
> >
> > ggplot(resid_pairs) +
> >   aes(x = pearson, y = deviance, color = both_outcomes) +
> >   geom_abline(slope = 1, intercept = 0) +
> >   geom_point() +
> >   scale_color_manual(
> >     values = outcome_colors,
> >     labels = outcome_labels
> >   ) +
> >   labs(
> >     x = "Pearson residual",
> >     y = "Deviance residual",
> >     color = "Events and\nnon-events"
> >   )
> > ```
> >
> > [![Deviance residuals against Pearson residuals, both from about -2 to 3. The points lie close to the diagonal line near 0. At both ends the points fall below the line.](multiple-logistic-regression_files/figure-html/deviance-pearson-resid-1.png)](multiple-logistic-regression_files/figure-html/deviance-pearson-resid-1.png "Figure 3.9: Deviance residuals and Pearson residuals of the CHD model for the grouped WCGS data. Each point is one covariate pattern. The two residuals are equal on the line. The color shows whether the pattern has both events and non-events.")
> >
> > Figure 3.9: [Deviance residuals](#def-deviance-residual-logistic) and [Pearson residuals](#def-pearson-residual) of the CHD model for the grouped WCGS [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). Each [point](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) is one [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). The two [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) are equal on the line. The color shows whether the pattern has both [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and non-events.
>
> Most [points](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) are close to the line, where the two residuals are equal. We look at the pattern whose [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) in [Equation 3.24](#eq-deviance-pearson-ratio) is farthest from 1, among the patterns with both [events](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) and non-events:
>
> Show R code
>
> ``` downlit
> resid_ratio <- resid_pairs |>
>   dplyr::filter(both_outcomes) |>
>   dplyr::mutate(
>     ratio = deviance / pearson,
>     c_times_one_minus_c = n * (p_chd - predicted)^2 / deviance^2,
>     c_k = (1 - sqrt(1 - 4 * c_times_one_minus_c)) / 2,
>     lower = pmin(p_chd, predicted),
>     upper = pmax(p_chd, predicted)
>   )
> stopifnot(resid_ratio$c_k > resid_ratio$lower)
> stopifnot(resid_ratio$c_k < resid_ratio$upper)
>
> resid_ratio |>
>   dplyr::mutate(ratio_gap = abs(ratio - 1)) |>
>   dplyr::slice_max(ratio_gap) |>
>   dplyr::select(dibpat, age, n, p_chd, c_k, predicted, pearson, deviance, ratio)
> ```
>
> The [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $c_k$ of [Theorem 3.1](#thm-deviance-pearson-resid) is between the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) (`p_chd`) and the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) (`predicted`). The code stops if that is not true for every pattern in the comparison.

If the model is correct, the [observed proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) and the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) of a pattern both approach the same [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) as the [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) grows. For large [sample sizes](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample), the Pearson and [deviance residuals](#def-deviance-residual-logistic) will therefore be approximately the same, according to [Corollary 3.2](#cor-deviance-pearson-ratio). For small sample sizes, the deviance residuals from [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) with small sample sizes can be unreliable (high [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance)).

### 3.4.2 Standardized deviance residuals

We can adjust the [deviance residual](#def-deviance-residual-logistic) for [leverage](#def-leverage-glm) in the same way as the [Pearson residual](#def-standardized-pearson-residual).

> **NOTE:**
>
> **Definition 3.8 (Standardized deviance residual)**
>
> The **standardized deviance residual** $r_{D_k}$ of [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ is its [deviance residual](#def-deviance-residual-logistic) $d_k$, corrected for its [leverage](#def-leverage-glm) $h_{k}$ [\[6, p. 166\]](#ref-dobson4e):
>
> $$r_{D_k} \stackrel{\text{def}}{=}\frac{d_k}{\sqrt{1 - h_{k}}} \tag{3.26}$$

> **NOTE:**
>
> **Example 3.8 (Standardized residuals for the CHD model)**
>
> [Table 3.4](#tbl-standardized-resids-wcgs) lists the three [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) with the largest [leverage](#def-leverage-glm) in our CHD model:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > chd_leverage <- hatvalues(chd_glm_contrasts_grouped)
> > chd_pearson <- resid(chd_glm_contrasts_grouped, type = "pearson")
> > chd_deviance <- resid(chd_glm_contrasts_grouped, type = "deviance")
> > adjustment <- sqrt(1 - chd_leverage)
> > chd_std_pearson <- chd_pearson / adjustment
> > chd_std_deviance <- chd_deviance / adjustment
> >
> > r_std_pearson <- rstandard(chd_glm_contrasts_grouped, type = "pearson")
> > gaps <- abs(chd_std_pearson - r_std_pearson)
> > largest_gap <- max(gaps)
> > stopifnot(largest_gap < 1e-8)
> >
> > resid_columns <- c(
> >   "Behavior pattern", "Age", "Leverage",
> >   "Pearson", "Standardized Pearson", "Deviance", "Standardized deviance"
> > )
> > chd_resid_table <- wcgs_grouped |>
> >   dplyr::transmute(
> >     dibpat,
> >     age,
> >     leverage = chd_leverage,
> >     pearson = chd_pearson,
> >     std_pearson = chd_std_pearson,
> >     deviance = chd_deviance,
> >     std_deviance = chd_std_deviance
> >   ) |>
> >   dplyr::slice_max(leverage, n = 3)
> > chd_resid_table |>
> >   knitr::kable(digits = 3, col.names = resid_columns)
> > ```
> >
> > | Behavior pattern | Age | Leverage | Pearson | Standardized Pearson | Deviance | Standardized deviance |
> > |:---|---:|---:|---:|---:|---:|---:|
> > | Type B | 39 | 0.186 | 1.713 | 1.898 | 1.544 | 1.711 |
> > | Type A | 39 | 0.181 | 1.052 | 1.162 | 1.001 | 1.106 |
> > | Type B | 40 | 0.174 | -0.883 | -0.971 | -0.950 | -1.045 |
> >
> > Table 3.4: [Leverages](#def-leverage-glm) and [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the three [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) with the largest leverage in the CHD model.
>
> The [leverages](#def-leverage-glm) are at most 0.19, so the correction makes a [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) at most 10.8% larger in size.

## 3.5 Diagnostic plots

Some of the [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) diagnostic panels display [Cook’s distance](#def-cooks-distance-glm).

> **NOTE:**
>
> **Definition 3.9 (Cook’s distance for a GLM)**
>
> For a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) with $p$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), the **Cook’s distance** $D_k$ of [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ measures how much that pattern influences the fit. It combines the pattern’s [standardized Pearson residual](#def-standardized-pearson-residual) $r_{P_k}$ and its [leverage](#def-leverage-glm) $h_{k}$:
>
> $$D_k \stackrel{\text{def}}{=}\frac{{\mathopen{}\left(r_{P_k}\right)\mathclose{}}^{2}}{p} \cdot \frac{h_{k}}{1 - h_{k}} \tag{3.27}$$

> **NOTE:**
>
> *Remark 3.3* (Relation to Cook’s distance for linear models). This diagnostic is the GLM analog of [Cook’s distance](../chapters/linear-model-diagnostics.llms.md#def-cooks-distance) for linear models, and shares its closed-form structure.

> **NOTE:**
>
> **Example 3.9 (Diagnostics for the WCGS CHD model)** [Figure 3.10](#fig-chd-model-diagnostics) shows all six diagnostic plots that [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws for our `CHD` model:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > panels <- c(3, 2)
> > par(mfrow = panels)
> > plot(chd_glm_contrasts_grouped, which = 1:6)
> > ```
> >
> > [![Six panels: Pearson residuals against predicted values, Q-Q plot, scale-location, Cook's distance by observation, residuals against leverage, and Cook's distance against leverage. The residuals show no trend, the Q-Q points lie close to the line, and observation 25 has the largest Cook's distance, about 0.2.](multiple-logistic-regression_files/figure-html/chd-model-diagnostics-plot-1.png)](multiple-logistic-regression_files/figure-html/chd-model-diagnostics-plot-1.png "Figure 3.10: Diagnostic plots for the CHD model with grouped data, including Cook’s distance and leverage")
> >
> > Figure 3.10: Diagnostic plots for the CHD model with grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), including [Cook’s distance](#def-cooks-distance-glm) and [leverage](#def-leverage-glm)
>
> Things look pretty good here. The QQ plot is still usable: when the number of observations at each covariate pattern is large, the grouped residuals should be approximately Gaussian.
>
> For a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm), the QQ panel of [`plot()`](https://rdrr.io/r/graphics/plot.default.html) draws the [absolute values](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) of the standardized [deviance residuals](#def-deviance-residual-logistic), so the horizontal axis shows [quantiles](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) of the absolute value of a [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) variable (see the [help page for `plot.lm()`](https://stat.ethz.ch/R-manual/R-devel/library/stats/html/plot.lm.html)).
>
> We use [`plot()`](https://rdrr.io/r/graphics/plot.default.html) here instead of `ggfortify::autoplot()`, because [`autoplot()`](https://ggplot2.tidyverse.org/reference/autoplot.html) mis-scales two panels for grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). In its QQ and scale-location panels, it multiplies each residual by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of the number of observations in that covariate pattern (see `.wresid` in [its source code](https://github.com/sinhrks/ggfortify/blob/master/R/fortify_stats_lm.R)).

> **NOTE:**
>
> **Example 3.10 (Diagnostics for the beetles model)** [Figure 3.11](#fig-beetles-glm-diag) shows the same plots for the beetles model:
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > panels <- c(3, 2)
> > par(mfrow = panels)
> > plot(beetles_glm_grouped, which = 1:6)
> > ```
> >
> > [![Six panels: Pearson residuals against predicted values, Q-Q plot, scale-location, Cook's distance by observation, residuals against leverage, and Cook's distance against leverage. The smooth curve in the first panel is U-shaped, the two smallest values in the Q-Q panel lie far below the line, and four of the eight observations have Cook's distances between about 0.45 and 0.5.](multiple-logistic-regression_files/figure-html/beetles-glm-diag-plot-1.png)](multiple-logistic-regression_files/figure-html/beetles-glm-diag-plot-1.png "Figure 3.11: Diagnostic plots for the logistic model of the BeetleMortality data, including Cook’s distance and leverage")
> >
> > Figure 3.11: Diagnostic plots for the [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) of the `BeetleMortality` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), including [Cook’s distance](#def-cooks-distance-glm) and [leverage](#def-leverage-glm)
>
> Hard to tell much from so little data, but there might be some issues here.

# 4 Diagnostics for individual-level data

Single [response residuals](#def-response-residual-logistic) say little about the fit of a model when each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) has one yes-or-no [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome). A model with several numeric [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) usually has such patterns. [Means](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) and smooth curves over many people still help, and so does the influence of one [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) on the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).

Show R code

``` downlit
wcgs_complete <- wcgs[!is.na(wcgs$chol), ]
wcgs_complete$chd <- as.integer(wcgs_complete$chd69 == "Yes")
chd_individual <- glm(
  chd ~ dibpat + age + chol + sbp + bmi + ncigs,
  data = wcgs_complete,
  family = binomial(link = "logit")
)
stopifnot(chd_individual$converged)
```

## 4.1 Binned residuals

> **NOTE:**
>
> **Definition 4.1 (Binned residual)**
>
> Sort the [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) by their [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) or by a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), and cut the sorted list into [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin). A **binned residual** ${\bar{\hat{\varepsilon}}}$ is the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the [response residuals](#def-response-residual-logistic) $\hat{\varepsilon}_i$ in one bin [\[3\]](#ref-rocke2021epi204), [\[19\]](#ref-gelman2026arm). For a bin with $m$ observations, numbered 1 to $m$,
>
> $${\bar{\hat{\varepsilon}}} \stackrel{\text{def}}{=}\frac{1}{m}\sum_{i=1}^{m} \hat{\varepsilon}_i
> \tag{4.1}$$
>
> With one observation per person, $\hat{\varepsilon}_i = {\mathopen{}\left(y_i - \hat{\pi}_i\right)\mathclose{}}$, where $y_i$ is the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) (coded 0 for no and 1 for yes) and $\hat{\pi}_i$ is the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability).

> **NOTE:**
>
> **Exercise 4.1 (Two people in a bin)** Two people have [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_1$ and $Y_2$, with [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) 0.1 and 0.3.
>
> Find the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of $Y_1 - 0.1$ and $Y_2 - 0.3$.

> **NOTE:**
>
> *Solution 4.1* (Two people in a bin). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is
>
> $$\begin{aligned}
> &{\operatorname{Var}\mathopen{}\left(\frac{{\mathopen{}\left(Y_1 - 0.1\right)\mathclose{}} + {\mathopen{}\left(Y_2 - 0.3\right)\mathclose{}}}{2}\right)\mathclose{}}
> \\
> &= \frac{1}{4} {\operatorname{Var}\mathopen{}\left({\mathopen{}\left(Y_1 - 0.1\right)\mathclose{}} + {\mathopen{}\left(Y_2 - 0.3\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(factor out the square of 1/2)}
> \\ &= \frac{1}{4} {\operatorname{Var}\mathopen{}\left(Y_1 + Y_2\right)\mathclose{}}
> \\ &\quad \text{(subtracting constants doesn't change a variance)}
> \\ &= \frac{1}{4} \mathopen{}\left({\operatorname{Var}\mathopen{}\left(Y_1\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(Y_2\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(independent outcomes)}
> \\ &= \frac{1}{4} \mathopen{}\left(0.1 \times 0.9 + 0.3 \times 0.7\right)\mathclose{}
> \\ &\quad \text{(variance of a Bernoulli outcome)}
> \\ &= \frac{1}{4} \times 0.3
> \\ &\quad \text{(multiply and add)}
> \\ &= 0.075
> \\ &\quad \text{(multiply)}
> \end{aligned}
> \tag{4.2}$$

> **NOTE:**
>
> **Theorem 4.1 (The variance of a binned residual is the sum of the outcomes’ variances over the squared bin size)** Let $Y_1, \ldots, Y_m$ be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) with [probabilities](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi_1, \ldots, \pi_m$. Let ${\bar{\Delta}} \stackrel{\text{def}}{=}\frac{1}{m}\sum_{i=1}^{m} {\mathopen{}\left(Y_i - \pi_i\right)\mathclose{}}$ be the [binned residual](#def-binned-residual) with the true probabilities in place of the predicted ones. Its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left({\bar{\Delta}}\right)\mathclose{}}$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the outcomes’ variances divided by the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of $m$:
>
> $${\operatorname{Var}\mathopen{}\left({\bar{\Delta}}\right)\mathclose{}} = \frac{1}{{\mathopen{}\left(m\right)\mathclose{}}^{2}} \sum_{i=1}^{m} \pi_i {\mathopen{}\left(1 - \pi_i\right)\mathclose{}}
> \tag{4.3}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left({\bar{\Delta}}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\frac{1}{m}\sum_{i=1}^{m} {\mathopen{}\left(Y_i - \pi_i\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(definition of } {\bar{\Delta}} \text{)}
> \\ &= \frac{1}{{\mathopen{}\left(m\right)\mathclose{}}^{2}} {\operatorname{Var}\mathopen{}\left(\sum_{i=1}^{m} {\mathopen{}\left(Y_i - \pi_i\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(factor out the square of } 1/m \text{)}
> \\ &= \frac{1}{{\mathopen{}\left(m\right)\mathclose{}}^{2}} \sum_{i=1}^{m} {\operatorname{Var}\mathopen{}\left({\mathopen{}\left(Y_i - \pi_i\right)\mathclose{}}\right)\mathclose{}}
> \\ &\quad \text{(independent outcomes)}
> \\ &= \frac{1}{{\mathopen{}\left(m\right)\mathclose{}}^{2}} \sum_{i=1}^{m} {\operatorname{Var}\mathopen{}\left(Y_i\right)\mathclose{}}
> \\ &\quad \text{(subtracting a constant doesn't change a variance)}
> \\ &= \frac{1}{{\mathopen{}\left(m\right)\mathclose{}}^{2}} \sum_{i=1}^{m} \pi_i {\mathopen{}\left(1 - \pi_i\right)\mathclose{}}
> \\ &\quad \text{(variance of a Bernoulli outcome)}
> \end{aligned}
> \tag{4.4}$$

> **NOTE:**
>
> **Example 4.1 (Binned residuals for heart disease)**
>
> Show R code
>
> ``` downlit
> binned_residuals <- function(fit, sort_by, bins) {
>   bin <- cut(rank(sort_by, ties.method = "min"), bins, labels = FALSE)
>   fitted_prob <- fitted(fit)
>   size <- as.vector(tapply(sort_by, bin, length))
>   data.frame(
>     size = size,
>     x = as.vector(tapply(sort_by, bin, mean)),
>     residual = as.vector(
>       tapply(residuals(fit, type = "response"), bin, mean)
>     ),
>     se = as.vector(
>       sqrt(tapply(fitted_prob * (1 - fitted_prob), bin, sum)) / size
>     )
>   )
> }
> chd_binned <- binned_residuals(
>   chd_individual, fitted(chd_individual), bins = 40
> )
> outside <- sum(abs(chd_binned$residual) > 2 * chd_binned$se)
>
> # the longest run of neighboring bins on one side of 0
> side <- rle(sign(chd_binned$residual))
> last <- cumsum(side$lengths)[which.max(side$lengths)]
> run <- chd_binned[seq(to = last, length.out = max(side$lengths)), ]
> run_expected <- sum(run$size * run$x)
> run_observed <- run_expected + sum(run$size * run$residual)
> ```
>
> The model `chd_individual` has 6 [predictors](../chapters/Intro-to-GLMs.llms.md#def-predictors) and 3142 men, and no two of them share a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern). [Figure 4.1](#fig-binned-residuals-wcgs) sorts the men by [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability), and shows the [binned residuals](#def-binned-residual). We chose 40 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) of about equal size, nearly 80 men each, because fewer bins could hide a trend and more would make each dot noisier.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_binned <- function(binned, x_label) {
> >   ggplot2::ggplot(binned) +
> >     ggplot2::aes(x = x, y = residual) + # nolint: object_usage_linter.
> >     ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >     ggplot2::geom_line(
> >       ggplot2::aes(y = 2 * se), # nolint: object_usage_linter.
> >       linetype = "dashed"
> >     ) +
> >     ggplot2::geom_line(
> >       ggplot2::aes(y = -2 * se), # nolint: object_usage_linter.
> >       linetype = "dashed"
> >     ) +
> >     ggplot2::geom_point(colour = "#1F82C0") +
> >     ggplot2::labs(x = x_label, y = "Mean residual in the bin") +
> >     ggplot2::theme_bw()
> > }
> > plot_binned(chd_binned, "Mean fitted probability in the bin")
> > ```
> >
> > [![Dots for 40 bins of mean residual against mean fitted probability, from 0.01 to 0.38. Two dashed lines mark two standard errors on each side of zero, and widen as the probability grows. Nearly all dots lie between them. The first six dots lie under zero, and ten dots in a row lie over it, between about 0.08 and 0.15.](multiple-logistic-regression_files/figure-html/binned-residuals-wcgs-plot-1.png)](multiple-logistic-regression_files/figure-html/binned-residuals-wcgs-plot-1.png "Figure 4.1: Binned residuals of the chd_individual model, with the men sorted by predicted probability. The dashed lines are 2 standard errors from 0.")
> >
> > Figure 4.1: [Binned residuals](#def-binned-residual) of the `chd_individual` model, with the men sorted by [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability). The dashed lines are 2 [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) from 0.
>
> If the model is right, each [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) has its [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) as its [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation), so a [binned residual](#def-binned-residual) should be near 0. The [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) come from [Theorem 4.1](#thm-binned-residual-variance), with each [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) in place of the true one. About 95% of the dots should then lie between the dashed lines, although that percentage is rough for bins with little heart disease. Here 1 of the 40 dots lies outside.
>
> Look at the pattern as well as the lines. A run of 10 neighboring dots lies over 0, at predicted probabilities from 0.08 to 0.15. The model expects 85 of those men to develop heart disease, and 103 did. Such a run is a hint of a poor fit there, but not proof.
>
> In R, [`arm::binnedplot()`](https://rdrr.io/pkg/arm/man/binnedplot.html) can draw its lines from the spread of the [response residuals](#def-response-residual-logistic) within each [bin](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) instead [\[19\]](#ref-gelman2026arm). Such lines are too narrow in a bin where few men developed heart disease, so more dots fall outside.

> **NOTE:**
>
> **Example 4.2 (Counterexample: a model without age)**
>
> Show R code
>
> ``` downlit
> chd_without_age <- update(chd_individual, . ~ . - age)
> stopifnot(chd_without_age$converged)
> age_binned <- binned_residuals(
>   chd_without_age, wcgs_complete$age, bins = 10
> )
> ```
>
> This model leaves out age. [Figure 4.2](#fig-binned-residuals-age) sorts the men by age instead. We chose 10 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin), because age is in whole years and with 20 bins some would be empty. For the same reason, the bins differ in size.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_binned(age_binned, "Mean age in the bin (years)")
> > ```
> >
> > [![Dots for bins of mean residual against mean age, from 39 to 57. The dots under age 47 lie under zero, and the dots over age 48 lie over it. Dashed lines mark two standard errors on each side of zero.](multiple-logistic-regression_files/figure-html/binned-residuals-age-plot-1.png)](multiple-logistic-regression_files/figure-html/binned-residuals-age-plot-1.png "Figure 4.2: Binned residuals of a model without age, with the men sorted by age. The dashed lines are 2 standard errors from 0.")
> >
> > Figure 4.2: [Binned residuals](#def-binned-residual) of a model without age, with the men sorted by age. The dashed lines are 2 [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) from 0.
>
> The [binned residual](#def-binned-residual) rises with age, from negative for the youngest men to positive for the oldest. The model gives the young men too high a [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) of heart disease and the old men too low a one, so age belongs in the model.

## 4.2 Partial residuals

> **NOTE:**
>
> **Definition 4.2 (Partial residual)**
>
> The **partial residual** of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ for [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) $j$ in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) is [\[3\]](#ref-rocke2021epi204), [\[20, Sec. 10.4\]](#ref-rms2e)
>
> $$\hat{\varepsilon}_{ij}^{\text{partial}} \stackrel{\text{def}}{=}\hat{\beta}_j x_{ij} + \frac{{\mathopen{}\left(y_i - \hat{\pi}_i\right)\mathclose{}}}{\hat{\pi}_i {\mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}}}
> \tag{4.5}$$
>
> where $\hat{\beta}_j$ is the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), $x_{ij}$ is the value of the predictor, $y_i$ is the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) (coded 0 for no and 1 for yes), and $\hat{\pi}_i$ is the [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability).

> **NOTE:**
>
> **Example 4.3 (The cholesterol term can stay straight)**
>
> Show R code
>
> ``` downlit
> partial_residuals <- function(fit, predictor) {
>   coef(fit)[[predictor]] * model.frame(fit)[[predictor]] +
>     residuals(fit, type = "working")
> }
> cholesterol <- data.frame(
>   chol = wcgs_complete$chol,
>   partial = partial_residuals(chd_individual, "chol"),
>   weight = chd_individual$weights
> )
> ```
>
> A plot of [partial residuals](#def-partial-residual) against a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) shows what shape the predictor’s term should have, given the other terms in the model. With yes-or-no [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) the single dots are hard to read, so [Figure 4.3](#fig-partial-residual-cholesterol) shows a smooth curve through them. Men with a larger $\hat{\pi}_i {\mathopen{}\left(1 - \hat{\pi}_i\right)\mathclose{}}$ have more pull on the curve, because partial residuals vary most where this product is small. We left the `span` of the curve at 0.75, its default.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(cholesterol) +
> >   ggplot2::aes(x = chol, y = partial, weight = weight) +
> >   ggplot2::geom_smooth(
> >     method = "loess", formula = y ~ x, span = 0.75, colour = "#1F82C0"
> >   ) +
> >   ggplot2::geom_abline(
> >     intercept = 0, slope = coef(chd_individual)[["chol"]],
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::coord_cartesian(xlim = c(150, 330), ylim = c(0, 5)) +
> >   ggplot2::labs(x = "Cholesterol (mg/dL)", y = "Partial residual")
> > ```
> >
> > [![A smooth curve of partial residuals against cholesterol from 150 to 330, with a grey band. A dashed straight line with the slope of the model stays inside the band over the whole range.](multiple-logistic-regression_files/figure-html/partial-residual-cholesterol-plot-1.png)](multiple-logistic-regression_files/figure-html/partial-residual-cholesterol-plot-1.png "Figure 4.3: Loess curve through the partial residuals for cholesterol, with a 95% confidence interval at each cholesterol value. The dashed line is the straight term in the model.")
> >
> > Figure 4.3: Loess curve through the [partial residuals](#def-partial-residual) for cholesterol, with a 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) at each cholesterol value. The dashed line is the straight term in the model.
>
> The curve stays close to the straight line, so the plot gives no reason to bend the cholesterol term.

> **NOTE:**
>
> **Example 4.4 (Counterexample: the beetles need a curve)**
>
> Show R code
>
> ``` downlit
> beetles_logit <- glm(
>   cbind(died, survived) ~ dose, data = beetles, family = binomial
> )
> beetles_curved <- update(beetles_logit, . ~ . + I(dose^2))
> stopifnot(beetles_logit$converged, beetles_curved$converged)
> curve_p <- anova(beetles_logit, beetles_curved, test = "LRT")$`Pr(>Chi)`[2]
> beetles_partial <- data.frame(
>   dose = beetles$dose,
>   partial = partial_residuals(beetles_logit, "dose")
> )
> ```
>
> The beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have several beetles at each dose. For such groups, the [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of deaths at a dose takes the place of the yes-or-no [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) in [Definition 4.2](#def-partial-residual).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(beetles_partial) +
> >   ggplot2::aes(x = dose, y = partial) +
> >   ggplot2::geom_abline(
> >     intercept = 0, slope = coef(beetles_logit)[["dose"]],
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_line(colour = "#1F82C0") +
> >   ggplot2::geom_point(colour = "#1F82C0", size = 2) +
> >   ggplot2::labs(x = "Dose", y = "Partial residual")
> > ```
> >
> > [![Eight dots of partial residual against dose, joined by a line. The dots lie over the dashed straight line at the two lowest doses, under it at the next two, close to it at the fifth and sixth, and over it at the two highest.](multiple-logistic-regression_files/figure-html/partial-residual-beetles-plot-1.png)](multiple-logistic-regression_files/figure-html/partial-residual-beetles-plot-1.png "Figure 4.4: Partial residuals for dose, one dot per dose given to the beetles. The dashed line is the straight term in the model.")
> >
> > Figure 4.4: [Partial residuals](#def-partial-residual) for dose, one dot per dose given to the beetles. The dashed line is the straight term in the model.
>
> In [Figure 4.4](#fig-partial-residual-beetles), the dots bend around the line. The [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) of death doesn’t look like a straight function of dose, as [Example 3.3](#exm-beetles-pearson-resid) also found. A [likelihood ratio test](#def-lrt) agrees: adding the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of dose to the model gives $p = 0.005$.

## 4.3 Influence on each coefficient

> **NOTE:**
>
> **Definition 4.3 (dfbeta)**
>
> The **dfbeta** of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ for [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$ is the change in its [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\hat{\beta}_j$ when the model is refitted without observation $i$ [\[3\]](#ref-rocke2021epi204), [\[20, Equation 20.29\]](#ref-rms2e):
>
> $$\text{dfbeta}_{ij} \stackrel{\text{def}}{=}{\mathopen{}\left(\hat{\beta}_j - \hat{\beta}_{j(-i)}\right)\mathclose{}}
> \tag{4.6}$$
>
> where $\hat{\beta}_{j(-i)}$ is the estimate from the other observations.

> **NOTE:**
>
> **Definition 4.4 (Standardized dfbeta, dfbetas)**
>
> The **standardized dfbeta** (**dfbetas**) of [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $i$ for [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\beta_j$ is the [dfbeta](#def-dfbeta) divided by the [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) ${\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_j\right)\mathclose{}}$ from the fit to all observations [\[20, Equation 20.29\]](#ref-rms2e):
>
> $$\text{dfbetas}_{ij} \stackrel{\text{def}}{=}\frac{{\mathopen{}\left(\hat{\beta}_j - \hat{\beta}_{j(-i)}\right)\mathclose{}}}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left(\hat{\beta}_j\right)\mathclose{}}}
> \tag{4.7}$$
>
> The division lets us compare coefficients that have different units.

> **NOTE:**
>
> **Example 4.5 (One man and the BMI coefficient)**
>
> Show R code
>
> ``` downlit
> standardized_dfbeta <- function(fit, predictor) {
>   dfbeta(fit)[, predictor] / sqrt(vcov(fit)[predictor, predictor])
> }
> influence_bmi <- data.frame(
>   bmi = wcgs_complete$bmi,
>   chd = ifelse(wcgs_complete$chd == 1, "Yes", "No"),
>   dfbeta = dfbeta(chd_individual)[, "bmi"],
>   dfbetas = standardized_dfbeta(chd_individual, "bmi")
> )
> most_influential <- which.max(abs(influence_bmi$dfbetas))
> chd_without_one <- update(
>   chd_individual, data = wcgs_complete[-most_influential, ]
> )
> stopifnot(chd_without_one$converged)
> bmi_coefs <- c(
>   with = coef(chd_individual)[["bmi"]],
>   without = coef(chd_without_one)[["bmi"]]
> )
> ```
>
> In R, [`dfbeta()`](https://rdrr.io/r/stats/influence.measures.html) doesn’t refit the model for each [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). It takes one step toward the new [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) instead, which is much faster and usually close.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(influence_bmi) +
> >   ggplot2::aes(x = bmi, y = dfbetas, colour = chd, shape = chd) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_point(alpha = 0.6) +
> >   ggplot2::scale_colour_manual(values = c(No = "grey50", Yes = "#D55E00")) +
> >   ggplot2::labs(
> >     x = "BMI (kg per square meter)", y = "dfbetas for BMI",
> >     colour = "Heart\ndisease", shape = "Heart\ndisease"
> >   )
> > ```
> >
> > [![Values of dfbetas for the BMI coefficient against BMI, one dot per man. Most dots for men without heart disease lie near zero, and they spread down to -0.1 at high BMI. Dots for men with heart disease rise with BMI, from about -0.14 at a BMI near 20 to 0.31 for one man with a BMI near 39.](multiple-logistic-regression_files/figure-html/dfbetas-bmi-plot-1.png)](multiple-logistic-regression_files/figure-html/dfbetas-bmi-plot-1.png "Figure 4.5: The dfbetas for the BMI coefficient of the chd_individual model, one dot per man.")
> >
> > Figure 4.5: The [dfbetas](#def-dfbetas) for the BMI [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the `chd_individual` model, one dot per man.
>
> In [Figure 4.5](#fig-dfbetas-bmi), one man stands out. He has the largest BMI of all the men, 38.9, and he developed heart disease. With him, the BMI [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is 0.053, and without him it is 0.045. His [dfbeta](#def-dfbeta) from [`dfbeta()`](https://rdrr.io/r/stats/influence.measures.html) is 0.008, about the same as this change. One of 3142 men accounts for 15% of the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate).

> **NOTE:**
>
> **Example 4.6 (Counterexample: extreme but not influential)**
>
> Show R code
>
> ``` downlit
> highest_chol <- which.max(wcgs_complete$chol)
> c(
>   chol = wcgs_complete$chol[highest_chol],
>   chd = wcgs_complete$chd[highest_chol],
>   fitted = fitted(chd_individual)[[highest_chol]],
>   leverage_rank = rank(-hatvalues(chd_individual))[[highest_chol]],
>   dfbetas = standardized_dfbeta(chd_individual, "chol")[highest_chol]
> )
> #>          chol           chd        fitted leverage_rank  dfbetas.1351 
> #>   645.0000000     1.0000000     0.9154859     4.0000000     0.0520645
> ```
>
> The man with the highest cholesterol is far from the others, and his [leverage](#def-leverage-glm) is among the five largest. Yet his [dfbetas](#def-dfbetas) for cholesterol is only 0.05. The model gives him a high [predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) of heart disease, and he developed it, so taking him out changes the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) little.
>
> His cholesterol may still be a recording mistake, and the [Generalized Additive Models](../chapters/generalized-additive-models.llms.md) chapter leaves him out.

> **NOTE:**
>
> *Remark 4.1* (Check an influential observation, don’t delete it). A large [dfbetas](#def-dfbetas) is a reason to look, not a reason to delete. First check the record for mistakes. If the values are correct, keep the [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), and report how the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) changes without it.

# Summary of definitions and results

## Model fit and comparison

The [goodness of fit](#sec-gof) section has the details. The symbols are:

- $q$ is the number of distinct [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).
- $p$ is the number of $\beta$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).
- $\ell_{\mathrm{sat}}$ is the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model).

**Deviance test** ([def](#def-deviance-test))

$$D = 2{\mathopen{}\left(\ell_{\mathrm{sat}} - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} \ \dot{\sim} \ \chi^2(q - p) \tag{4.8}$$

**Hosmer-Lemeshow test** ([def](#def-hosmer-lemeshow); $g$ groups by predicted probability) $$X^2 = \sum_{c=1}^{g} \mathopen{}\left[\frac{(s_c - \hat{s}_c)^2}{\hat{s}_c} + \frac{\mathopen{}\left[(n_c - s_c) - (n_c - \hat{s}_c)\right]\mathclose{}^2}{n_c - \hat{s}_c}\right]\mathclose{} \ \dot{\sim} \ \chi^2(g-2) \tag{4.9}$$

**[Pearson chi-squared goodness-of-fit test](#def-pearson-chisq-logistic)**

$$X^2 = \sum_{k=1}^{q} {\mathopen{}\left(X_k\right)\mathclose{}}^{2} \ \dot{\sim} \ \chi^2(q - p) \tag{4.10}$$

**AIC and BIC** \[lower is better\] ([AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) [\[12\]](#ref-akaike1974new); [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) [\[13\]](#ref-schwarz1978estimating)), for a model with $p^{*}$ [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) (in [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), $p^{*}= p$)

$$\text{AIC} = -2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + 2 p^{*} \tag{4.11}$$

$$\text{BIC} = -2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} \tag{4.12}$$

**Likelihood ratio test** ([def](#def-lrt); for a [nested model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) with $p_0$ [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) and a larger one with $p_1$ — here $\ell_1$ and $\ell_0$ are the two fitted models’ [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), not the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model)’s)

$$\Lambda= 2{\mathopen{}\left(\ell_1(\hat{\theta}_1) - \ell_0(\hat{\theta}_0)\right)\mathclose{}} \tag{4.13}$$

Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that the smaller model is correct,

$$\Lambda\ \dot{\sim} \ \chi^2(p_1 - p_0) \tag{4.14}$$

by [Wilks’ theorem](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks).

## Residual-based diagnostics

We compute one [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ in the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [leverage](#def-leverage-glm) of pattern $k$ is $h_{k}$.

**[Response residual](#def-response-residual-logistic)**

$$\hat{\varepsilon}_k = {\bar{y}}_k - \hat{\pi}_k \tag{4.15}$$

**[Pearson residual](#def-pearson-residual)**

$$X_k = \frac{{\bar{y}}_k - \hat{\pi}_k}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left({\bar{y}}_k\right)\mathclose{}}} \tag{4.16}$$

**[Standardized Pearson residual](#def-standardized-pearson-residual)**

$$r_{P_k} = \frac{X_k}{\sqrt{1 - h_{k}}} \tag{4.17}$$

**[Deviance residual](#def-deviance-residual-logistic)**

$$d_k = \operatorname{sign}(y_k - n_k \hat{\pi}_k)
\sqrt{2 \mathopen{}\left[\ell_{\mathrm{sat}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k)\right]\mathclose{}}
\tag{4.18}$$

**[Standardized deviance residual](#def-standardized-deviance-residual)**

$$r_{D_k} = \frac{d_k}{\sqrt{1 - h_{k}}} \tag{4.19}$$

**[Cook’s distance](#def-cooks-distance-glm)**

$$D_k = \frac{{\mathopen{}\left(r_{P_k}\right)\mathclose{}}^{2}}{p} \cdot \frac{h_{k}}{1 - h_{k}} \tag{4.20}$$

**[Leverage](#def-leverage-glm)**: $h_{k}$ is the $k$-th [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of the [weighted hat matrix](#def-weighted-hat-matrix-glm):

$$\mathbf{H}
=
\underbrace{\mathbf{W}^{1/2}}_{q \times q}
\underbrace{\mathbf{X}}_{q \times p}
{\mathopen{}\left(\underbrace{{\mathbf{X}}^{\top} \mathbf{W} \mathbf{X}}_{p \times p}\right)\mathclose{}}^{-1}
\underbrace{{{\mathbf{X}}^{\top}}}_{p \times q} % <!-- check-macro-expansions: allow: this transpose is one factor of the hat matrix, not an inner product -->
\underbrace{\mathbf{W}^{1/2}}_{q \times q}
\tag{4.21}$$

Here $\mathbf{X}$ is the $q \times p$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) of the covariate patterns, and:

$$\underbrace{\mathbf{W}}_{q \times q} = {\operatorname{diag}\mathopen{}\left(n_k \hat{\pi}_k {\mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}\right)\mathclose{}} \tag{4.22}$$

# References

\[1\]

R. H. Rosenman, R. J. Brand, C. D. Jenkins, M. Friedman, R. Straus, and M. Wurm, “Coronary heart disease in the Western Collaborative Group Study: Final follow-up experience of 8 1/2 years,” *JAMA*, vol. 233, no. 8, pp. 872–877, 1975, doi: [10.1001/jama.1975.03260080034016](https://doi.org/10.1001/jama.1975.03260080034016).

\[2\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

\[3\]

D. M. Rocke, “Epi 204 lecture notes, Spring 2021.” University of California, Davis, 2021. Available: <https://dmrocke.ucdavis.edu/Class/EPI204-Spring-2021/EPI204-Spring-2021.html>

\[4\]

J. Starmer, “StatQuest with Josh Starmer.” YouTube channel. Available: <https://statquest.org/>

\[5\]

Wikipedia contributors, “Deviance (statistics) — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Deviance_(statistics)>

\[6\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[7\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[8\]

D. W. Hosmer and S. Lemeshow, “Goodness of fit tests for the multiple logistic regression model,” *Communications in Statistics — Theory and Methods*, vol. 9, no. 10, pp. 1043–1069, 1980, Available: <https://doi.org/10.1080/03610928008827941>

\[9\]

Wiktionary contributors, “Statistic — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/statistic>

\[10\]

Wikipedia contributors, “Hosmer–lemeshow test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Hosmer-Lemeshow_test>

\[11\]

D. W. Hosmer, T. Hosmer, S. Le Cessie, and S. Lemeshow, “A comparison of goodness-of-fit tests for the logistic regression model,” *Statistics in Medicine*, vol. 16, no. 9, pp. 965–980, 1997, Available: <https://doi.org/10.1002/(SICI)1097-0258(19970515)16:9%3C965::AID-SIM509%3E3.0.CO;2-O>

\[12\]

H. Akaike, “A new look at the statistical model identification,” *IEEE Transactions on Automatic Control*, vol. 19, no. 6, pp. 716–723, 1974, Available: <https://doi.org/10.1109/TAC.1974.1100705>

\[13\]

G. Schwarz, “Estimating the dimension of a model,” *The Annals of Statistics*, vol. 6, no. 2, pp. 461–464, 1978, Available: <https://doi.org/10.1214/aos/1176344136>

\[14\]

Wikipedia contributors, “Statistical model — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Statistical_model>

\[15\]

Wikipedia contributors, “Likelihood-ratio test — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Likelihood-ratio_test>

\[16\]

D. Pregibon, “Logistic regression diagnostics,” *The Annals of Statistics*, vol. 9, no. 4, pp. 705–724, 1981, Available: <https://doi.org/10.1214/aos/1176345513>

\[17\]

Wiktionary contributors, “Deviance — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/deviance>

\[18\]

Wiktionary contributors, “Residual — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/residual>

\[19\]

A. Gelman and Y.-S. Su, *arm: Data analysis using regression and multilevel/hierarchical models*. 2026. doi: [10.32614/CRAN.package.arm](https://doi.org/10.32614/CRAN.package.arm).

\[20\]

F. E. Harrell, *Regression modeling strategies: With applications to linear models, logistic regression, and survival analysis*, 2nd ed. Springer, 2015. doi: [10.1007/978-3-319-19425-7](https://doi.org/10.1007/978-3-319-19425-7).

Back to top
