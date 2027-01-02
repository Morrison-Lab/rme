# Other Link Functions for Binary Outcomes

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

With the [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn), [exponentials](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) of [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR). With a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function), they are [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR). With an [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function), the coefficients themselves are [risk differences](../chapters/binary-outcome-associations.llms.md#def-RD).

> **NOTE:**
>
> From the [Alternatives to Reporting Odds Ratios](../chapters/odds-ratio-alternatives.llms.md) chapter:
>
> - the [conditional risk difference](../chapters/odds-ratio-alternatives.llms.md#def-cond-rd) and the [conditional risk ratio](../chapters/odds-ratio-alternatives.llms.md#def-cond-rrr)
> - why [a logistic model has no single risk ratio](../chapters/odds-ratio-alternatives.llms.md#thm-logistic-rr-reference-risk)

# 1 Estimating risk ratios with a log link

> **NOTE:**
>
> **Definition 1.1 (Log-binomial model)**
>
> A **log-binomial model** is a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). Its [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) ${\operatorname{log}\mathopen{}\left\{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}}$ at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[1, Sec. 7.9, p. 172\]](#ref-dobson4e):
>
> $${\operatorname{log}\mathopen{}\left\{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right\}\mathclose{}} \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{1.1}$$

> **NOTE:**
>
> **Theorem 1.1 (In a log-binomial model, exponentiated coefficients are risk ratios)** In a [log-binomial model](#def-log-binomial-model), the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) that compares [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is:
>
> $$\text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> \tag{1.2}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \text{ϙ}_{\pi}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \frac{\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{\pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}
> && \text{(definition)}
> \\
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}{{\operatorname{exp}\mathopen{}\left\{\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}}
> && \text{(exponentiate the model equation)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(quotient of exponentials)}
> \\
> &= {\operatorname{exp}\mathopen{}\left\{(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{1.3}$$
>
> If $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ differ only by one unit of [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_j$, the last line is ${\operatorname{exp}\mathopen{}\left\{\beta_j\right\}\mathclose{}}$.

> **NOTE:**
>
> **Example 1.1 (Storage condition and embryogenic anthers)** The `anthers` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) hold the number of *Datura innoxia* anthers that became embryogenic under two storage conditions: an untreated [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) condition, and 48 hours at 3°C [\[1, Sec. 7.4.1, p. 159\]](#ref-dobson4e). As in Dobson and Barnett [\[1, Sec. 7.9, p. 173\]](#ref-dobson4e), we ignore the centrifuging force.
>
> Show R code
>
> ``` downlit
> data(anthers, package = "dobson")
> anthers_sum <- anthers |>
>   mutate(
>     storage = factor(storage, labels = c("Control", "Treatment"))
>   ) |>
>   summarize(.by = storage, y = sum(y), n = sum(n)) |>
>   mutate(risk = y / n)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > anthers_sum |>
> >   knitr::kable(
> >     digits = 3,
> >     col.names = c("Storage", "Embryogenic", "Total", "Proportion")
> >   )
> > ```
> >
> > | Storage   | Embryogenic | Total | Proportion |
> > |:----------|------------:|------:|-----------:|
> > | Control   |         164 |   309 |      0.531 |
> > | Treatment |         155 |   247 |      0.628 |
> >
> > Table 1.1: Embryogenic anthers by storage condition.
>
> We fit a [log-binomial model](#def-log-binomial-model) and a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) to the [counts](https://morrison-lab.github.io/sds/data.html#def-count) in [Table 1.1](#tbl-anthers-sum):
>
> Show R code
>
> ``` downlit
> anthers_glm_log <- glm(
>   formula = cbind(y, n - y) ~ storage,
>   data = anthers_sum,
>   family = binomial(link = "log")
> )
> anthers_glm_logit <- glm(
>   formula = cbind(y, n - y) ~ storage,
>   data = anthers_sum,
>   family = binomial(link = "logit")
> )
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > anthers_row <- function(fit, model, ratio) {
> >   limits <- confint.default(fit)["storageTreatment", ]
> >   data.frame(
> >     model = model,
> >     ratio = ratio,
> >     log_estimate = coef(fit)[["storageTreatment"]],
> >     estimate = exp(coef(fit)[["storageTreatment"]]),
> >     low = exp(limits[[1]]),
> >     high = exp(limits[[2]])
> >   )
> > }
> > anthers_links <- rbind(
> >   anthers_row(anthers_glm_log, "Log-binomial", "Risk ratio"),
> >   anthers_row(anthers_glm_logit, "Logistic", "Odds ratio")
> > )
> > anthers_links |>
> >   knitr::kable(
> >     digits = 3,
> >     col.names = c(
> >       "Model", "Ratio", "Coefficient", "exp(coefficient)",
> >       "95% CI, low", "95% CI, high"
> >     )
> >   )
> > ```
> >
> > | Model        | Ratio      | Coefficient | exp(coefficient) | 95% CI, low | 95% CI, high |
> > |:-------------|:-----------|------------:|-----------------:|------------:|-------------:|
> > | Log-binomial | Risk ratio |       0.168 |            1.182 |       1.026 |        1.363 |
> > | Logistic     | Odds ratio |       0.399 |            1.490 |       1.059 |        2.095 |
> >
> > Table 1.2: Treatment [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) from each model, exponentiated to a [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) with its 95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).
>
> By [Theorem 1.1](#thm-log-binomial-rr), the exponentiated [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [log-binomial model](#def-log-binomial-model) in [Table 1.2](#tbl-anthers-links) is a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR). It agrees with the [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) of the two [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) in [Table 1.1](#tbl-anthers-sum):
>
> $$\hat{\text{ϙ}}_{\pi}\approx \frac{0.628}{0.531} \approx 1.182
> \tag{1.4}$$
>
> The [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) gives the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for the same two proportions, 1.490, which is farther from 1 ([Figure 1.1](#fig-anthers-links)). Both models fit the two proportions exactly, because each has two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) for two groups.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > figure_text <- element_text(size = 14)
> >
> > ggplot(anthers_links) +
> >   aes(x = estimate, y = ratio, xmin = low, xmax = high) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   geom_pointrange() +
> >   scale_x_log10(breaks = seq(1, 2, by = 0.25)) +
> >   labs(x = "Ratio, treatment against control (log scale)", y = NULL) +
> >   theme(text = figure_text)
> > ```
> >
> > [![Two points with horizontal 95% confidence intervals, to the right of a dashed line at 1. The risk ratio from the log-binomial model is about 1.2, and the odds ratio from the logistic model is about 1.5 with a wider interval.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-8-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-8-1.png "Figure 1.1: Risk ratio and odds ratio for treatment against control storage, with 95% confidence intervals.")
> >
> > Figure 1.1: [Risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) and [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) for treatment against [control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) storage, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval).

> **NOTE:**
>
> *Remark 1.1* (Log-binomial models often fail to converge). A [log-binomial model](#def-log-binomial-model) needs $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \leq 0$ at every [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), because a [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) cannot be positive. A [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) can take any sign, so a [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) needs no such condition. So software often fails to [converge](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) on a log-binomial model [\[1, Sec. 7.9, p. 172\]](#ref-dobson4e).

> **NOTE:**
>
> *Remark 1.2* (A Poisson model as the fallback). If a [log-binomial model](#def-log-binomial-model) does not [converge](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence), a common fallback keeps the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) and changes the [outcome distribution](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution) to [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson). A Poisson [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) can be any positive number, so a [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) can exceed 1 without a warning. This substitution changes the model’s *structure*, not only the way we fit the model.

# 2 Modified Poisson regression

> **NOTE:**
>
> **Definition 2.1 (Modified Poisson regression)**
>
> **Modified Poisson regression** is an [estimation](https://morrison-lab.github.io/sds/estimation.html#def-estimator) method that fits a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) to a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var), and reports robust (“sandwich”) [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) instead of the ones that assume a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) [\[2\]](#ref-zou2004modified), [\[3\]](#ref-wikipedia_poisson_regression).

> **NOTE:**
>
> *Remark 2.1* (Poisson standard errors are too large for a binary outcome).
>
> A [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) with mean $\pi$ has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\pi$. A [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with the same mean has variance $\pi\cdot (1 - \pi)$, which is smaller. So the Poisson [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) are too large for a binary outcome, and the gap grows with the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi). [Robust standard errors](../chapters/overdispersion-excess-zeros.llms.md#def-robust-se) use the spread of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) instead of the Poisson variance.
>
> The [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) do not change. Each exponentiated coefficient estimates a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) if the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is right.

> **NOTE:**
>
> **Example 2.1 (Risk ratios for behavior pattern in the WCGS)** We fit three models of coronary heart disease on behavior pattern and age to the `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), all with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function). [`geepack::geeglm()`](https://rdrr.io/pkg/geepack/man/geeglm.html) reports robust [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) when each person is their own cluster.
>
> Show R code
>
> ``` downlit
> wcgs_rr <- wcgs |>
>   mutate(
>     across(where(is.labelled), haven::as_factor),
>     dibpat = relevel(dibpat, ref = "Type B"),
>     chd = as.integer(chd69 == "Yes"),
>     person = row_number()
>   )
>
> rr_log_binomial <- glm(
>   chd ~ dibpat + age,
>   family = binomial(link = "log"),
>   data = wcgs_rr,
>   start = c(log(mean(wcgs_rr$chd)), 0, 0)
> )
> rr_poisson <- glm(
>   chd ~ dibpat + age,
>   family = poisson(link = "log"),
>   data = wcgs_rr
> )
> rr_modified <- geepack::geeglm(
>   chd ~ dibpat + age,
>   family = poisson(link = "log"),
>   id = person,
>   data = wcgs_rr
> )
> stopifnot(rr_log_binomial$converged, rr_poisson$converged)
>
> rr_row <- function(fit, model) {
>   est <- unname(coef(fit)["dibpatType A"])
>   se <- summary(fit)$coefficients["dibpatType A", 2]
>   data.frame(
>     model = model,
>     rr = exp(est),
>     se = se,
>     low = exp(est - qnorm(0.975) * se),
>     high = exp(est + qnorm(0.975) * se)
>   )
> }
> rr_models <- rbind(
>   rr_row(rr_log_binomial, "Log-binomial"),
>   rr_row(rr_poisson, "Poisson"),
>   rr_row(rr_modified, "Modified Poisson")
> )
> rr_models
> ```
>
> In [Figure 2.1](#fig-modified-poisson-wcgs), the three [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) agree to two digits. The [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) risk ratio is 0.136 from the [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg), and 0.130 from the modified Poisson model. The log-binomial model gives 0.130.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > figure_text <- element_text(size = 14)
> >
> > rr_models |>
> >   mutate(model = factor(model, levels = rev(model))) |>
> >   ggplot() +
> >   aes(x = rr, y = model, xmin = low, xmax = high) +
> >   geom_vline(xintercept = 1, linetype = "dashed") +
> >   geom_pointrange() +
> >   scale_x_log10(breaks = seq(1, 3, by = 0.5)) +
> >   labs(x = "Risk ratio, Type A against Type B (log scale)", y = NULL) +
> >   theme(text = figure_text)
> > ```
> >
> > [![Three points with horizontal 95% confidence intervals, one for each model. All three points sit at a risk ratio of about 2.1. The Poisson interval is slightly wider than the log-binomial and modified Poisson intervals, which look the same.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-10-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-10-1.png "Figure 2.1: Age-adjusted risk ratios of coronary heart disease for Type A against Type B behavior, with 95% confidence intervals. The horizontal axis is logarithmic, so that each estimate sits in the middle of its interval,  and its tick marks are half a unit apart, which keeps the numbers from crowding.")
> >
> > Figure 2.1: Age-adjusted [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) of coronary heart disease for Type A against Type B behavior, with 95% [confidence intervals](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval). The horizontal axis is [logarithmic](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log), so that each estimate sits in the middle of its interval, and its tick marks are half a unit apart, which keeps the numbers from crowding.

> **NOTE:**
>
> **Theorem 2.1 (The Poisson variance of a log risk ratio is the log-binomial variance plus 1 over each group size)** There are two groups of people, group 1 and group 0. Suppose that a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) is [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) between people, and that group $g$ has ${n_{g}}$ people. Suppose that $s_g$ people in group $g$ have the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event), and that each group has people with the event and people without it. Fit a [log-binomial model](#def-log-binomial-model) and a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) with the group as the only [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors). Both models [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the same [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) $\hat{\pi}_g = s_g / {n_{g}}$ in each group. Let $V_{\text{B}}$ and $V_{\text{P}}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) from the log-binomial model and from the [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg). The [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) variance $V_{\text{P}}$ is the log-binomial variance $V_{\text{B}}$ plus 1 divided by the size of each group:
>
> $$V_{\text{P}} = V_{\text{B}} + \frac{1}{{n_{1}}} + \frac{1}{{n_{0}}} \tag{2.1}$$

> **NOTE:**
>
> *Proof*. Let $\eta_g$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in group $g$. Each group has its own $\eta_g$, so each group can be [fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) alone.
>
> The [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) comes first. A person with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y$ adds $y\eta_g - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{y!\right\}\mathclose{}}$ to the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik). The last term is 0, because $y$ is 0 or 1. Add over the ${n_{g}}$ people:
>
> $$\ell_{\text{P}}(\eta_g) = s_g \eta_g - {n_{g}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} \tag{2.2}$$
>
> The [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) is the [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) [Equation 2.2](#eq-prf-poisson-rr-llik):
>
> $$\ell'_{\text{P}}(\eta_g) = s_g - {n_{g}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} \tag{2.3}$$
>
> The score is 0 when ${\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} = s_g / {n_{g}}$, so the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) risk is $\hat{\pi}_g = s_g / {n_{g}}$. The [observed information](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) is the negative of the derivative of the score, at the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> I_{\text{P}, g}
> &= {n_{g}} \hat{\pi}_g
> && \text{(differentiate, then negate)}
> \\ &= s_g
> && \text{(definition of } \hat{\pi}_g \text{)}
> \end{aligned}
> \tag{2.4}$$
>
> The [log-binomial model](#def-log-binomial-model) comes second. A person with the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) adds $\eta_g$ to the log-likelihood, and a person without it adds ${\operatorname{log}\mathopen{}\left\{1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right\}\mathclose{}}$:
>
> $$\ell_{\text{B}}(\eta_g) = s_g \eta_g + \mathopen{}\left({n_{g}} - s_g\right)\mathclose{} {\operatorname{log}\mathopen{}\left\{1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right\}\mathclose{}} \tag{2.5}$$
>
> The [chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule) gives the score:
>
> $$\ell'_{\text{B}}(\eta_g) = s_g - \mathopen{}\left({n_{g}} - s_g\right)\mathclose{} \frac{{\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}{1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}} \tag{2.6}$$
>
> Set the score to 0 and solve for ${\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}$:
>
> $$\begin{aligned}
> \mathopen{}\left({n_{g}} - s_g\right)\mathclose{} \frac{{\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}{1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}} &= s_g % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> && \text{(set the score to 0)}
> \\ \mathopen{}\left({n_{g}} - s_g\right)\mathclose{} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} &= s_g \mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> && \text{(multiply by } 1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} \text{)}
> \\ {n_{g}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} - s_g {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} &= s_g - s_g {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}
> && \text{(distribute)}
> \\ {n_{g}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} &= s_g
> && \text{(add } s_g {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} \text{)}
> \\ {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} &= \frac{s_g}{{n_{g}}}
> && \text{(divide by } {n_{g}} \text{)}
> \end{aligned}
> \tag{2.7}$$
>
> The estimated risk is $\hat{\pi}_g$ again. The [quotient rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-quotient-rule) gives the derivative of the [fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) in [Equation 2.6](#eq-prf-logbin-rr-score):
>
> $$\begin{aligned}
> \frac{d }{d \eta_g} \frac{{\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}{1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} \mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right)\mathclose{} + {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}{\mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right)\mathclose{}^2} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(quotient rule)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} + {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}{\mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right)\mathclose{}^2} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(distribute)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}}{\mathopen{}\left(1 - {\operatorname{exp}\mathopen{}\left\{\eta_g\right\}\mathclose{}}\right)\mathclose{}^2} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(subtract the equal products)}
> \end{aligned}
> \tag{2.8}$$
>
> The observed information uses [Equation 2.8](#eq-prf-logbin-rr-quotient) at the estimate:
>
> $$\begin{aligned}
> I_{\text{B}, g}
> &= \mathopen{}\left({n_{g}} - s_g\right)\mathclose{} \frac{\hat{\pi}_g}{\mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{}^2} % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\ &\quad \text{(differentiate, then negate)}
> \\ &= {n_{g}} \mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} \frac{\hat{\pi}_g}{\mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{}^2} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(definition of } \hat{\pi}_g \text{)}
> \\ &= \frac{{n_{g}} \hat{\pi}_g}{1 - \hat{\pi}_g}
> \\ &\quad \text{(divide top and bottom by } 1 - \hat{\pi}_g \text{)}
> \\ &= \frac{s_g}{1 - \hat{\pi}_g}
> \\ &\quad \text{(definition of } \hat{\pi}_g \text{)}
> \end{aligned}
> \tag{2.9}$$
>
> Each score gets smaller as $\eta_g$ rises, so the value that makes it 0 is the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle).
>
> The estimated [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of each group’s log risk is 1 divided by the observed information. Call it $V_{\text{P}, g}$ for the Poisson model and $V_{\text{B}, g}$ for the log-binomial model:
>
> $$\begin{aligned}
> V_{\text{B}, g}
> &= \frac{1 - \hat{\pi}_g}{s_g}
> && \text{(invert the information)}
> \\ &= \frac{1}{s_g} - \frac{\hat{\pi}_g}{s_g}
> && \text{(split the fraction)}
> \\ &= \frac{1}{s_g} - \frac{1}{{n_{g}}}
> && \text{(definition of } \hat{\pi}_g \text{)}
> \\ &= V_{\text{P}, g} - \frac{1}{{n_{g}}}
> && \text{(invert the Poisson information)}
> \end{aligned}
> \tag{2.10}$$
>
> The log [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two log risks. The groups are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the [variance of the difference](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the two variances:
>
> $$\begin{aligned}
> V_{\text{P}}
> &= V_{\text{P}, 1} + V_{\text{P}, 0}
> \\ &\quad \text{(add the variances)}
> \\ &= V_{\text{B}, 1} + \frac{1}{{n_{1}}} + V_{\text{B}, 0} + \frac{1}{{n_{0}}}
> \\ &\quad \text{(substitute for each group)}
> \\ &= V_{\text{B}, 1} + V_{\text{B}, 0} + \frac{1}{{n_{1}}} + \frac{1}{{n_{0}}}
> \\ &\quad \text{(reorder)}
> \\ &= V_{\text{B}} + \frac{1}{{n_{1}}} + \frac{1}{{n_{0}}}
> \\ &\quad \text{(add the variances)}
> \end{aligned}
> \tag{2.11}$$

> **NOTE:**
>
> **Example 2.2 (The extra variance for behavior pattern in the WCGS)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > binomial_log <- binomial(link = "log")
> > poisson_log <- poisson(link = "log")
> > # a small tolerance, so that the standard errors match the formula closely
> > tight_control <- glm.control(epsilon = 1e-12)
> > crude_log_binomial <- glm(
> >   chd ~ dibpat,
> >   family = binomial_log,
> >   control = tight_control,
> >   data = wcgs_rr
> > )
> > crude_poisson <- glm(
> >   chd ~ dibpat,
> >   family = poisson_log,
> >   control = tight_control,
> >   data = wcgs_rr
> > )
> > crude_modified <- geepack::geeglm(
> >   chd ~ dibpat,
> >   family = poisson_log,
> >   id = person,
> >   data = wcgs_rr
> > )
> > stopifnot(crude_log_binomial$converged, crude_poisson$converged)
> >
> > type_n <- table(wcgs_rr$dibpat)
> > extra_variance <- sum(1 / type_n)
> > crude_coef <- coef(crude_poisson)
> > crude_rr <- exp(crude_coef[["dibpatType A"]])
> > variance_of <- function(fit) {
> >   fit_summary <- summary(fit)
> >   fit_summary$coefficients["dibpatType A", 2]^2
> > }
> > crude_variances <- tibble::tribble(
> >   ~model, ~fit,
> >   "Log-binomial", crude_log_binomial,
> >   "Poisson", crude_poisson,
> >   "Modified Poisson", crude_modified
> > ) |>
> >   dplyr::mutate(variance = purrr::map_dbl(fit, variance_of)) |>
> >   dplyr::select(model, variance)
> > variance_gap <- diff(crude_variances$variance)[1]
> > stopifnot(abs(variance_gap - extra_variance) < 1e-6)
> > extra_share <- extra_variance / crude_variances$variance[2]
> > variance_headings <- c("Model", "Estimated variance")
> > knitr::kable(crude_variances, digits = 5, col.names = variance_headings)
> > ```
> >
> > | Model            | Estimated variance |
> > |:-----------------|-------------------:|
> > | Log-binomial     |            0.01701 |
> > | Poisson          |            0.01828 |
> > | Modified Poisson |            0.01701 |
> >
> > Table 2.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) of coronary heart disease for Type A against Type B behavior in the WCGS, from three models with a [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function).
>
> We refit the three models in [Example 2.1](#exm-modified-poisson-wcgs) without age, so that behavior pattern is the only [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors), as [Theorem 2.1](#thm-poisson-rr-variance) assumes. All three give a [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) of 2.22. The WCGS has 1,589 men with Type A behavior and 1,565 men with Type B behavior. According to [Theorem 2.1](#thm-poisson-rr-variance), the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is larger than the log-binomial variance by:
>
> $$\frac{1}{1589} + \frac{1}{1565} = 0.00127
> \tag{2.12}$$
>
> The first two variances in [Table 2.1](#tbl-poisson-rr-variance) have that [difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference). The [modified Poisson](#def-modified-poisson) variance equals the log-binomial variance to five decimal places.
>
> The extra variance is only 7% of the Poisson variance here, because heart disease is rare in both groups. For groups of the same sizes with higher [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), the extra variance would stay the same and the log-binomial variance would be smaller.

> **NOTE:**
>
> **Corollary 2.1 (The robust variance of a log risk ratio is the log-binomial variance)** In the setting of [Theorem 2.1](#thm-poisson-rr-variance), let $V_{\text{R}}$ be the [robust variance](../chapters/overdispersion-excess-zeros.llms.md#def-sandwich-variance) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) from [modified Poisson regression](#def-modified-poisson). The robust variance $V_{\text{R}}$ is the same number as the log-binomial [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $V_{\text{B}}$:
>
> $$V_{\text{R}} = V_{\text{B}} \tag{2.13}$$

> **NOTE:**
>
> *Proof*. Let $S_g$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) in group $g$. A person with the [event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) has the residual $1 - \hat{\pi}_g$, and a person without it has the residual $-\hat{\pi}_g$:
>
> $$\begin{aligned}
> S_g
> &= s_g {\mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{}}^{2} + \mathopen{}\left({n_{g}} - s_g\right)\mathclose{} \hat{\pi}_g^2 % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\ &\quad \text{(add the squared residuals)}
> \\ &= {n_{g}} \hat{\pi}_g {\mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{}}^{2} + \mathopen{}\left({n_{g}} - {n_{g}} \hat{\pi}_g\right)\mathclose{} \hat{\pi}_g^2 % <!-- check-macro-expansions: allow: a number of non-events, not a deviation -->
> \\ &\quad \text{(substitute } s_g = {n_{g}} \hat{\pi}_g \text{)}
> \\ &= {n_{g}} \hat{\pi}_g {\mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{}}^{2} + {n_{g}} \mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} \hat{\pi}_g^2 % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(factor out } {n_{g}} \text{)}
> \\ &= {n_{g}} \hat{\pi}_g \mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} \mathopen{}\left\{\mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} + \hat{\pi}_g\right\}\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(factor out } {n_{g}} \hat{\pi}_g \mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} \text{)} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &= {n_{g}} \hat{\pi}_g \mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(add inside the braces)}
> \\ &= s_g \mathopen{}\left(1 - \hat{\pi}_g\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(substitute } {n_{g}} \hat{\pi}_g = s_g \text{)}
> \end{aligned}
> \tag{2.14}$$
>
> [Theorem: The robust variance of a two-group log rate ratio is a sum of one term per group](../chapters/overdispersion-excess-zeros.llms.md#thm-robust-two-group) gives the [robust variance](../chapters/overdispersion-excess-zeros.llms.md#def-sandwich-variance) of a [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) with two groups. Its proof is in the later chapter [Overdispersion and Excess Zeros](../chapters/overdispersion-excess-zeros.llms.md). The sum of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) in group $g$ is $s_g$, so each group adds $S_g / s_g^2$:
>
> $$\begin{aligned}
> V_{\text{R}}
> &= \frac{S_1}{s_1^2} + \frac{S_0}{s_0^2}
> \\ &\quad \text{(robust variance for two groups)}
> \\ &= \frac{s_1 \mathopen{}\left(1 - \hat{\pi}_1\right)\mathclose{}}{s_1^2} + \frac{s_0 \mathopen{}\left(1 - \hat{\pi}_0\right)\mathclose{}}{s_0^2} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> \\ &\quad \text{(substitute } S_1 \text{ and } S_0 \text{)}
> \\ &= \frac{1 - \hat{\pi}_1}{s_1} + \frac{1 - \hat{\pi}_0}{s_0}
> \\ &\quad \text{(} s_g / s_g^2 = 1 / s_g \text{ in each group)}
> \\ &= V_{\text{B}, 1} + V_{\text{B}, 0}
> \\ &\quad \text{(log-binomial variance of each group)}
> \\ &= V_{\text{B}}
> \\ &\quad \text{(add the variances)}
> \end{aligned}
> \tag{2.15}$$
>
> In the fourth line, $V_{\text{B}, g}$ is the log-binomial [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in group $g$. The first line of [Equation 2.10](#eq-prf-poisson-rr-group) gives it.

> **NOTE:**
>
> **Example 2.3 (The robust variance for behavior pattern in the WCGS)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > robust_terms <- wcgs_rr |>
> >   dplyr::mutate(residual = chd - fitted(crude_poisson)) |>
> >   dplyr::summarize(
> >     .by = dibpat,
> >     men = dplyr::n(),
> >     events = sum(chd),
> >     squares = sum(residual^2)
> >   ) |>
> >   dplyr::mutate(term = squares / events^2)
> > robust_by_hand <- sum(robust_terms$term)
> > stopifnot(
> >   abs(robust_by_hand - crude_variances$variance[1]) < 1e-6,
> >   abs(robust_by_hand - crude_variances$variance[3]) < 1e-6
> > )
> > term_headings <- c("Behavior", "Men", "Events", "Sum of squared residuals", "Term")
> > term_digits <- c(0, 0, 0, 2, 5)
> > knitr::kable(
> >   robust_terms,
> >   digits = term_digits,
> >   col.names = term_headings
> > )
> > ```
> >
> > | Behavior |  Men | Events | Sum of squared residuals |    Term |
> > |:---------|-----:|-------:|-------------------------:|--------:|
> > | Type A   | 1589 |    178 |                   158.06 | 0.00499 |
> > | Type B   | 1565 |     79 |                    75.01 | 0.01202 |
> >
> > Table 2.2: The [robust variance](../chapters/overdispersion-excess-zeros.llms.md#def-sandwich-variance) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) of coronary heart disease in the WCGS, as one term per behavior pattern: the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squared](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) divided by the [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) of the [number of events](https://morrison-lab.github.io/sds/data.html#def-count).
>
> [Table 2.2](#tbl-modified-poisson-variance) computes the [robust variance](../chapters/overdispersion-excess-zeros.llms.md#def-sandwich-variance) by hand, for the [modified Poisson model](#def-modified-poisson) of [Example 2.2](#exm-poisson-rr-variance). The two terms add to 0.01701. According to [Corollary 2.1](#cor-modified-poisson-variance), this [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is the log-binomial [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance), which is 0.01701 in [Table 2.1](#tbl-poisson-rr-variance).
>
> The models in [Example 2.1](#exm-modified-poisson-wcgs) also contain age, so [Corollary 2.1](#cor-modified-poisson-variance) does not cover them. There the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the [log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR) is 0.1304 from the [log-binomial model](#def-log-binomial-model) and 0.1303 from the modified Poisson model.

# 3 Estimating risk differences with an identity link

> **NOTE:**
>
> **Definition 3.1 (Additive risk model)**
>
> An **additive risk model** is a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with an [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function). Its [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ at [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ is a [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) [\[4, Sec. 5.5.3, p. 186\]](#ref-vittinghoff2e):
>
> $$\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{3.1}$$

> **NOTE:**
>
> **Theorem 3.1 (In an additive risk model, coefficients are risk differences)** In an [additive risk model](#def-additive-risk-model), the [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is:
>
> $$\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> \tag{3.2}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \pi(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} - \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(model equation)}
> \\
> &= (\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(factor out } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\text{)}
> \end{aligned}
> \tag{3.3}$$
>
> If $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ differ only by one unit of [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) $x_j$, the last line is $\beta_j$.

> **NOTE:**
>
> **Example 3.1 (Risk differences for behavior pattern in the WCGS)** We fit a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) and an [additive risk model](#def-additive-risk-model) to the grouped `wcgs` [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set), each with an [interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) between behavior pattern and age:
>
> Show R code
>
> ``` downlit
> wcgs_glm_logit_link <- glm(
>   formula = cbind(x, `n - x`) ~ dibpat * age,
>   data = chd_grouped_data,
>   family = binomial(link = "logit")
> )
> wcgs_glm_identity_link <- glm(
>   formula = cbind(x, `n - x`) ~ dibpat * age,
>   data = chd_grouped_data,
>   family = binomial(link = "identity")
> )
> stopifnot(wcgs_glm_logit_link$converged, wcgs_glm_identity_link$converged)
> wcgs_rd <- coef(wcgs_glm_identity_link)
> ```
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_glm_identity_link |>
> >   summary() |>
> >   coef() |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > |                  | Estimate | Std. Error | z value | Pr(\>\|z\|) |
> > |:-----------------|---------:|-----------:|--------:|------------:|
> > | (Intercept)      |  -0.0826 |     0.0489 | -1.6872 |      0.0916 |
> > | dibpatType A     |  -0.1374 |     0.0800 | -1.7163 |      0.0861 |
> > | age              |   0.0029 |     0.0011 |  2.6528 |      0.0080 |
> > | dibpatType A:age |   0.0042 |     0.0018 |  2.3618 |      0.0182 |
> >
> > Table 3.1: [Coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) of the [additive risk model](#def-additive-risk-model) for coronary heart disease in the WCGS.
>
> By [Theorem 3.1](#thm-additive-risk-rd) and [Table 3.1](#tbl-wcgs-identity), the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) between Type A and Type B behavior at age $a$ is:
>
> $$\hat{\pi}(\text{Type A}, a) - \hat{\pi}(\text{Type B}, a) = -0.1374 + 0.0042 \cdot a
> \tag{3.4}$$
>
> This [risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) is 3.0 [percentage points](https://en.wikipedia.org/wiki/Percentage_point) at age 40, and 9.3 at age 55. [Figure 3.1](#fig-wcgs-links) shows that the two models give nearly the same [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) over the ages in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > figure_text <- element_text(size = 14)
> >
> > chd_grouped_data |>
> >   mutate(
> >     Logistic = fitted(wcgs_glm_logit_link),
> >     `Additive risk` = fitted(wcgs_glm_identity_link)
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = c("Logistic", "Additive risk"),
> >     names_to = "Model",
> >     values_to = "risk"
> >   ) |>
> >   ggplot() +
> >   aes(x = age, y = risk) +
> >   geom_point(aes(y = x / n), color = "gray50") +
> >   geom_line(aes(color = Model, linetype = Model), linewidth = 1) +
> >   facet_wrap(~dibpat) +
> >   scale_y_continuous(labels = scales::percent) +
> >   labs(x = "Age (years)", y = "Risk of coronary heart disease") +
> >   theme(text = figure_text)
> > ```
> >
> > [![Risk of coronary heart disease by age, 39 to 59, in two panels. Type B risk rises from about 3 to 9 percent and Type A risk from about 5 to 20 percent. In each panel the straight line of the additive risk model and the slight curve of the logistic model nearly overlap, and the observed proportions scatter around both.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-14-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-14-1.png "Figure 3.1: Fitted risk of coronary heart disease by age and behavior pattern from the two models, with the observed proportions as points.")
> >
> > Figure 3.1: [Fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of coronary heart disease by age and behavior pattern from the two models, with the observed [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) as points.
>
> The [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the two models also look alike in [Figure 3.2](#fig-diagnostics-glm1): compare [Figure 3.2 (a)](#fig-diagnostics-glm1-logit) with [Figure 3.2 (b)](#fig-diagnostics-glm1-identity).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggfortify)
> > wcgs_glm_logit_link |>
> >   autoplot(which = 1, ncol = 1) +
> >   facet_wrap(~dibpat)
> > ```
> >
> > [![Residuals against predicted log odds, one panel for each behavior pattern. The points scatter around zero, mostly between -2 and 2, with no clear trend.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-15-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-15-1.png "Figure 3.2 (a): Logit link")
> >
> > \(a\) [Logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) [link](../chapters/Intro-to-GLMs.llms.md#def-link-function)
> >
> > Show R code
> >
> > ``` downlit
> > wcgs_glm_identity_link |>
> >   autoplot(which = 1, ncol = 1) +
> >   facet_wrap(~dibpat)
> > ```
> >
> > [![Residuals against predicted risk, one panel for each behavior pattern. The points scatter around zero in nearly the same arrangement as in the logit panel.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-16-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-16-1.png "Figure 3.2 (b): Identity link")
> >
> > \(b\) [Identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function)
> >
> > Figure 3.2: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) against [predicted values](../chapters/Linear-models-overview.llms.md#def-predicted-value) for the two `wcgs` models.

> **NOTE:**
>
> **Example 3.2 (A straight line that passes 100% (counterexample))** The [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi) in the flour beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) run from 10% to 100%, so a straight line fits them badly. [`glm()`](https://rdrr.io/r/stats/glm.html) finds no valid starting values for the [additive risk model](#def-additive-risk-model) here, so we fit the line with [`lm()`](https://rdrr.io/r/stats/lm.html) instead. Each dose is weighted by its number of beetles:
>
> Show R code
>
> ``` downlit
> beetles_glm_grouped <- glm(
>   formula = cbind(died, survived) ~ dose,
>   data = beetles,
>   family = binomial(link = "logit")
> )
> beetles_line <- lm(pct ~ dose, data = beetles, weights = n)
> ```
>
> At the highest dose, the line gives a [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of 109%, which is impossible. The [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) stays below 100%. It is closer to the observed [proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) at 5 of the 8 doses ([Figure 3.3](#fig-diagnostics-beetles)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > figure_text <- element_text(size = 14)
> >
> > beetles |>
> >   mutate(
> >     `Logistic model` = pct - fitted(beetles_glm_grouped),
> >     `Straight line` = pct - fitted(beetles_line)
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = c("Logistic model", "Straight line"),
> >     names_to = "model",
> >     values_to = "residual"
> >   ) |>
> >   ggplot() +
> >   aes(x = dose, y = residual) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_segment(aes(xend = dose, yend = 0)) +
> >   geom_point(size = 2) +
> >   facet_wrap(~model) +
> >   scale_y_continuous(labels = scales::percent) +
> >   labs(
> >     x = "Log10 dose of carbon disulphide (mg/L)",
> >     y = "Observed minus fitted mortality"
> >   ) +
> >   theme(text = figure_text)
> > ```
> >
> > [![Observed minus fitted mortality at eight doses, for the logistic model and the straight line. The straight line's residuals are negative at the second to fourth doses, positive at the next three, up to 13 percentage points, and about -9 percentage points at the highest dose.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-19-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-19-1.png "Figure 3.3: Residuals of the two models for the flour beetle mortality proportions.")
> >
> > Figure 3.3: [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of the two models for the flour beetle mortality [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion).

# 4 Quasibinomial

> **NOTE:**
>
> **Definition 4.1 (Quasibinomial regression)**
>
> **Quasibinomial regression** has the [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) $\pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$ of a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression), and multiplies the [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$ by a dispersion factor $\theta> 0$. At a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ with ${n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}}$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), the number $Y$ of observations with [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) 1 has this variance [\[1, p. 167\]](#ref-dobson4e):
>
> $${{\operatorname{Var}\mathopen{}\left(Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}} = \theta\cdot {n_{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}} \cdot \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \cdot {\mathopen{}\left(1 - \pi(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}}
> \tag{4.1}$$
>
> It does not assume a complete [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) for $Y$, so it has no [likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik). It [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ with the [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) estimate $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$. Its estimate $\hat{\theta}$ is the [Pearson chi-squared statistic](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm) divided by the number of covariate patterns minus the number of coefficients. Its [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of each $\hat{\beta}_j$ is the logistic regression one multiplied by $\sqrt{\hat{\theta}}$.

> **NOTE:**
>
> **Example 4.1 (Quasibinomial standard errors for the flour beetles)** The flour beetle [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have 8 doses, and a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) with the dose as its [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) has two [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). We fit [quasibinomial regression](#def-quasibinomial) with the same [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) and covariate:
>
> Show R code
>
> ``` downlit
> beetles_binomial <- glm(
>   formula = cbind(died, survived) ~ dose,
>   data = beetles,
>   family = binomial
> )
> beetles_quasi <- update(beetles_binomial, family = quasibinomial)
> stopifnot(beetles_binomial$converged, beetles_quasi$converged)
> quasi_theta <- summary(beetles_quasi)$dispersion
> quasi_theta
> #> [1] 1.67114
> ```
>
> The [Pearson chi-squared statistic](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm) gives the same dispersion [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate):
>
> $$\begin{aligned}
> \hat{\theta}
> &= \frac{10.03}{8 - 2}
> && \text{(substitute)}
> \\
> &= \frac{10.03}{6}
> && \text{(subtract)}
> \\
> &\approx 1.67
> && \text{(divide)}
> \end{aligned}
> \tag{4.2}$$
>
> So the [standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) of the dose coefficient becomes:
>
> $$\begin{aligned}
> \sqrt{\hat{\theta}} \cdot 2.91
> &\approx 1.29 \cdot 2.91
> && \text{(take the square root)}
> \\
> &\approx 3.76
> && \text{(multiply)}
> \end{aligned}
> \tag{4.3}$$
>
> The two models have the same [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value), but the quasibinomial [confidence band](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) is wider ([Figure 4.1](#fig-quasibinomial-beetles)).
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > figure_text <- element_text(size = 14)
> >
> > dose_range <- range(beetles$dose)
> > dose_values <- seq(dose_range[1], dose_range[2], length.out = 200)
> > quasi_grid <- tibble::tibble(dose = dose_values)
> > quasi_fit <- predict(beetles_binomial, newdata = quasi_grid, se.fit = TRUE)
> > z_mult <- qnorm(0.975)
> > t_mult <- qt(0.975, df = quasi_df) * sqrt(quasi_theta)
> > half_quasi <- quasi_grid |>
> >   dplyr::mutate(half = t_mult * quasi_fit$se.fit)
> > half_binomial <- quasi_grid |>
> >   dplyr::mutate(half = z_mult * quasi_fit$se.fit)
> > band_colors <- c(Quasibinomial = "#56B4E9", Binomial = "#D55E00")
> > quasi_bands <- dplyr::bind_rows(
> >   Quasibinomial = half_quasi,
> >   Binomial = half_binomial,
> >   .id = "Model"
> > ) |>
> >   dplyr::mutate(
> >     eta = rep(quasi_fit$fit, times = 2),
> >     risk = plogis(eta),
> >     lower = plogis(eta - half),
> >     upper = plogis(eta + half),
> >     Model = forcats::fct_inorder(Model)
> >   )
> > ggplot(quasi_bands) +
> >   aes(x = dose) +
> >   geom_ribbon(aes(ymin = lower, ymax = upper, fill = Model), alpha = 0.5) +
> >   geom_line(aes(y = risk)) +
> >   geom_point(aes(y = pct), data = beetles) +
> >   scale_y_continuous(labels = scales::percent) +
> >   scale_fill_manual(values = band_colors) +
> >   labs(
> >     x = "Log10 dose of carbon disulphide (mg/L)",
> >     y = "Beetles killed",
> >     fill = "95% confidence band"
> >   ) +
> >   theme(text = figure_text)
> > ```
> >
> > [![Proportion of beetles killed against dose, with an S-shaped fitted curve. The curve rises from about 6 percent to about 98 percent. The quasibinomial confidence band surrounds the narrower binomial band.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-22-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-22-1.png "Figure 4.1: Fitted risk of death for the flour beetles (curve) and proportions of the beetles that died (dots), with 95% confidence bands from binomial and quasibinomial regression.")
> >
> > Figure 4.1: [Fitted](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) of death for the flour beetles (curve) and [proportions](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) of the beetles that died (dots), with 95% [confidence bands](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) from [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) and [quasibinomial regression](#def-quasibinomial).

> **NOTE:**
>
> **Example 4.2 (A better link function removes the extra variation (counterexample))** A large dispersion [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) can also come from a wrong [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) or a missing [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) [\[1, p. 167\]](#ref-dobson4e). For the flour beetles, we replace the [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn) with the [complementary log-log link](../chapters/Intro-to-GLMs.llms.md#def-cloglog-link):
>
> Show R code
>
> ``` downlit
> quasi_cloglog <- quasibinomial(link = "cloglog")
> beetles_quasi_cloglog <- glm(
>   formula = cbind(died, survived) ~ dose,
>   data = beetles,
>   family = quasi_cloglog
> )
> stopifnot(beetles_quasi_cloglog$converged)
> cloglog_theta <- summary(beetles_quasi_cloglog)$dispersion
> c(logit = quasi_theta, cloglog = cloglog_theta)
> #>    logit  cloglog 
> #> 1.671141 0.549114
> ```
>
> The dispersion estimate falls from 1.67 to 0.55. So these [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) show no extra [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) once the link fits, and wider [standard errors](https://morrison-lab.github.io/sds/estimation.html#def-SE) would hide a problem with the curve. [Figure 4.2](#fig-quasibinomial-wrong-link) shows the problem: the [Pearson residuals](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) of the [logit](../chapters/binary-outcome-associations.llms.md#def-logit-fn) model follow a curve.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > figure_text <- element_text(size = 14)
> >
> > beetles |>
> >   dplyr::mutate(
> >     Logit = residuals(beetles_quasi, type = "pearson"),
> >     `Complementary log-log` = residuals(beetles_quasi_cloglog, type = "pearson")
> >   ) |>
> >   tidyr::pivot_longer(
> >     cols = Logit:`Complementary log-log`,
> >     names_to = "link",
> >     values_to = "residual"
> >   ) |>
> >   dplyr::mutate(link = forcats::fct_inorder(link)) |>
> >   ggplot() +
> >   aes(x = dose, y = residual) +
> >   geom_hline(yintercept = 0, linetype = "dashed") +
> >   geom_segment(aes(xend = dose, yend = 0)) +
> >   geom_point(size = 2) +
> >   facet_wrap(~link) +
> >   labs(
> >     x = "Log10 dose of carbon disulphide (mg/L)",
> >     y = "Pearson residual"
> >   ) +
> >   theme(text = figure_text)
> > ```
> >
> > [![Pearson residuals against dose for two links, in two panels. With the logit link they start above zero, dip below it, and end above it. With the complementary log-log link they stay closer to zero.](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-24-1.png)](binary-outcome-link-functions_files/figure-revealjs/unnamed-chunk-24-1.png "Figure 4.2: Pearson residuals of the flour beetle counts under two link functions.")
> >
> > Figure 4.2: [Pearson residuals](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) of the flour beetle [counts](https://morrison-lab.github.io/sds/data.html#def-count) under two [link functions](../chapters/Intro-to-GLMs.llms.md#def-link-function).

> **NOTE:**
>
> *Remark 4.1* (Single binary outcomes have no extra variance). [Theorem 2 in Key distributions (Probability for Data Science)](https://morrison-lab.github.io/pds/distributions.html#thm-binomial-moments) gives a single [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) with [risk](../chapters/binary-outcome-associations.llms.md#def-risk-epi) $\pi$ the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\pi\cdot (1 - \pi)$. So the dispersion factor in [Equation 4.1](#eq-quasibinomial-var) can differ from 1 only at a [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) with two or more [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation).

[Quasipoisson regression](../chapters/overdispersion-excess-zeros.llms.md#def-quasipoisson) makes the same change to a [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg). To see how the [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) are found, read [Hua Zhou](https://hua-zhou.github.io/)’s [lecture notes](https://ucla-biostat-200c-2020spring.github.io/slides/04-binomial/binomial.html#:~:text=0.05%20%27.%27%200.1%20%27%20%27%201-,Quasi%2Dbinomial,-Another%20way%20to).

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

G. Zou, “A modified Poisson regression approach to prospective studies with binary data,” *American Journal of Epidemiology*, vol. 159, no. 7, pp. 702–706, 2004, doi: [10.1093/aje/kwh090](https://doi.org/10.1093/aje/kwh090).

\[3\]

Wikipedia contributors, “Poisson regression — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Poisson_regression>

\[4\]

E. Vittinghoff, D. V. Glidden, S. C. Shiboski, and C. E. McCulloch, *Regression methods in biostatistics: Linear, logistic, survival, and repeated measures models*, 2nd ed. Springer, 2012. Available: <https://doi.org/10.1007/978-1-4614-1353-0>

Back to top
