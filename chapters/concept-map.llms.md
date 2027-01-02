# Concept Map: Definitions and Results

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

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

This appendix shows how the definitions and [results](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) (`def`, `thm`, `lem`, `cor`, `prp` callouts) in the notes depend on one another.

We say result $B$ is a **descendant** of result $A$ if $A$ is referenced inside the [statement](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-proposition) or [proof](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-proof) of $B$ (directly, or transitively through a chain of intermediate results). The more descendants a result has, the more of the rest of the notes rests on it — so descendant count is a rough measure of how foundational a result is.

The map also includes the prerequisites that the notes cite on other sites, such as [Probability for Data Science](https://morrison-lab.github.io/pds/) (pds) and [Statistics for Data Science](https://morrison-lab.github.io/sds/) (sds). For a prerequisite on another site, the descendants are only the ones in these notes, and the name comes from its web address, so some names are short.

Each render reads the map from `chapters/dependency-graph.json`, which `tools/build_dependency_graph.py` builds from the cross-references in the source files. The same file draws the foldable “Dependencies” diagram under each definition and result, and the interactive [dependency tree](../chapters/dependency-tree.llms.md) of the whole site.

Show R code

``` downlit
library(igraph)
library(ggraph)
library(ggrepel)

graph_file <- here::here("chapters/dependency-graph.json")
# Rebuild the file, so that the map never shows an older copy of the notes.
builder <- here::here("tools/build_dependency_graph.py")
builder_args <- c(
  builder, "--root", here::here(), "--site", "rme", "--out", graph_file
)
build_status <- system2("python3", shQuote(builder_args), stdout = FALSE)
stopifnot(build_status == 0)
graph_data <- jsonlite::fromJSON(graph_file)
result_nodes <- graph_data$nodes

# Two pages can include the same definition.
# Keep one copy, from the page that comes first in the sidebar.
sidebar_pages <- do.call(rbind, graph_data$modules$pages)$page
result_nodes <- result_nodes[order(match(result_nodes$page, sidebar_pages)), ]
result_nodes$key <- paste0(result_nodes$site, "#", result_nodes$div)
keys <- stats::setNames(result_nodes$key, result_nodes$id)
result_nodes <- result_nodes[!duplicated(result_nodes$key), ]
result_nodes <- result_nodes[c("key", setdiff(names(result_nodes), "key"))]

# An edge in the file goes from a result to the one it uses;
# here, arrows go the other way, from the one used to the one that uses it.
result_edges <- unique(data.frame(
  from = keys[graph_data$edges[, 2]],
  to = keys[graph_data$edges[, 1]],
  row.names = NULL
))
result_edges <- result_edges[result_edges$from != result_edges$to, ]

result_graph <- graph_from_data_frame(
  result_edges,
  vertices = result_nodes,
  directed = TRUE
)
# Each result can reach itself, so subtract 1.
result_nodes$n_desc <- ego_size(
  result_graph,
  order = vcount(result_graph),
  mode = "out"
) - 1
result_nodes$n_direct <- degree(result_graph, mode = "out")

in_notes <- !result_nodes$external
used_elsewhere <- result_nodes$n_desc >= 1

type_labels <- c(
  def = "Definition", thm = "Theorem", lem = "Lemma",
  cor = "Corollary", prp = "Proposition"
)
other_site <- "Prerequisite on another site"
type_palette <- c(
  Definition = "#1b9e77", Theorem = "#d95f02", Lemma = "#7570b3",
  Corollary = "#e7298a", Proposition = "#66a61e"
)
type_palette[[other_site]] <- "#666666"
```

There are 900 labeled definitions and results in the notes. They use 396 prerequisites from other sites, and there are 5990 direct dependency links in all.

# 1 Dependency diagram

[Figure 1.1](#fig-concept-map) shows the [results](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) that at least one other result uses, laid out so that connected results sit near each other. Color encodes the type of result, and the prerequisites on other sites are gray. Results that nothing else uses are omitted from the diagram. Node labels are larger for results with more total descendants, so the most foundational results are visually prominent. The most foundational results (most descendants) appear near the center. Long names are abbreviated in the diagram. [Table 2.1](#tbl-descendants) gives each result’s full name. Labels are shifted to avoid overlap. A gray line connects a shifted label to its node position. Zoom in with Ctrl+scroll (or pinch on mobile) to read individual labels.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> core <- induced_subgraph(result_graph, which(used_elsewhere))
> V(core)$n_desc <- result_nodes$n_desc[used_elsewhere]
> V(core)$type <- ifelse(
>   V(core)$external,
>   other_site,
>   type_labels[V(core)$kind]
> )
>
> set.seed(204)
> # Use Fruchterman-Reingold for angular arrangement (connected nodes cluster
> # together), then override each node's radius so the most foundational nodes
> # land near the center.
> fr_layout <- create_layout(core, layout = "fr", niter = 2000)
> n_desc_vals <- V(core)$n_desc
> fr_angle <- atan2(fr_layout$y, fr_layout$x)
> # log1p radius: nodes with more descendants land closer to center (r = 0);
> # nodes with 0 descendants land at the periphery (r = 1). The log scale
> # compresses the high end so the few top hubs don't crowd the center, and
> # pulls nodes with even a handful of descendants well off the outer rim.
> max_desc <- max(n_desc_vals)
> target_r <- 1 - log1p(n_desc_vals) / log1p(max_desc)
> layout <- fr_layout
> layout$x <- target_r * cos(fr_angle)
> layout$y <- target_r * sin(fr_angle)
>
> # Abbreviate long node labels for the diagram only (the descendants table
> # keeps the full titles). First drop synonym lists -- the text after the first
> # comma or parenthesis -- so e.g. "Hazard function, hazard rate" becomes
> # "Hazard function". Then apply curated short forms for the few names that hold
> # math, which the diagram can't show; extend this map as needed.
> layout$label <- sub(" ?[,(].*$", "", layout$title)
> short_forms <- c(
>   "def-hazard" = "Hazard",
>   "def-local-regression" = "Local regression",
>   "thm-canonical-link-inverse" = "The canonical link is an inverse",
>   "thm-ols-mean-cov" = "Mean and covariance of the OLS estimate",
>   "thm-ph-cuhaz" = "Cumulative hazards are proportional",
>   "thm-ph-surv" = "Survival under proportional hazards"
> )
> hit <- match(layout$div, names(short_forms))
> layout$label <- ifelse(is.na(hit), layout$label, short_forms[hit])
> layout$label <- ifelse(
>   layout$external,
>   paste0(layout$label, " (", layout$site, ")"),
>   layout$label
> )
> layout$label <- stringr::str_wrap(layout$label, width = 15)
>
> ggraph(layout) +
>   geom_edge_link(
>     arrow = arrow(length = unit(1.8, "mm"), type = "closed"),
>     end_cap = circle(2, "mm"),
>     edge_alpha = 0.25, edge_width = 0.3
>   ) +
>   geom_label_repel(
>     data = as.data.frame(layout),
>     aes(x = x, y = y, label = label, fill = type, size = n_desc),
>     inherit.aes = FALSE,
>     # point.size = NA: suppress the dot so the label itself is the node;
>     # ggrepel still repels labels away from each other to avoid overlap.
>     point.size = NA,
>     color = "white",
>     fontface = "bold",
>     max.overlaps = Inf,
>     # Stop on iterations, not on time, so every computer gives the same layout.
>     max.time = Inf,
>     max.iter = 6000,
>     force = 3,
>     force_pull = 1,
>     box.padding = unit(0.15, "lines"),
>     label.padding = unit(0.2, "lines"),
>     label.r = unit(0.05, "lines"),
>     label.size = 0.1,
>     alpha = 0.88,
>     segment.color = "grey60",
>     segment.alpha = 0.5,
>     segment.size = 0.3,
>     min.segment.length = unit(0.5, "lines"),
>     seed = 204
>   ) +
>   scale_fill_manual(
>     values = type_palette, breaks = names(type_palette), name = "Type"
>   ) +
>   scale_size_continuous(range = c(7, 15), guide = "none") +
>   theme_void() +
>   theme(legend.position = "bottom")
> ```
>
> [![Network diagram of several hundred labeled boxes in a disc. The box for each result is colored by its type, and thin arrows run from the center outward. Predictors, linear predictor, regression model, and outcome are in the middle, with the largest labels, next to gray boxes for random variable, conditional expectation, linear combination, and probability, which are prerequisites on other sites. About half of the boxes are gray.](concept-map_files/figure-html/concept-map-ggraph-1.png)](concept-map_files/figure-html/concept-map-ggraph-1.png "Figure 1.1: Dependency structure of the definitions and results in the notes. An arrow points from a result to each result that uses it. Color indicates result type (see legend). Results with more descendants have larger names. They also appear closer to the center.")
>
> Figure 1.1: Dependency structure of the definitions and results in the notes. An arrow points from a result to each result that uses it. Color indicates result type (see legend). Results with more descendants have larger names. They also appear closer to the center.

# 2 Descendants of each result

[Table 2.1](#tbl-descendants) lists every result that has at least one descendant, sorted by the number of total descendants (direct or transitive). Click a name to open the result.

> **NOTE:**
>
> Show R code
>
> ``` downlit
> ranked <- result_nodes[used_elsewhere, ]
> ranked <- ranked[order(-ranked$n_desc, ranked$id), ]
> ranked$address <- ifelse(
>   ranked$external,
>   ranked$url,
>   paste0(ranked$page, ".qmd#", ranked$div)
> )
>
> descendant_table <- data.frame(
>   Result = paste0("[", ranked$title, "](", ranked$address, ")"),
>   Type = type_labels[ranked$kind],
>   Site = ranked$site,
>   `Direct descendants` = ranked$n_direct,
>   `Total descendants` = ranked$n_desc,
>   check.names = FALSE, row.names = NULL, stringsAsFactors = FALSE
> )
>
> knitr::kable(descendant_table, format = "pipe", align = "lllrr")
> ```
>
> | Result | Type | Site | Direct descendants | Total descendants |
> |:---|:---|:---|---:|---:|
> | [Random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) | Definition | pds | 23 | 639 |
> | [Distribution, probability distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) | Definition | pds | 36 | 620 |
> | [Outcome (response variable, regressand, predicted variable, explained variable, experimental variable, output variable, dependent variable, endogenous variable, target, label)](../chapters/Intro-to-GLMs.llms.md#def-outcome) | Definition | rme | 147 | 589 |
> | [Population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) | Definition | sds | 31 | 503 |
> | [Conditional distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) | Definition | pds | 13 | 499 |
> | [Regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) | Definition | rme | 29 | 485 |
> | [Column vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) | Definition | lads | 42 | 471 |
> | [Predictors (regressors, covariates, independent variables, explanatory variables, risk factors, exposure variables, input variables, exogenous variables, candidate variables, carriers, manipulated variables, features)](../chapters/Intro-to-GLMs.llms.md#def-predictors) | Definition | rme | 125 | 459 |
> | [Denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) | Definition | mcs | 66 | 387 |
> | [Covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) | Definition | sds | 25 | 375 |
> | [Linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) | Definition | lads | 36 | 365 |
> | [Event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) | Definition | pds | 83 | 359 |
> | [Probability measure (probability function)](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) | Definition | pds | 136 | 342 |
> | [Intercept](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) | Definition | sds | 17 | 323 |
> | [Linear predictor (linear component)](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) | Definition | rme | 148 | 318 |
> | [Covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) | Definition | sds | 104 | 275 |
> | [Natural logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) | Definition | mds | 56 | 256 |
> | [Expectation, expected value, population mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) | Definition | pds | 112 | 256 |
> | [Estimate/estimated value](https://morrison-lab.github.io/sds/estimation.html#def-estimate) | Definition | sds | 107 | 256 |
> | [Observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) | Definition | sds | 141 | 256 |
> | [Statistical independence](https://morrison-lab.github.io/pds/independence.html#def-indpt) | Definition | pds | 79 | 242 |
> | [Conditional expectation](https://morrison-lab.github.io/pds/conditional-expectation.html#def-cond-expectation) | Definition | pds | 40 | 235 |
> | [Data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) | Definition | sds | 53 | 203 |
> | [Follow-up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) | Definition | mds | 24 | 189 |
> | [Variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) | Definition | pds | 89 | 182 |
> | [Summation notation](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) | Definition | mds | 104 | 165 |
> | [Conditional probability density function](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-pdf) | Definition | pds | 2 | 162 |
> | [Exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) | Definition | mds | 27 | 159 |
> | [Time-to-event variable](../chapters/intro-to-survival-analysis.llms.md#def-time-to-event) | Definition | rme | 27 | 156 |
> | [Conditional probability](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) | Definition | pds | 22 | 154 |
> | [Occurrence of an event](https://morrison-lab.github.io/pds/probability-basics.html#def-occurs) | Definition | pds | 5 | 153 |
> | [Odds](https://morrison-lab.github.io/pds/probability-basics.html#def-odds) | Definition | pds | 1 | 146 |
> | [Odds](../chapters/binary-outcome-associations.llms.md#def-odds) | Definition | rme | 51 | 145 |
> | [Fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) | Definition | sds | 33 | 142 |
> | [Function, map, mapping, transformation](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) | Definition | mcs | 16 | 141 |
> | [Normal distribution (Gaussian distribution)](https://morrison-lab.github.io/pds/random-variables.html#def-normal) | Definition | pds | 19 | 133 |
> | [Probability density function (PDF)](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) | Definition | pds | 27 | 124 |
> | [Binary variable](https://morrison-lab.github.io/sds/data.html#def-binary-var) | Definition | sds | 27 | 124 |
> | [Exposure magnitude](https://morrison-lab.github.io/pds/distributions.html#def-exposure) | Definition | pds | 63 | 123 |
> | [Hazard function, hazard rate, hazard rate function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) | Definition | rme | 41 | 113 |
> | [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) | Definition | pds | 17 | 109 |
> | [Conditional independence](https://morrison-lab.github.io/pds/independence.html#def-cind) | Definition | pds | 12 | 106 |
> | [Log-odds (also called the logit)](https://morrison-lab.github.io/pds/probability-basics.html#def-log-odds) | Definition | pds | 1 | 101 |
> | [Predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) | Definition | rme | 12 | 101 |
> | [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) | Definition | rme | 31 | 100 |
> | [Right censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) | Definition | rme | 16 | 100 |
> | [Derivative (rate of change)](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) | Definition | mds | 54 | 99 |
> | [Survival function (survivor function)](https://morrison-lab.github.io/pds/survival-hazard.html#def-surv-fn) | Definition | pds | 3 | 95 |
> | [Survival function, survivor function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) | Definition | rme | 48 | 94 |
> | [Fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) | Definition | rme | 38 | 94 |
> | [Reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) | Definition | sds | 8 | 94 |
> | [Realization (observed value)](https://morrison-lab.github.io/pds/random-variables.html#def-realization) | Definition | pds | 25 | 91 |
> | [Conditional hazard function, conditional hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard) | Definition | rme | 8 | 91 |
> | [Sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) | Definition | sds | 38 | 91 |
> | [Ratios](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) | Definition | mds | 31 | 86 |
> | [inverse odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds) | Definition | rme | 4 | 86 |
> | [Log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) | Definition | sds | 54 | 85 |
> | [Logistic function, sigmoid, expit](https://morrison-lab.github.io/mcs/chapters/functions.html#def-logistic-function) | Definition | mcs | 1 | 83 |
> | [Signed difference](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) | Definition | mds | 39 | 83 |
> | [expit function, logistic function, inverse-logit function](../chapters/binary-outcome-associations.llms.md#def-expit) | Definition | rme | 11 | 82 |
> | [Count variable](https://morrison-lab.github.io/sds/data.html#def-count) | Definition | sds | 43 | 82 |
> | [Sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) | Definition | sds | 23 | 80 |
> | [Riemann integral (definite integral)](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) | Definition | mds | 15 | 79 |
> | [Baseline hazard, base hazard, reference hazard](../chapters/proportional-hazards-models.llms.md#def-base-hazard) | Definition | rme | 17 | 79 |
> | [Conditional log-hazard function, conditional log-hazard](../chapters/proportional-hazards-models.llms.md#def-cond-loghaz) | Definition | rme | 5 | 79 |
> | [Probability mass function (PMF)](https://morrison-lab.github.io/pds/random-variables.html#def-pmf) | Definition | pds | 2 | 75 |
> | [Gaussian linear regression model, normal linear model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) | Definition | rme | 35 | 75 |
> | [difference in log-hazards](../chapters/proportional-hazards-models.llms.md#def-diffloghaz) | Definition | rme | 5 | 75 |
> | [Set](https://morrison-lab.github.io/mcs/chapters/sets.html#def-set) | Definition | mcs | 1 | 74 |
> | [Exponential dispersion family](../chapters/canonical-links.llms.md#def-exponential-dispersion-family) | Definition | rme | 8 | 74 |
> | [Logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) | Definition | rme | 56 | 73 |
> | [Risk set, at-risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) | Definition | rme | 15 | 73 |
> | [difference in log-hazard from baseline](../chapters/proportional-hazards-models.llms.md#def-difflog-hazard-from-baseline) | Definition | rme | 5 | 72 |
> | [Design matrix (model matrix)](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) | Definition | sds | 43 | 70 |
> | [Cox proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) | Definition | rme | 34 | 68 |
> | [Maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) | Definition | sds | 40 | 68 |
> | [Continuous random variable](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) | Definition | pds | 25 | 65 |
> | [Population parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) | Definition | sds | 14 | 63 |
> | [Dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) | Definition | lads | 16 | 60 |
> | [Differentiable function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-differentiable) | Definition | mds | 3 | 60 |
> | [Ordinary least squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) | Definition | sds | 35 | 60 |
> | [Deviation from a population or subpopulation mean](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) | Definition | pds | 32 | 59 |
> | [Event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) | Definition | pds | 9 | 57 |
> | [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) | Definition | pds | 6 | 57 |
> | [Link function](https://morrison-lab.github.io/sds/exponential-families.html#def-link-function) | Definition | sds | 1 | 57 |
> | [Link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) | Definition | rme | 14 | 56 |
> | [Outcome event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) | Definition | rme | 15 | 56 |
> | [Potential outcomes (counterfactual outcomes)](../chapters/causal-inference.llms.md#def-potential-outcomes) | Definition | rme | 22 | 54 |
> | [Row of a matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) | Definition | lads | 19 | 52 |
> | [Covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) | Definition | sds | 35 | 48 |
> | [Outcome distribution, random component](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution) | Definition | rme | 2 | 47 |
> | [Cumulative hazard function](https://morrison-lab.github.io/pds/survival-hazard.html#def-cuhaz) | Definition | pds | 1 | 46 |
> | [Square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) | Definition | mds | 33 | 45 |
> | [Cumulative hazard function, cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) | Definition | rme | 25 | 45 |
> | [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) | Definition | rme | 36 | 45 |
> | [Number at risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) | Definition | rme | 22 | 44 |
> | [Generalized linear model, GLM](https://morrison-lab.github.io/sds/exponential-families.html#def-glm) | Definition | sds | 1 | 43 |
> | [Generalized linear model, GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) | Definition | rme | 16 | 42 |
> | [Full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank) | Definition | lads | 20 | 41 |
> | [Random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) | Definition | rme | 22 | 41 |
> | [Reciprocal (multiplicative inverse)](https://morrison-lab.github.io/mcs/chapters/sets.html#def-reciprocal) | Definition | mcs | 18 | 40 |
> | [Dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) | Definition | rme | 6 | 40 |
> | [Risk of a binary outcome (also called the incidence proportion or cumulative incidence)](https://morrison-lab.github.io/sds/categorical-tests.html#def-outcome-risk) | Definition | sds | 1 | 40 |
> | [Support of a distribution](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) | Definition | mds | 8 | 39 |
> | [Risk (incidence proportion, cumulative incidence)](../chapters/binary-outcome-associations.llms.md#def-risk-epi) | Definition | rme | 21 | 39 |
> | [Person-years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) | Definition | mds | 4 | 38 |
> | [Covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) | Definition | pds | 19 | 38 |
> | [Risk score, hazard multiplier, partial hazard](../chapters/proportional-hazards-models.llms.md#def-risk-score) | Definition | rme | 16 | 37 |
> | [Indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) | Definition | sds | 15 | 37 |
> | [Matrix inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) | Definition | lads | 16 | 36 |
> | [Variance-covariance matrix (covariance matrix, variance matrix)](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) | Definition | pds | 24 | 34 |
> | [Residual sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) | Definition | sds | 19 | 34 |
> | [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) | Definition | rme | 20 | 33 |
> | [Estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) | Definition | sds | 27 | 33 |
> | [Matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) | Definition | lads | 18 | 32 |
> | [Hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) | Definition | rme | 17 | 31 |
> | [Universal quantifier](https://morrison-lab.github.io/mcs/chapters/predicates-quantifiers.html#def-universal-quantifier) | Definition | mcs | 6 | 30 |
> | [Conditional odds](../chapters/binary-outcome-associations.llms.md#def-c-odds) | Definition | rme | 2 | 30 |
> | [Continuous function](https://morrison-lab.github.io/mds/calculus-integration.html#def-continuous) | Definition | mds | 10 | 29 |
> | [Interval](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) | Definition | mcs | 18 | 28 |
> | [Rate ratio](../chapters/study-designs.llms.md#def-rate-ratio) | Definition | rme | 4 | 28 |
> | [Noise of an outcome conditional on covariates](https://morrison-lab.github.io/sds/model-validation.html#def-noise) | Definition | sds | 19 | 28 |
> | [Quadratic form](https://morrison-lab.github.io/lads/linear-algebra-quadratic-forms.html#def-quadratic-form) | Definition | lads | 13 | 27 |
> | [Second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) | Definition | mds | 10 | 27 |
> | [Odds ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-odds-ratio) | Definition | sds | 1 | 27 |
> | [Weighted average, weighted mean](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) | Definition | lads | 13 | 26 |
> | [Odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) | Definition | rme | 25 | 26 |
> | [Categorical variable (qualitative variable)](https://morrison-lab.github.io/sds/data.html#def-categorical-var) | Definition | sds | 19 | 26 |
> | [Residual variance](https://morrison-lab.github.io/sds/model-validation.html#def-irreducible-error) | Definition | sds | 17 | 26 |
> | [Rate ratio between covariate patterns](../chapters/count-regression.llms.md#def-rate-ratio-patterns) | Definition | rme | 7 | 25 |
> | [Score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) | Definition | sds | 14 | 25 |
> | [Symmetric matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix) | Definition | lads | 7 | 24 |
> | [Standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) | Definition | pds | 12 | 24 |
> | [Confounder](../chapters/causal-inference.llms.md#def-confounder) | Definition | rme | 2 | 24 |
> | [Saturated model of a GLM, full model, maximal model](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-saturated-model) | Definition | sds | 1 | 24 |
> | [Correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) | Definition | pds | 16 | 23 |
> | [Non-informative censoring](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring) | Definition | rme | 8 | 23 |
> | [Saturated model (full model, maximal model)](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) | Definition | rme | 15 | 23 |
> | [Predicted probability](https://morrison-lab.github.io/sds/classification.html#def-predicted-probability) | Definition | sds | 11 | 23 |
> | [Transpose](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) | Definition | lads | 9 | 22 |
> | [Maximum](https://morrison-lab.github.io/mds/algebra-basics.html#def-maximum) | Definition | mds | 15 | 22 |
> | [Square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) | Definition | mds | 17 | 22 |
> | [Rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) | Definition | mds | 15 | 22 |
> | [Confounding](../chapters/causal-inference.llms.md#def-confounding-obs) | Definition | rme | 1 | 22 |
> | [Observed outcome](../chapters/causal-inference.llms.md#def-observed-outcome) | Definition | rme | 4 | 22 |
> | [Linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) | Definition | sds | 15 | 22 |
> | [Likelihood of a dataset](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) | Definition | sds | 18 | 22 |
> | [Slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) | Definition | mds | 16 | 21 |
> | [Fraction](https://morrison-lab.github.io/mds/algebra-sums.html#def-fraction) | Definition | mds | 10 | 21 |
> | [Outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) | Definition | pds | 7 | 21 |
> | [Exchangeability, no unmeasured confounding, ignorability](../chapters/causal-inference.llms.md#def-exchangeability) | Definition | rme | 9 | 21 |
> | [Reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) | Definition | rme | 8 | 21 |
> | [Diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) | Definition | lads | 9 | 20 |
> | [Denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) | Definition | mds | 13 | 20 |
> | [Consistency](../chapters/causal-inference.llms.md#def-consistency) | Definition | rme | 11 | 20 |
> | [Risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) | Definition | rme | 11 | 20 |
> | [Full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) | Definition | rme | 6 | 20 |
> | [Conditional predicted risk, conditional risk](../chapters/odds-ratio-alternatives.llms.md#def-cond-predicted-risk) | Definition | rme | 11 | 20 |
> | [Estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) | Definition | sds | 14 | 20 |
> | [Unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) | Definition | sds | 10 | 20 |
> | [Proportion](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportion) | Definition | mds | 11 | 19 |
> | [Exponential distribution](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) | Definition | pds | 17 | 19 |
> | [Positivity](../chapters/causal-inference.llms.md#def-positivity) | Definition | rme | 10 | 19 |
> | [Causal marginal risk, counterfactual risk, potential probability, potential marginal risk](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-risk) | Definition | rme | 10 | 19 |
> | [Derivative of a dot product](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-deriv-lincom) | Theorem | vcods | 2 | 19 |
> | [Vector derivative, gradient](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) | Definition | vcods | 7 | 19 |
> | [Finite set](https://morrison-lab.github.io/mcs/chapters/cardinality.html#def-finite-set) | Definition | mcs | 1 | 18 |
> | [Independent and identically distributed](https://morrison-lab.github.io/pds/independence.html#def-iid) | Definition | pds | 9 | 18 |
> | [Discrete random variable](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-rv) | Definition | pds | 8 | 18 |
> | [The hazard is minus the derivative of the log of survival](../chapters/intro-to-survival-analysis.llms.md#thm-h-logS) | Theorem | rme | 2 | 18 |
> | [Risk ratio, relative risk, probability ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio) | Definition | sds | 1 | 18 |
> | [Vector chain rule](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-chain-vec) | Theorem | vcods | 3 | 18 |
> | [Diagonal matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) | Definition | lads | 7 | 17 |
> | [Odds function](../chapters/binary-outcome-associations.llms.md#def-odds-fn) | Definition | rme | 3 | 17 |
> | [Risk ratio, relative risk, probability ratio](../chapters/binary-outcome-associations.llms.md#def-RR) | Definition | rme | 15 | 17 |
> | [Survival function from the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz) | Corollary | rme | 9 | 17 |
> | [Derivative of probability w.r.t. log-odds](../chapters/logistic-regression.llms.md#thm-d_prob-d_logodds) | Theorem | rme | 4 | 17 |
> | [Natural parameter](https://morrison-lab.github.io/sds/exponential-families.html#def-natural-parameter) | Definition | sds | 1 | 17 |
> | [Chi-square distribution](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) | Definition | sds | 11 | 17 |
> | [Stratum](https://morrison-lab.github.io/sds/stratified-tables.html#def-stratum) | Definition | sds | 9 | 17 |
> | [Outer product](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) | Definition | lads | 4 | 16 |
> | [Intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term) | Definition | mds | 15 | 16 |
> | [Natural parameter](../chapters/canonical-links.llms.md#def-natural-parameter) | Definition | rme | 3 | 16 |
> | [One-way random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-re) | Definition | rme | 15 | 16 |
> | [Nested linear models](../chapters/linear-models-fit-and-selection.llms.md#def-nested-lm) | Definition | rme | 8 | 16 |
> | [Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) | Definition | sds | 10 | 16 |
> | [The probability of a non-event is one over one plus the odds](../chapters/binary-outcome-associations.llms.md#lem-one-minus-odds-inv) | Lemma | rme | 1 | 15 |
> | [Derivative of log-odds with respect to coefficients](../chapters/fitting-logistic-regression-models.llms.md#lem-d_logodds-d_vb) | Lemma | rme | 3 | 15 |
> | [Deviance of a GLM, residual deviance](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-deviance) | Definition | sds | 1 | 15 |
> | [Score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) | Definition | sds | 8 | 15 |
> | [Row-vector derivative](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#def-row-vector-derivative) | Definition | vcods | 3 | 15 |
> | [Column of a matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) | Definition | lads | 12 | 14 |
> | [Minimum](https://morrison-lab.github.io/mds/algebra-basics.html#def-minimum) | Definition | mds | 8 | 14 |
> | [Convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-convex-function) | Definition | mds | 7 | 14 |
> | [Conditional variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) | Definition | pds | 9 | 14 |
> | [One plus odds in terms of non-event probability](../chapters/binary-outcome-associations.llms.md#cor-inverse-odds-nonevent) | Corollary | rme | 1 | 14 |
> | [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) | Definition | rme | 11 | 14 |
> | [The log-odds is the logarithm of the probability divided by one minus the probability](../chapters/binary-outcome-associations.llms.md#thm-logodds-pi) | Theorem | rme | 1 | 14 |
> | [Partial likelihood contribution](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik-contribution) | Definition | rme | 3 | 14 |
> | [Deviance and residual deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) | Definition | rme | 13 | 14 |
> | [Derivative of odds w.r.t. log-odds](../chapters/logistic-regression.llms.md#lem-deriv-invodds) | Lemma | rme | 1 | 14 |
> | [Baseline cumulative hazard, base cumulative hazard, reference cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) | Definition | rme | 8 | 14 |
> | [Baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) | Definition | rme | 7 | 14 |
> | [Hazard ratio versus baseline](../chapters/proportional-hazards-models.llms.md#def-hr-vs-baseline) | Definition | rme | 10 | 14 |
> | [Leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) | Definition | sds | 9 | 14 |
> | [Stationary points of a convex function are global minimizers](https://morrison-lab.github.io/vcods/optimization-convexity.html#cor-convex-stationary) | Corollary | vcods | 6 | 14 |
> | [Stationary point](https://morrison-lab.github.io/vcods/optimization-optimality.html#def-stationary-point) | Definition | vcods | 5 | 14 |
> | [Zero vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-zero-vector) | Definition | lads | 5 | 13 |
> | [Intercept, y-intercept](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept) | Definition | mds | 8 | 13 |
> | [Numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) | Definition | mds | 9 | 13 |
> | [Marginal distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-marginal) | Definition | pds | 6 | 13 |
> | [Prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) | Definition | pds | 8 | 13 |
> | [Discrete-time hazard](https://morrison-lab.github.io/pds/survival-hazard.html#def-discrete-hazard) | Definition | pds | 1 | 13 |
> | [Per-observation log-likelihood component](../chapters/fitting-logistic-regression-models.llms.md#lem-logistic-loglik-component) | Lemma | rme | 1 | 13 |
> | [The derivative of the odds with respect to the coefficients is the covariate vector times the odds](../chapters/fitting-logistic-regression-models.llms.md#thm-d_odds_d_beta) | Theorem | rme | 2 | 13 |
> | [Risk difference (also called the absolute risk reduction)](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-difference) | Definition | sds | 1 | 13 |
> | [Estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) | Definition | sds | 5 | 13 |
> | [Hessian matrix](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-hessian) | Definition | vcods | 5 | 13 |
> | [Sequence](https://morrison-lab.github.io/mcs/chapters/functions.html#def-sequence) | Definition | mcs | 4 | 12 |
> | [Real numbers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-real-numbers) | Definition | mcs | 7 | 12 |
> | [Power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power) | Definition | mds | 7 | 12 |
> | [Deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) | Definition | pds | 6 | 12 |
> | [Risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) | Definition | rme | 9 | 12 |
> | [Chain rule applied to the score component](../chapters/fitting-logistic-regression-models.llms.md#lem-logistic-score-comp) | Lemma | rme | 1 | 12 |
> | [Partial likelihood, Cox partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik) | Definition | rme | 4 | 12 |
> | [Imputation](../chapters/incomplete-data.llms.md#def-imputation) | Definition | rme | 7 | 12 |
> | [Observation indicator, response indicator](../chapters/incomplete-data.llms.md#def-observation-indicator) | Definition | rme | 6 | 12 |
> | [Discrete-time hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk) | Definition | rme | 5 | 12 |
> | [Sample variance](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-variance) | Definition | sds | 8 | 12 |
> | [Confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) | Definition | sds | 11 | 12 |
> | [Coefficient of determination](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-r-squared) | Definition | sds | 5 | 12 |
> | [Positive semidefinite matrix](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-semidefinite) | Definition | lads | 4 | 11 |
> | [The inverse of a symmetric matrix is symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#cor-inverse-symmetric) | Corollary | lads | 2 | 11 |
> | [Invertible matrix, non-singular matrix](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-invertible-matrix) | Definition | lads | 5 | 11 |
> | [Theorem](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) | Definition | mcs | 5 | 11 |
> | [Inverse function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) | Definition | mcs | 5 | 11 |
> | [Biconditional](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-biconditional) | Definition | mcs | 9 | 11 |
> | [Linear function of one variable](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-linear-function) | Definition | mds | 6 | 11 |
> | [Uncorrelated random variables](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) | Definition | pds | 6 | 11 |
> | [Random](https://morrison-lab.github.io/pds/notation.html#def-random) | Definition | pds | 4 | 11 |
> | [The probability is the odds divided by 1 plus the odds](../chapters/binary-outcome-associations.llms.md#thm-odds-to-prob) | Theorem | rme | 4 | 11 |
> | [Individual causal effect](../chapters/causal-inference.llms.md#def-individual-causal-effect) | Definition | rme | 5 | 11 |
> | [An observation’s score component is its covariate vector times its error](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-comp) | Theorem | rme | 2 | 11 |
> | [Difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) | Definition | rme | 11 | 11 |
> | [Zero-truncated Poisson distribution](../chapters/overdispersion-excess-zeros.llms.md#def-zero-truncated-poisson) | Definition | rme | 6 | 11 |
> | [Slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) | Definition | sds | 11 | 11 |
> | [Interaction term, product term](https://morrison-lab.github.io/sds/exponential-families.html#def-interaction-term) | Definition | sds | 1 | 11 |
> | [Null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) | Definition | sds | 8 | 11 |
> | [Observed information matrix](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) | Definition | sds | 7 | 11 |
> | [Basis function](https://morrison-lab.github.io/lds/chapters/feature-expansion.html#def-basis-function) | Definition | lds | 3 | 10 |
> | [Absolute value of a real number](https://morrison-lab.github.io/mds/algebra-basics.html#def-absolute-value) | Definition | mds | 4 | 10 |
> | [Standard normal distribution](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) | Definition | pds | 7 | 10 |
> | [Variance function](../chapters/canonical-links.llms.md#def-variance-function) | Definition | rme | 2 | 10 |
> | [Score function decomposes over observations](../chapters/fitting-logistic-regression-models.llms.md#lem-score-logistic) | Lemma | rme | 2 | 10 |
> | [Interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) | Definition | rme | 6 | 10 |
> | [Potential mean, mean potential outcome](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) | Definition | rme | 9 | 10 |
> | [The causal marginal risk is an expectation over the whole population](../chapters/odds-ratio-alternatives.llms.md#thm-causal-marginal-risk) | Theorem | rme | 6 | 10 |
> | [Mean squares](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-mean-squares) | Definition | sds | 3 | 10 |
> | [Control](https://morrison-lab.github.io/sds/categorical-tests.html#def-control) | Definition | sds | 6 | 10 |
> | [Outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector) | Definition | sds | 4 | 10 |
> | [Cumulative distribution function (CDF)](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) | Definition | pds | 4 | 9 |
> | [Quantile function (population inverse CDF)](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-quantile-function) | Definition | pds | 9 | 9 |
> | [Risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean) | Definition | rme | 6 | 9 |
> | [Hazard equals density over survival](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv) | Theorem | rme | 3 | 9 |
> | [The estimator](../chapters/linear-models-inference.llms.md#thm-ols-mean-cov) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ is unbiased, with covariance matrix $\sigma^2{\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$ | Theorem | rme | 5 | 9 |
> | [Response residual](../chapters/multiple-logistic-regression.llms.md#def-response-residual-logistic) | Definition | rme | 2 | 9 |
> | [Interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) | Definition | rme | 4 | 9 |
> | [Kaplan-Meier estimator, product-limit estimator](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) | Definition | rme | 8 | 9 |
> | [Acceleration factor](../chapters/parametric-survival-models.llms.md#def-acceleration-factor) | Definition | rme | 8 | 9 |
> | [Centered sums of squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-centered-sums) | Definition | sds | 5 | 9 |
> | [Continuous variable](https://morrison-lab.github.io/sds/data.html#def-continuous-var) | Definition | sds | 5 | 9 |
> | [Tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) | Definition | sds | 3 | 9 |
> | [standardization](https://morrison-lab.github.io/cie/competing-events.html#def-standardization) | Definition | cie | 2 | 8 |
> | [Weighted sum](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-sum) | Definition | lads | 5 | 8 |
> | [Ordered pair](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) | Definition | mcs | 8 | 8 |
> | [Concave function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) | Definition | mds | 7 | 8 |
> | [Infimum, greatest lower bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-infimum) | Definition | mds | 2 | 8 |
> | [Convergent sequence (converges)](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-convergent-sequence) | Definition | mds | 2 | 8 |
> | [Proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) | Definition | mds | 5 | 8 |
> | [Chain rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-chain-rule) | Theorem | mds | 5 | 8 |
> | [Variance of a linear combination](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom) | Theorem | pds | 4 | 8 |
> | [Weibull distribution](https://morrison-lab.github.io/pds/distributions.html#def-weibull) | Definition | pds | 7 | 8 |
> | [Bayes’ theorem: reversing a conditional probability multiplies it by a ratio of probabilities](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes) | Theorem | pds | 3 | 8 |
> | [The log partial likelihood is a sum over the event times](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-loglik) | Theorem | rme | 2 | 8 |
> | [Basis expansion](../chapters/generalized-additive-models.llms.md#def-basis-expansion) | Definition | rme | 2 | 8 |
> | [Knot](../chapters/generalized-additive-models.llms.md#def-knot) | Definition | rme | 5 | 8 |
> | [Pearson residual](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) | Definition | rme | 2 | 8 |
> | [Nelson-Aalen estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) | Definition | rme | 5 | 8 |
> | [Hurdle Poisson regression model](../chapters/overdispersion-excess-zeros.llms.md#def-hurdle-reg) | Definition | rme | 8 | 8 |
> | [Accelerated failure time model, AFT model](../chapters/parametric-survival-models.llms.md#def-aft) | Definition | rme | 6 | 8 |
> | [One-way analysis of variance](https://morrison-lab.github.io/sds/basic-statistical-methods.html#def-one-way-anova) | Definition | sds | 2 | 8 |
> | [Posterior distribution](https://morrison-lab.github.io/sds/bayesian-inference.html#def-posterior) | Definition | sds | 7 | 8 |
> | [Test statistic](https://morrison-lab.github.io/sds/inference.html#def-test-statistic) | Definition | sds | 6 | 8 |
> | [Second-derivative test for concavity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-concave-hessian) | Theorem | vcods | 4 | 8 |
> | [Second-derivative test for convexity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-hessian) | Theorem | vcods | 3 | 8 |
> | [Partial derivative](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-partial-derivative) | Definition | vcods | 5 | 8 |
> | [g formula algorithm](https://morrison-lab.github.io/win/chapters/13-standardization-parametric-g-formula.html#def-g-formula-algorithm) | Definition | win | 1 | 8 |
> | [Determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant) | Definition | lads | 4 | 7 |
> | [Normal equations](https://morrison-lab.github.io/lads/linear-algebra-least-squares.html#def-normal-equations) | Definition | lads | 2 | 7 |
> | [Degree of a polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial-degree) | Definition | mds | 6 | 7 |
> | [Binomial distribution](https://morrison-lab.github.io/pds/distributions.html#def-binomial) | Definition | pds | 7 | 7 |
> | [Law of iterated expectations: the mean of a conditional expectation is the mean](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-lie) | Theorem | pds | 6 | 7 |
> | [Additive hazards model, Aalen’s additive model](../chapters/additive-hazards-models.llms.md#def-additive-haz) | Definition | rme | 5 | 7 |
> | [Estimated risk score](../chapters/building-cox-models.llms.md#def-estimated-risk-score) | Definition | rme | 3 | 7 |
> | [Average Treatment Effect (ATE)](../chapters/causal-inference.llms.md#def-ate) | Definition | rme | 7 | 7 |
> | [Population least squares slope](../chapters/causal-inference.llms.md#def-population-slope) | Definition | rme | 6 | 7 |
> | [First-order interval failure probability](../chapters/fitting-proportional-hazards-models.llms.md#def-first-order-interval-fail-prob) | Definition | rme | 2 | 7 |
> | [Piecewise polynomial](../chapters/generalized-additive-models.llms.md#def-piecewise-polynomial) | Definition | rme | 2 | 7 |
> | [Multiple imputation](../chapters/incomplete-data.llms.md#def-multiple-imputation) | Definition | rme | 3 | 7 |
> | [Inverse survival function (survival quantile function)](../chapters/intro-to-survival-analysis.llms.md#def-inv-surv-fn) | Definition | rme | 4 | 7 |
> | [Derivative of expit](../chapters/logistic-regression.llms.md#cor-deriv-expit) | Corollary | rme | 3 | 7 |
> | [G-computation, g-formula](../chapters/odds-ratio-alternatives.llms.md#def-g-computation) | Definition | rme | 4 | 7 |
> | [Case](https://morrison-lab.github.io/sds/categorical-tests.html#def-case) | Definition | sds | 6 | 7 |
> | [Hat matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-hat-matrix) | Definition | sds | 6 | 7 |
> | [Binary random variable](https://morrison-lab.github.io/sds/data.html#def-binary) | Definition | sds | 3 | 7 |
> | [Standard error](https://morrison-lab.github.io/sds/estimation.html#def-SE) | Definition | sds | 5 | 7 |
> | [t-distribution (Student’s t-distribution)](https://morrison-lab.github.io/sds/inference.html#def-t-dist) | Definition | sds | 7 | 7 |
> | [Mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) | Definition | sds | 3 | 7 |
> | [Nested linear regression models](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) | Definition | sds | 7 | 7 |
> | [Derivative of a dot product, transpose-product form](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#cor-deriv-lincom-tp) | Corollary | vcods | 2 | 7 |
> | [Derivative of a quadratic form with a symmetric matrix](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#cor-quadratic-form-symmetric) | Corollary | vcods | 2 | 7 |
> | [Positive definite matrix](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#def-positive-definite) | Definition | lads | 3 | 6 |
> | [Expanding a product](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-expand-product) | Definition | mds | 1 | 6 |
> | [Polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-polynomial) | Definition | mds | 5 | 6 |
> | [Limit of a function at a point](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-limit) | Definition | mds | 1 | 6 |
> | [Alternative formula for covariance](https://morrison-lab.github.io/pds/covariance.html#thm-alt-cov) | Theorem | pds | 3 | 6 |
> | [Prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) | Definition | pds | 6 | 6 |
> | [A marginal density is a weighted sum of conditional densities](https://morrison-lab.github.io/pds/random-vectors.html#cor-total-prob-density) | Corollary | pds | 1 | 6 |
> | [Gradient of fitted probability w.r.t. coefficients](../chapters/fitting-logistic-regression-models.llms.md#thm-d_pi_d_beta) | Theorem | rme | 1 | 6 |
> | [Penalized residual sum of squares](../chapters/generalized-additive-models.llms.md#def-penalized-rss) | Definition | rme | 1 | 6 |
> | [Spline](../chapters/generalized-additive-models.llms.md#def-spline) | Definition | rme | 5 | 6 |
> | [Missing at random, MAR](../chapters/incomplete-data.llms.md#def-mar) | Definition | rme | 5 | 6 |
> | [Two-level nested random-effects model](../chapters/intro-multilevel-models.llms.md#def-nested-re) | Definition | rme | 6 | 6 |
> | [Standardized residual, internally studentized residual](../chapters/linear-model-diagnostics.llms.md#def-stred) | Definition | rme | 6 | 6 |
> | [Partial F-statistic](../chapters/linear-models-fit-and-selection.llms.md#def-partial-F-statistic) | Definition | rme | 6 | 6 |
> | [Difference in covariate patterns](../chapters/logistic-regression.llms.md#def-diff-covs) | Definition | rme | 4 | 6 |
> | [Nested regression models](../chapters/multiple-logistic-regression.llms.md#def-nested-regression) | Definition | rme | 2 | 6 |
> | [Pearson residual, chi-squared residual](../chapters/multiple-logistic-regression.llms.md#def-pearson-residual) | Definition | rme | 4 | 6 |
> | [Risk set with delayed entry](../chapters/nonparametric-survival-analysis.llms.md#def-delayed-entry-risk-set) | Definition | rme | 4 | 6 |
> | [Observed marginal risk](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-risk) | Definition | rme | 6 | 6 |
> | [The hazard is the baseline hazard times the hazard factor](../chapters/proportional-hazards-models.llms.md#thm-ph-haz-decomp) | Theorem | rme | 1 | 6 |
> | [Matched set](../chapters/study-designs.llms.md#def-matched-set) | Definition | rme | 4 | 6 |
> | [Simple linear regression model](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr) | Definition | sds | 4 | 6 |
> | [Closed-form OLS estimates](https://morrison-lab.github.io/sds/correlation-regression.html#thm-ols-slr) | Theorem | sds | 4 | 6 |
> | [Bin](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) | Definition | sds | 5 | 6 |
> | [Random sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-random-sample) | Definition | sds | 4 | 6 |
> | [Training set](https://morrison-lab.github.io/sds/model-validation.html#def-training-set) | Definition | sds | 4 | 6 |
> | [First-order necessary condition](https://morrison-lab.github.io/vcods/optimization-optimality.html#thm-first-order-condition) | Theorem | vcods | 1 | 6 |
> | [path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-path) | Definition | cie | 3 | 5 |
> | [Cauchy-Schwarz inequality](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#thm-cauchy-schwarz) | Theorem | lads | 2 | 5 |
> | [Matrix multiplication](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-matrix-mult) | Definition | lads | 2 | 5 |
> | [Inverse of a product](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#thm-inverse-product) | Theorem | lads | 1 | 5 |
> | [Transpose of a product](https://morrison-lab.github.io/lads/linear-algebra-transposes.html#thm-transpose-product) | Theorem | lads | 1 | 5 |
> | [real coordinate space](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-real-coordinate-space) | Definition | lads | 5 | 5 |
> | [Definition](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-definition) | Definition | mcs | 4 | 5 |
> | [Integers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-integers) | Definition | mcs | 5 | 5 |
> | [upper bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-upper-bound) | Definition | mds | 4 | 5 |
> | [exp log inverse](https://morrison-lab.github.io/mds/algebra-exponentials.html#thm-exp-log-inverse) | Theorem | mds | 1 | 5 |
> | [Quadratic polynomial](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-quadratic-polynomial) | Definition | mds | 3 | 5 |
> | [fubini tonelli](https://morrison-lab.github.io/mds/calculus-double-integrals.html#thm-fubini-tonelli) | Theorem | mds | 1 | 5 |
> | [Expectation of time-to-event variables](https://morrison-lab.github.io/pds/fubini-tonelli.html#thm-surv-mean) | Theorem | pds | 1 | 5 |
> | [Simplified expression for variance](https://morrison-lab.github.io/pds/variance-covariance.html#thm-variance) | Theorem | pds | 2 | 5 |
> | [Inverse-odds function inverts the odds function](../chapters/binary-outcome-associations.llms.md#cor-invodds-odds-inv) | Corollary | rme | 1 | 5 |
> | [Competing Risks Data](../chapters/building-cox-models.llms.md#def-competing-risks) | Definition | rme | 1 | 5 |
> | [Cumulative Incidence Function](../chapters/building-cox-models.llms.md#def-cumulative-incidence) | Definition | rme | 5 | 5 |
> | [Schoenfeld residual](../chapters/building-cox-models.llms.md#def-schoenfeld-residual) | Definition | rme | 3 | 5 |
> | [Mean and variance in an exponential dispersion family](../chapters/canonical-links.llms.md#thm-edf-mean-variance) | Theorem | rme | 3 | 5 |
> | [Estimated propensity score](../chapters/causal-inference.llms.md#def-estimated-propensity-score) | Definition | rme | 1 | 5 |
> | [The Hessian of one observation’s log-likelihood is minus its variance times an outer product](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-hess-comp) | Theorem | rme | 1 | 5 |
> | [The first-order probability is a shared baseline factor times a hazard ratio](../chapters/fitting-proportional-hazards-models.llms.md#cor-ph-first-order-interval-fail-prob) | Corollary | rme | 1 | 5 |
> | [Risk-set covariate covariance matrix](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-cov) | Definition | rme | 2 | 5 |
> | [The first-order probability approximates the interval failure probability](../chapters/fitting-proportional-hazards-models.llms.md#lem-first-order-interval-fail-approx) | Lemma | rme | 1 | 5 |
> | [Penalized least squares has a closed-form solution](../chapters/generalized-additive-models.llms.md#thm-penalized-least-squares) | Theorem | rme | 3 | 5 |
> | [Complete case](../chapters/incomplete-data.llms.md#def-complete-case) | Definition | rme | 4 | 5 |
> | [Nested random effects](../chapters/intro-multilevel-models.llms.md#def-nested-effects) | Definition | rme | 1 | 5 |
> | [Pearson chi-squared statistic](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm) | Definition | rme | 2 | 5 |
> | [Working correlation](../chapters/marginal-models.llms.md#def-working-correlation) | Definition | rme | 3 | 5 |
> | [Markov chain Monte Carlo](../chapters/mcmc.llms.md#def-mcmc) | Definition | rme | 4 | 5 |
> | [Likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) | Definition | rme | 5 | 5 |
> | [Weighted hat matrix for a GLM](../chapters/multiple-logistic-regression.llms.md#def-weighted-hat-matrix-glm) | Definition | rme | 1 | 5 |
> | [Predictive margins](../chapters/odds-ratio-alternatives.llms.md#def-predictive-margins) | Definition | rme | 2 | 5 |
> | [Zero-inflated Poisson regression model](../chapters/overdispersion-excess-zeros.llms.md#def-zip-reg) | Definition | rme | 5 | 5 |
> | [Variance inflation factor, VIF](../chapters/predictor-selection.llms.md#def-vif) | Definition | rme | 3 | 5 |
> | [The population hazard is a mean over the people still at risk](../chapters/proportional-hazards-models.llms.md#thm-population-hazard) | Theorem | rme | 3 | 5 |
> | [Logistic model for matched sets](../chapters/study-designs.llms.md#def-set-logistic) | Definition | rme | 3 | 5 |
> | [Sensitivity](https://morrison-lab.github.io/sds/classification.html#def-sensitivity) | Definition | sds | 3 | 5 |
> | [Specificity](https://morrison-lab.github.io/sds/classification.html#def-specificity) | Definition | sds | 3 | 5 |
> | [Deviations from the sample mean sum to zero](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sum-deviations-zero) | Lemma | sds | 4 | 5 |
> | [Canonical link function](https://morrison-lab.github.io/sds/exponential-families.html#def-canonical-link) | Definition | sds | 1 | 5 |
> | [Interaction](https://morrison-lab.github.io/sds/exponential-families.html#def-interaction) | Definition | sds | 1 | 5 |
> | [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) | Definition | sds | 4 | 5 |
> | [Expected information matrix (Fisher information matrix, information matrix)](https://morrison-lab.github.io/sds/intro-MLEs.html#def-einf) | Definition | sds | 4 | 5 |
> | [The Gaussian log-likelihood is a decreasing linear function of the residual sum of squares](https://morrison-lab.github.io/sds/least-squares-likelihood.html#thm-gaussian-loglik-rss) | Theorem | sds | 1 | 5 |
> | [Orthogonal vectors](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthogonal-vectors) | Definition | lads | 2 | 4 |
> | [Projection matrix onto a column space](https://morrison-lab.github.io/lads/linear-algebra-projections.html#def-column-space-projector) | Definition | lads | 1 | 4 |
> | [Idempotent matrix (projection matrix)](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-idempotent-matrix) | Definition | lads | 1 | 4 |
> | [Linearly independent vectors](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-linearly-independent) | Definition | lads | 3 | 4 |
> | [Expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) | Definition | mcs | 2 | 4 |
> | [Constant of a function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-constant) | Definition | mcs | 3 | 4 |
> | [Subset](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-subset) | Definition | mcs | 2 | 4 |
> | [Non-strict inequalities](https://morrison-lab.github.io/mds/algebra-basics.html#def-non-strict-inequality) | Definition | mds | 3 | 4 |
> | [Strictly concave function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-concave) | Definition | mds | 2 | 4 |
> | [Gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) | Definition | pds | 4 | 4 |
> | [New observation](https://morrison-lab.github.io/pds/loss-risk.html#def-new-observation) | Definition | pds | 3 | 4 |
> | [Multivariate normal distribution (multivariate Gaussian distribution)](https://morrison-lab.github.io/pds/multivariate-gaussian.html#def-mvn) | Definition | pds | 3 | 4 |
> | [Probability of a subset’s intersection](https://morrison-lab.github.io/pds/probability-basics.html#thm-prob-subset) | Theorem | pds | 2 | 4 |
> | [Range of a random variable](https://morrison-lab.github.io/pds/random-variables.html#def-range) | Definition | pds | 1 | 4 |
> | [Law of total variance (conditional variance formula, Eve’s law, variance decomposition formula)](https://morrison-lab.github.io/pds/variance-covariance.html#thm-total-variance) | Theorem | pds | 4 | 4 |
> | [Cumulative coefficient](../chapters/additive-hazards-models.llms.md#def-cumulative-coef) | Definition | rme | 2 | 4 |
> | [The expit function is the inverse of the logit function](../chapters/binary-outcome-associations.llms.md#thm-logit-expit) | Theorem | rme | 1 | 4 |
> | [The odds are the probability divided by 1 minus the probability](../chapters/binary-outcome-associations.llms.md#thm-prob-to-odds) | Theorem | rme | 3 | 4 |
> | [Cause-Specific Hazard Function](../chapters/building-cox-models.llms.md#def-cause-specific-hazard) | Definition | rme | 4 | 4 |
> | [Cox-Snell residual, Cox-Snell generalized residual](../chapters/building-cox-models.llms.md#def-CS-resid) | Definition | rme | 3 | 4 |
> | [Subdistribution hazard](../chapters/building-cox-models.llms.md#def-subdist-hazard) | Definition | rme | 4 | 4 |
> | [Canonical link](../chapters/canonical-links.llms.md#def-canonical-link) | Definition | rme | 3 | 4 |
> | [Always-survivors](../chapters/causal-hazard-contrasts.llms.md#def-always-survivors) | Definition | rme | 3 | 4 |
> | [Classical measurement error](../chapters/causal-inference.llms.md#def-classical-error) | Definition | rme | 4 | 4 |
> | [Inverse probability weight](../chapters/causal-inference.llms.md#def-ipw) | Definition | rme | 3 | 4 |
> | [Propensity score](../chapters/causal-inference.llms.md#def-propensity-score) | Definition | rme | 4 | 4 |
> | [The logistic Hessian is minus a matrix product of the design matrix and the outcome variances](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-hess) | Theorem | rme | 3 | 4 |
> | [The logistic score function is the transposed design matrix times the error vector](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-fn) | Theorem | rme | 2 | 4 |
> | [The failure probability of one subject is a shared factor times a hazard ratio](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-single-subj-fail) | Lemma | rme | 1 | 4 |
> | [The partial Hessian is minus the sum of the risk-set covariance matrices](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian) | Theorem | rme | 4 | 4 |
> | [Smoothing spline](../chapters/generalized-additive-models.llms.md#def-smoothing-spline) | Definition | rme | 2 | 4 |
> | [The estimated coefficients after an invertible change of the covariates are the inverse matrix times the original estimates](../chapters/hers-linear-models.llms.md#thm-ols-invertible-change) | Theorem | rme | 1 | 4 |
> | [Fixed effect](../chapters/intro-multilevel-models.llms.md#def-fixed-effect) | Definition | rme | 1 | 4 |
> | [Generalized linear mixed model, GLMM](../chapters/intro-multilevel-models.llms.md#def-glmm) | Definition | rme | 1 | 4 |
> | [Mean squares of a nested analysis of variance](../chapters/intro-multilevel-models.llms.md#def-nested-mean-squares) | Definition | rme | 4 | 4 |
> | [Mean squares of a one-way random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-mean-squares) | Definition | rme | 2 | 4 |
> | [Interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) | Definition | rme | 4 | 4 |
> | [Conditional survival probability at an event time](../chapters/intro-to-survival-analysis.llms.md#def-kappa) | Definition | rme | 3 | 4 |
> | [The likelihood of a follow-up time and its event indicator has one factor for an event and one for censoring](../chapters/intro-to-survival-analysis.llms.md#lem-lik-followup-and-status) | Lemma | rme | 1 | 4 |
> | [Mean as the integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean) | Theorem | rme | 4 | 4 |
> | [Residuals are orthogonal to the covariates](../chapters/linear-model-diagnostics.llms.md#thm-ols-resid-orthogonal) | Theorem | rme | 4 | 4 |
> | [Residuals have mean zero when the linear predictor is correct](../chapters/linear-model-diagnostics.llms.md#thm-resid-unbiased) | Theorem | rme | 2 | 4 |
> | [The deviance of a Gaussian linear model is its residual sum of squares in excess of the saturated model’s, divided by the variance](../chapters/linear-models-fit-and-selection.llms.md#thm-gaussian-deviance) | Theorem | rme | 2 | 4 |
> | [Derivative of log-odds by probability](../chapters/logistic-regression.llms.md#thm-d_logodds-d_prob) | Theorem | rme | 1 | 4 |
> | [Bayesian deviance](../chapters/mcmc-diagnostics.llms.md#def-bayes-deviance) | Definition | rme | 4 | 4 |
> | [Leverage for a GLM](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm) | Definition | rme | 4 | 4 |
> | [Full-sample predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-full-sample-predictive-margin) | Definition | rme | 2 | 4 |
> | [The Weibull survival function is the exponential of a negative power of time](../chapters/parametric-survival-models.llms.md#thm-weibull-survfn) | Theorem | rme | 2 | 4 |
> | [Log-hazard function, log-hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) | Definition | rme | 2 | 4 |
> | [Given one case per set, the case probabilities don’t depend on the set intercept term](../chapters/study-designs.llms.md#thm-matched-set-prob) | Theorem | rme | 2 | 4 |
> | [Discrete variable](https://morrison-lab.github.io/sds/data.html#def-discrete-var) | Definition | sds | 3 | 4 |
> | [Scatter plot](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-scatterplot) | Definition | sds | 4 | 4 |
> | [Statistic](https://morrison-lab.github.io/sds/sufficiency.html#def-statistic) | Definition | sds | 4 | 4 |
> | [blocked path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-blocked-path) | Definition | cie | 1 | 3 |
> | [dag](https://morrison-lab.github.io/cie/causal-diagrams.html#def-dag) | Definition | cie | 3 | 3 |
> | [backdoor path](https://morrison-lab.github.io/cie/confounding.html#def-backdoor-path) | Definition | cie | 1 | 3 |
> | [Norm](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#def-norm) | Definition | lads | 2 | 3 |
> | [Euclidean distance](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-euclidean-distance) | Definition | lads | 2 | 3 |
> | [Orthonormal vectors](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthonormal-vectors) | Definition | lads | 2 | 3 |
> | [Orthogonal matrix (orthonormal matrix)](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-orthogonal-matrix) | Definition | lads | 2 | 3 |
> | [Balanced accuracy](https://morrison-lab.github.io/lds/chapters/metrics.html#def-balanced-accuracy) | Definition | lds | 3 | 3 |
> | [Natural cubic spline](https://morrison-lab.github.io/lds/chapters/natural-smoothing-splines.html#def-natural-spline) | Definition | lds | 1 | 3 |
> | [Residual variance, residual noise variance, irreducible error](https://morrison-lab.github.io/lds/chapters/noise.html#def-residual-variance) | Definition | lds | 2 | 3 |
> | [Knots](https://morrison-lab.github.io/lds/chapters/polynomial-step-functions.html#def-knot) | Definition | lds | 3 | 3 |
> | [Algorithm](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-algorithm) | Definition | mcs | 1 | 3 |
> | [Argument, input](https://morrison-lab.github.io/mcs/chapters/functions.html#def-argument) | Definition | mcs | 1 | 3 |
> | [Exponent of a power](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) | Definition | mds | 2 | 3 |
> | [Solution of an equation](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-equation-solution) | Definition | mds | 2 | 3 |
> | [Limit of a sequence](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-sequence-limit) | Definition | mds | 2 | 3 |
> | [The integral of a derivative is the net change of the function](https://morrison-lab.github.io/mds/calculus-ftc.html#cor-ftc-integral-of-deriv) | Corollary | mds | 2 | 3 |
> | [Integral of a real-valued function](https://morrison-lab.github.io/mds/measures-integrals.html#def-integral) | Definition | mds | 1 | 3 |
> | [Linearity of expectation](https://morrison-lab.github.io/pds/expectation.html#thm-linearity-expectation) | Theorem | pds | 2 | 3 |
> | [Joint distribution](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-distribution) | Definition | pds | 3 | 3 |
> | [Convergence in probability](https://morrison-lab.github.io/pds/limit-theorems.html#def-convergence-in-probability) | Definition | pds | 1 | 3 |
> | [Central Limit Theorem](https://morrison-lab.github.io/pds/limit-theorems.html#thm-clt) | Theorem | pds | 1 | 3 |
> | [Weak law of large numbers](https://morrison-lab.github.io/pds/limit-theorems.html#thm-wlln) | Theorem | pds | 1 | 3 |
> | [Negative binomial distribution](https://morrison-lab.github.io/pds/mixture-distributions.html#def-nb) | Definition | pds | 2 | 3 |
> | [Prior probability](https://morrison-lab.github.io/pds/probability-basics.html#def-prior-probability) | Definition | pds | 1 | 3 |
> | [Uniform distribution on an interval](https://morrison-lab.github.io/pds/random-variables.html#def-uniform) | Definition | pds | 3 | 3 |
> | [The inverse odds are the reciprocal of 1 plus the reciprocal odds](../chapters/binary-outcome-associations.llms.md#lem-invodds-simplified) | Lemma | rme | 1 | 3 |
> | [Log-binomial model](../chapters/binary-outcome-link-functions.llms.md#def-log-binomial-model) | Definition | rme | 2 | 3 |
> | [Martingale residual](../chapters/building-cox-models.llms.md#def-martingale-residual) | Definition | rme | 3 | 3 |
> | [Causal hazard ratio](../chapters/causal-hazard-contrasts.llms.md#def-causal-hazard-ratio) | Definition | rme | 2 | 3 |
> | [Frailty](../chapters/causal-hazard-contrasts.llms.md#def-frailty) | Definition | rme | 2 | 3 |
> | [Average Treatment Effect on the Treated (ATT)](../chapters/causal-inference.llms.md#def-att) | Definition | rme | 3 | 3 |
> | [Average Treatment Effect on the Untreated (ATU)](../chapters/causal-inference.llms.md#def-atu) | Definition | rme | 3 | 3 |
> | [Reliability ratio](../chapters/causal-inference.llms.md#def-reliability-ratio) | Definition | rme | 3 | 3 |
> | [Unconditional exchangeability](../chapters/causal-inference.llms.md#def-unconditional-exchangeability) | Definition | rme | 3 | 3 |
> | [The likelihood of censored data is a product of survival and hazard values](../chapters/fitting-proportional-hazards-models.llms.md#lem-censored-lik) | Lemma | rme | 2 | 3 |
> | [The likelihood of a step function has one factor for each event time](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-breslow-profile-lik) | Lemma | rme | 3 | 3 |
> | [The probability of one failure is a shared factor times the risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-whether-failure) | Lemma | rme | 2 | 3 |
> | [The partial score is a sum of observed minus expected covariates](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score) | Theorem | rme | 3 | 3 |
> | [Cutpoint](../chapters/generalized-additive-models.llms.md#def-cutpoint) | Definition | rme | 1 | 3 |
> | [Smoother matrix](../chapters/generalized-additive-models.llms.md#def-smoother-matrix) | Definition | rme | 2 | 3 |
> | [The estimated mean at each covariate pattern is the same after an invertible change of the covariates](../chapters/hers-linear-models.llms.md#prp-mean-invertible-change) | Proposition | rme | 1 | 3 |
> | [Pooled estimate](../chapters/incomplete-data.llms.md#def-pooled-estimate) | Definition | rme | 3 | 3 |
> | [Autoregressive errors](../chapters/independence-diagnostics.llms.md#def-autoregressive-errors) | Definition | rme | 2 | 3 |
> | [Breusch-Godfrey regression](../chapters/independence-diagnostics.llms.md#def-breusch-godfrey-regression) | Definition | rme | 1 | 3 |
> | [Mixed-effects model (mixed model)](../chapters/intro-multilevel-models.llms.md#def-mixed-model) | Definition | rme | 1 | 3 |
> | [Partial pooling](../chapters/intro-multilevel-models.llms.md#def-partial-pooling) | Definition | rme | 2 | 3 |
> | [Random-intercept logistic regression model](../chapters/intro-multilevel-models.llms.md#def-random-intercept-logistic) | Definition | rme | 3 | 3 |
> | [The variance of a weighted sum in a cluster is set by the weights’ sum of squares and squared sum](../chapters/intro-multilevel-models.llms.md#lem-clustered-sum-variance) | Lemma | rme | 1 | 3 |
> | [Interaction coefficient](../chapters/Intro-to-GLMs.llms.md#def-interaction-coefficient) | Definition | rme | 3 | 3 |
> | [Median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) | Definition | rme | 3 | 3 |
> | [The likelihood is an event-time factor times a censoring-time factor if censoring is non-informative](../chapters/intro-to-survival-analysis.llms.md#thm-lik-noninformative-censoring) | Theorem | rme | 2 | 3 |
> | [Residuals at high-leverage observations have smaller variances](../chapters/linear-model-diagnostics.llms.md#thm-resid-variance) | Theorem | rme | 3 | 3 |
> | [Subject-specific saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-subject-specific-saturated-model) | Definition | rme | 3 | 3 |
> | [A 95% interval for a mean is the estimate plus or minus a](../chapters/linear-models-inference.llms.md#thm-ci-mean) $t$ quantile times its standard error | Theorem | rme | 2 | 3 |
> | [The estimated standard error of a predicted mean is the square root of a quadratic form](../chapters/linear-models-inference.llms.md#thm-est-se-mean) | Theorem | rme | 1 | 3 |
> | [The prediction error has mean zero](../chapters/linear-models-inference.llms.md#thm-prediction-error-mean) | Theorem | rme | 2 | 3 |
> | [Derivative of logit function](../chapters/logistic-regression.llms.md#cor-deriv-logit) | Corollary | rme | 1 | 3 |
> | [Marginal model, population-averaged model](../chapters/marginal-models.llms.md#def-marginal-model) | Definition | rme | 3 | 3 |
> | [Working covariance matrix](../chapters/marginal-models.llms.md#def-working-covariance) | Definition | rme | 2 | 3 |
> | [Posterior mean deviance](../chapters/mcmc-diagnostics.llms.md#def-mean-bayes-deviance) | Definition | rme | 2 | 3 |
> | [Proposal distribution](../chapters/mcmc.llms.md#def-proposal-distribution) | Definition | rme | 3 | 3 |
> | [Deviance residual](../chapters/multiple-logistic-regression.llms.md#def-deviance-residual-logistic) | Definition | rme | 3 | 3 |
> | [Left truncation](../chapters/nonparametric-survival-analysis.llms.md#def-left-truncation) | Definition | rme | 1 | 3 |
> | [Nelson-Aalen estimator of the survival function](../chapters/nonparametric-survival-analysis.llms.md#def-na-surv-est) | Definition | rme | 3 | 3 |
> | [Under logistic regression, the conditional risk is the expit of the linear predictor](../chapters/odds-ratio-alternatives.llms.md#thm-logistic-cond-risk) | Theorem | rme | 1 | 3 |
> | [Pearson dispersion estimate](../chapters/overdispersion-excess-zeros.llms.md#def-pearson-dispersion) | Definition | rme | 1 | 3 |
> | [Sandwich variance estimator, robust variance estimator](../chapters/overdispersion-excess-zeros.llms.md#def-sandwich-variance) | Definition | rme | 3 | 3 |
> | [Baseline log-hazard](../chapters/proportional-hazards-models.llms.md#def-base-loghaz) | Definition | rme | 3 | 3 |
> | [The difference in log-hazards is the log of the hazard ratio](../chapters/proportional-hazards-models.llms.md#thm-diff-loghaz) | Theorem | rme | 2 | 3 |
> | [Generalized least squares, GLS](../chapters/spatial-statistics.llms.md#def-gls) | Definition | rme | 3 | 3 |
> | [Conditional likelihood for matched sets](../chapters/study-designs.llms.md#def-matched-conditional-lik) | Definition | rme | 2 | 3 |
> | [Marginal likelihood (evidence)](https://morrison-lab.github.io/sds/bayesian-inference.html#def-marginal-likelihood) | Definition | sds | 1 | 3 |
> | [Normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations) | Definition | sds | 2 | 3 |
> | [Expanded centered sum of squares](https://morrison-lab.github.io/sds/correlation-regression.html#lem-sxx-expand) | Lemma | sds | 1 | 3 |
> | [Bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) | Definition | sds | 2 | 3 |
> | [Consistent estimator](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) | Definition | sds | 3 | 3 |
> | [Likelihood component (likelihood factor)](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-factor) | Definition | sds | 1 | 3 |
> | [Likelihood of a single observation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik-obs) | Definition | sds | 2 | 3 |
> | [Likelihood ratio statistic](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lrt-stat) | Definition | sds | 3 | 3 |
> | [Newton-Raphson algorithm](https://morrison-lab.github.io/sds/mle-data-examples.html#def-newton-raphson) | Definition | sds | 3 | 3 |
> | [Akaike information criterion (AIC)](https://morrison-lab.github.io/sds/model-validation.html#def-aic) | Definition | sds | 3 | 3 |
> | [Continuity at a point in several variables](https://morrison-lab.github.io/vcods/vector-calculus-hessian.html#def-continuous-several) | Definition | vcods | 2 | 3 |
> | [Basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#def-basis) | Definition | lads | 1 | 2 |
> | [An independent list extends to a basis](https://morrison-lab.github.io/lads/linear-algebra-bases.html#thm-extend-basis) | Theorem | lads | 1 | 2 |
> | [Definite matrices are Gram matrices](https://morrison-lab.github.io/lads/linear-algebra-cholesky.html#thm-pd-gram) | Theorem | lads | 1 | 2 |
> | [Column space, range, image](https://morrison-lab.github.io/lads/linear-algebra-column-null-space.html#def-column-space) | Definition | lads | 1 | 2 |
> | [A positive definite matrix has a positive definite inverse](https://morrison-lab.github.io/lads/linear-algebra-definite-matrices.html#thm-pd-inverse) | Theorem | lads | 1 | 2 |
> | [matrix induced inner product](https://morrison-lab.github.io/lads/linear-algebra-mahalanobis.html#def-matrix-induced-inner-product) | Definition | lads | 1 | 2 |
> | [Identity matrix](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-identity-matrix) | Definition | lads | 2 | 2 |
> | [Gram-Schmidt process](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-gram-schmidt) | Definition | lads | 1 | 2 |
> | [Orthonormal basis](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-orthonormal-basis) | Definition | lads | 1 | 2 |
> | [What Gram-Schmidt produces](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#thm-gram-schmidt) | Theorem | lads | 1 | 2 |
> | [Coordinates in an orthonormal basis are dot products](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#thm-orthonormal-expansion) | Theorem | lads | 1 | 2 |
> | [gram invertible](https://morrison-lab.github.io/lads/linear-algebra-projections.html#thm-gram-invertible) | Theorem | lads | 1 | 2 |
> | [Projecting with an orthonormal basis](https://morrison-lab.github.io/lads/linear-algebra-projections.html#thm-projector-onb) | Theorem | lads | 1 | 2 |
> | [Orthogonal matrices preserve length](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#thm-orthogonal-norm) | Theorem | lads | 1 | 2 |
> | [Rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-rank) | Definition | lads | 2 | 2 |
> | [Span](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-span) | Definition | lads | 1 | 2 |
> | [Trace](https://morrison-lab.github.io/lads/linear-algebra-trace.html#def-trace) | Definition | lads | 1 | 2 |
> | [Span](https://morrison-lab.github.io/lds/chapters/non-parametric-models.html#def-span) | Definition | lds | 1 | 2 |
> | [Truncated power basis](https://morrison-lab.github.io/lds/chapters/splines.html#def-truncated-power-basis) | Definition | lds | 1 | 2 |
> | [If and only if, iff](https://morrison-lab.github.io/mcs/chapters/propositional-logic.html#def-iff) | Definition | mcs | 2 | 2 |
> | [Positive integers](https://morrison-lab.github.io/mcs/chapters/sets.html#def-positive-integer) | Definition | mcs | 1 | 2 |
> | [Strict inequalities](https://morrison-lab.github.io/mds/algebra-basics.html#def-strict-inequality) | Definition | mds | 2 | 2 |
> | [Bounded](https://morrison-lab.github.io/mds/algebra-convexity.html#def-bounded) | Definition | mds | 1 | 2 |
> | [lower bound](https://morrison-lab.github.io/mds/algebra-convexity.html#def-lower-bound) | Definition | mds | 1 | 2 |
> | [Affine function of one variable](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-affine-function) | Definition | mds | 1 | 2 |
> | [Quotient rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-quotient-rule) | Theorem | mds | 1 | 2 |
> | [Gamma function](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-gamma-function) | Definition | mds | 2 | 2 |
> | [Law of total covariance (covariance decomposition formula, conditional covariance formula)](https://morrison-lab.github.io/pds/covariance.html#thm-total-cov) | Theorem | pds | 2 | 2 |
> | [Variance of the gamma distribution](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance) | Corollary | pds | 2 | 2 |
> | [Independence with densities: the joint density factors](https://morrison-lab.github.io/pds/independence.html#thm-indpt-density) | Theorem | pds | 1 | 2 |
> | [Joint density-mass function](https://morrison-lab.github.io/pds/joint-conditional.html#def-joint-density-mass) | Definition | pds | 1 | 2 |
> | [Complement of an event](https://morrison-lab.github.io/pds/probability-basics.html#def-complement) | Definition | pds | 2 | 2 |
> | [Precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) | Definition | pds | 1 | 2 |
> | [Aalen estimator](../chapters/additive-hazards-models.llms.md#def-aalen-est) | Definition | rme | 2 | 2 |
> | [Posterior model probability](../chapters/bayesian-model-averaging.llms.md#def-posterior-model-probability) | Definition | rme | 2 | 2 |
> | [Disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR) | Definition | rme | 2 | 2 |
> | [Relative risk difference](../chapters/binary-outcome-associations.llms.md#def-RRD) | Definition | rme | 2 | 2 |
> | [The odds are the exponential of the log-odds](../chapters/binary-outcome-associations.llms.md#lem-odds-from-logodds) | Lemma | rme | 1 | 2 |
> | [The estimated odds are the number of events divided by the number of non-events](../chapters/binary-outcome-associations.llms.md#thm-est-odds) | Theorem | rme | 2 | 2 |
> | [The expit function has two equivalent expressions](../chapters/binary-outcome-associations.llms.md#thm-expit-expressions) | Theorem | rme | 2 | 2 |
> | [Stratified Cox model](../chapters/building-cox-models.llms.md#def-stratified-cox) | Definition | rme | 2 | 2 |
> | [Time-dependent covariate, time-varying covariate](../chapters/building-cox-models.llms.md#def-time-dependent-covariate) | Definition | rme | 1 | 2 |
> | [Score function of a GLM with a canonical link](../chapters/canonical-links.llms.md#thm-canonical-score) | Theorem | rme | 1 | 2 |
> | [The causal hazard ratio is the hazard ratio at a fixed frailty](../chapters/causal-hazard-contrasts.llms.md#thm-causal-hr-frailty) | Theorem | rme | 2 | 2 |
> | [Backdoor criterion](../chapters/causal-inference.llms.md#def-backdoor-criterion) | Definition | rme | 2 | 2 |
> | [G-computation estimator, direct standardization estimator](../chapters/causal-inference.llms.md#def-g-computation-estimator) | Definition | rme | 2 | 2 |
> | [The estimated rates of two groups are their crude rates](../chapters/count-regression.llms.md#thm-pois-two-group-mle) | Theorem | rme | 2 | 2 |
> | [Iteratively reweighted least squares for logistic regression](../chapters/fitting-logistic-regression-models.llms.md#def-irls) | Definition | rme | 2 | 2 |
> | [At the maximum likelihood estimate, the residuals times each covariate sum to zero](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-equations) | Theorem | rme | 2 | 2 |
> | [Breslow estimator of the baseline cumulative hazard, Breslow’s estimator](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-baseline-cuhaz-est) | Definition | rme | 2 | 2 |
> | [Breslow’s partial likelihood for tied failures](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-ties) | Definition | rme | 2 | 2 |
> | [Per-interval likelihood factor](../chapters/fitting-proportional-hazards-models.llms.md#def-interval-lik-factor) | Definition | rme | 1 | 2 |
> | [The probability of an event is a “which subject” factor times a “whether” factor](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-event-chain-rule) | Lemma | rme | 1 | 2 |
> | [The survival function at a grid time is a product over the grid intervals](../chapters/fitting-proportional-hazards-models.llms.md#lem-surv-discretized) | Lemma | rme | 1 | 2 |
> | [The full log-likelihood is a sum over the subjects](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-full-loglik) | Theorem | rme | 2 | 2 |
> | [Bin indicator](../chapters/generalized-additive-models.llms.md#def-bin-indicator) | Definition | rme | 2 | 2 |
> | [Natural cubic spline](../chapters/generalized-additive-models.llms.md#def-natural-cubic-spline) | Definition | rme | 2 | 2 |
> | [Tricube kernel](../chapters/generalized-additive-models.llms.md#def-tricube-kernel) | Definition | rme | 2 | 2 |
> | [Reference grid](../chapters/hers-linear-models.llms.md#def-reference-grid) | Definition | rme | 1 | 2 |
> | [The estimated standard error of each estimated mean is the same after an invertible change of the covariates](../chapters/hers-linear-models.llms.md#thm-se-invertible-change) | Theorem | rme | 2 | 2 |
> | [Between-imputation variance](../chapters/incomplete-data.llms.md#def-between-variance) | Definition | rme | 2 | 2 |
> | [Missing completely at random, MCAR](../chapters/incomplete-data.llms.md#def-mcar) | Definition | rme | 2 | 2 |
> | [Proxy variable](../chapters/incomplete-data.llms.md#def-proxy-variable) | Definition | rme | 1 | 2 |
> | [Breusch-Godfrey statistic](../chapters/independence-diagnostics.llms.md#def-breusch-godfrey-diagnostic) | Definition | rme | 2 | 2 |
> | [Durbin-Watson statistic](../chapters/independence-diagnostics.llms.md#def-durbin-watson-diagnostic) | Definition | rme | 2 | 2 |
> | [Crossed random effects](../chapters/intro-multilevel-models.llms.md#def-crossed-effects) | Definition | rme | 1 | 2 |
> | [Variance components](../chapters/intro-multilevel-models.llms.md#def-variance-components) | Definition | rme | 1 | 2 |
> | [The variance of a slope from clustered data is set by the covariate’s sums within clusters](../chapters/intro-multilevel-models.llms.md#lem-clustered-slope-variance) | Lemma | rme | 2 | 2 |
> | [The odds ratio between a group and a typical group is the exponential of its random effect](../chapters/intro-multilevel-models.llms.md#prp-group-odds) | Proposition | rme | 2 | 2 |
> | [The expected within-group mean square is the within-group variance](../chapters/intro-multilevel-models.llms.md#thm-ems-within) | Theorem | rme | 2 | 2 |
> | [Discrete-time risk](../chapters/intro-to-survival-analysis.llms.md#def-discrete-risk) | Definition | rme | 2 | 2 |
> | [An interval that starts at time](../chapters/intro-to-survival-analysis.llms.md#lem-interval-joint-prob) $t$ is part of the event $T \ge t$ | Lemma | rme | 1 | 2 |
> | [The estimated hazard of an exponential distribution is events divided by follow-up time](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp) | Theorem | rme | 2 | 2 |
> | [Cook’s distance](../chapters/linear-model-diagnostics.llms.md#def-cooks-distance) | Definition | rme | 2 | 2 |
> | [Levene’s test](../chapters/linear-model-diagnostics.llms.md#def-levene-test) | Definition | rme | 2 | 2 |
> | [Sum-to-zero parametrization](../chapters/linear-models-categorical-covariates-slides.llms.md#def-sum-to-zero-parametrization) | Definition | rme | 1 | 2 |
> | [The difference of two Gaussian deviances is the difference of the residual sums of squares divided by the variance](../chapters/linear-models-fit-and-selection.llms.md#cor-gaussian-deviance-difference) | Corollary | rme | 1 | 2 |
> | [Null model](../chapters/linear-models-fit-and-selection.llms.md#def-null-model) | Definition | rme | 1 | 2 |
> | [The deviance of ungrouped binary data is minus twice the log-likelihood](../chapters/linear-models-fit-and-selection.llms.md#thm-ungrouped-binary-deviance) | Theorem | rme | 2 | 2 |
> | [In simple linear regression, the variance of the estimated mean grows with the squared distance from the average covariate value](../chapters/linear-models-inference.llms.md#thm-var-fitted-slr) | Theorem | rme | 1 | 2 |
> | [The linear regression Hessian is minus the transposed design matrix times the design matrix, divided by the residual variance](../chapters/Linear-models-overview.llms.md#thm-linreg-hess) | Theorem | rme | 1 | 2 |
> | [The odds ratio is the exponential of the difference in log-odds](../chapters/logistic-regression.llms.md#lem-logistic-OR) | Lemma | rme | 1 | 2 |
> | [Generalized estimating equations](../chapters/marginal-models.llms.md#def-gee) | Definition | rme | 2 | 2 |
> | [The averaged log-odds have a slope between 0 and 1](../chapters/marginal-models.llms.md#lem-averaged-logit-slope) | Lemma | rme | 2 | 2 |
> | [Effective number of parameters](../chapters/mcmc-diagnostics.llms.md#def-effective-parameters) | Definition | rme | 2 | 2 |
> | [Markov chain](../chapters/mcmc.llms.md#def-markov-chain) | Definition | rme | 1 | 2 |
> | [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) | Definition | rme | 2 | 2 |
> | [Independent truncation](../chapters/nonparametric-survival-analysis.llms.md#def-independent-truncation) | Definition | rme | 2 | 2 |
> | [Expected number of failures under the null hypothesis](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-expected) | Definition | rme | 2 | 2 |
> | [Log-rank statistic, two groups](../chapters/nonparametric-survival-analysis.llms.md#thm-logrank-two-group) | Theorem | rme | 1 | 2 |
> | [The Nelson-Aalen survival estimate is a product over the event times](../chapters/nonparametric-survival-analysis.llms.md#thm-na-surv-product) | Theorem | rme | 1 | 2 |
> | [Causal marginal risk ratio, CMRR, causal risk ratio](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-rr) | Definition | rme | 2 | 2 |
> | [Conditional risk ratio](../chapters/odds-ratio-alternatives.llms.md#def-cond-rrr) | Definition | rme | 2 | 2 |
> | [Exposed-subgroup predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-subgroup-predictive-margin) | Definition | rme | 2 | 2 |
> | [G-computation is consistent for the causal marginal risk](../chapters/odds-ratio-alternatives.llms.md#thm-g-computation-consistency) | Theorem | rme | 2 | 2 |
> | [The observed marginal risk is a conditional expectation](../chapters/odds-ratio-alternatives.llms.md#thm-observed-marginal-risk) | Theorem | rme | 2 | 2 |
> | [Under an identity link, the marginal mean needs only the mean of the other covariate](../chapters/odds-ratio-objections.llms.md#thm-marginal-mean-identity) | Theorem | rme | 2 | 2 |
> | [Negative binomial regression model](../chapters/overdispersion-excess-zeros.llms.md#def-nb-reg) | Definition | rme | 2 | 2 |
> | [Quasipoisson regression](../chapters/overdispersion-excess-zeros.llms.md#def-quasipoisson) | Definition | rme | 2 | 2 |
> | [Structural zero](../chapters/overdispersion-excess-zeros.llms.md#def-structural-zero) | Definition | rme | 2 | 2 |
> | [Exponential regression model](../chapters/parametric-survival-models.llms.md#def-exp-reg) | Definition | rme | 2 | 2 |
> | [The cumulative hazard in an AFT model is the baseline one at the rescaled time](../chapters/parametric-survival-models.llms.md#thm-aft-cuhaz) | Theorem | rme | 1 | 2 |
> | [The Weibull cumulative hazard is a power of time](../chapters/parametric-survival-models.llms.md#thm-weibull-cuhaz) | Theorem | rme | 2 | 2 |
> | [A Weibull proportional hazards model rescales the time in the baseline survival function](../chapters/parametric-survival-models.llms.md#thm-weibull-ph-aft) | Theorem | rme | 2 | 2 |
> | [C-statistic](../chapters/predictor-selection.llms.md#def-c-statistic) | Definition | rme | 2 | 2 |
> | [Comparable pair](../chapters/predictor-selection.llms.md#def-comparable-pair) | Definition | rme | 2 | 2 |
> | [Youden’s J statistic](../chapters/predictor-selection.llms.md#def-youden-j) | Definition | rme | 2 | 2 |
> | [Proportional hazards](../chapters/proportional-hazards-models.llms.md#def-pha) | Definition | rme | 2 | 2 |
> | [Spatial autocorrelation, spatial dependence](../chapters/spatial-statistics.llms.md#def-spatial-autocorrelation) | Definition | rme | 1 | 2 |
> | [Spatial weight](../chapters/spatial-statistics.llms.md#def-spatial-weights) | Definition | rme | 2 | 2 |
> | [Conditional logistic regression](../chapters/study-designs.llms.md#def-conditional-logistic) | Definition | rme | 2 | 2 |
> | [The odds in a sample are the population odds times a ratio of sampling probabilities](../chapters/study-designs.llms.md#prp-odds-sampled) | Proposition | rme | 1 | 2 |
> | [Hat matrix times a vector is its orthogonal projection onto the column space](https://morrison-lab.github.io/sds/correlation-regression.html#thm-hat-matrix-projects) | Theorem | sds | 1 | 2 |
> | [Replicates](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-replicates) | Definition | sds | 1 | 2 |
> | [Sample median](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-median) | Definition | sds | 2 | 2 |
> | [Sample proportion](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-proportion) | Definition | sds | 2 | 2 |
> | [Null deviance of a GLM](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-null-deviance) | Definition | sds | 1 | 2 |
> | [F-distribution](https://morrison-lab.github.io/sds/inference.html#def-f-dist) | Definition | sds | 2 | 2 |
> | [Central limit theorem for MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle) | Theorem | sds | 1 | 2 |
> | [Bayesian information criterion (BIC)](https://morrison-lab.github.io/sds/model-validation.html#def-bic) | Definition | sds | 2 | 2 |
> | [Empirical CDF](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) | Definition | sds | 2 | 2 |
> | [Prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) | Definition | sds | 2 | 2 |
> | [The exponential function lies above its tangent line at zero](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-exp-above-tangent) | Theorem | vcods | 2 | 2 |
> | [causal path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-causal-path) | Definition | cie | 1 | 1 |
> | [Off-diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-off-diagonal-entry) | Definition | lads | 1 | 1 |
> | [Coefficients of a linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-lincom-coefficient) | Definition | lads | 1 | 1 |
> | [Area under the ROC curve (ROC AUC)](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-auc) | Definition | lds | 1 | 1 |
> | [Receiver operating characteristic (ROC) curve](https://morrison-lab.github.io/lds/chapters/detection-thresholds.html#def-roc-curve) | Definition | lds | 1 | 1 |
> | [Derivation](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-derivation) | Definition | mcs | 1 | 1 |
> | [Result](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-result) | Definition | mcs | 1 | 1 |
> | [Graph of a function](https://morrison-lab.github.io/mcs/chapters/functions.html#def-graph) | Definition | mcs | 1 | 1 |
> | [Intersection](https://morrison-lab.github.io/mcs/chapters/set-operations.html#def-intersection) | Definition | mcs | 1 | 1 |
> | [A subset is its own intersection](https://morrison-lab.github.io/mcs/chapters/set-proofs.html#thm-subset-intersection) | Theorem | mcs | 1 | 1 |
> | [Substituting equivalent expressions](https://morrison-lab.github.io/mds/algebra-basics.html#thm-substitution) | Theorem | mds | 1 | 1 |
> | [Chord](https://morrison-lab.github.io/mds/algebra-convexity.html#def-chord) | Definition | mds | 1 | 1 |
> | [Strictly convex function](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-convex) | Definition | mds | 1 | 1 |
> | [Logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) | Definition | mds | 1 | 1 |
> | [Linear approximation (first-order Taylor approximation, first-order Taylor expansion)](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-linear-approximation) | Definition | mds | 1 | 1 |
> | [Smooth function (infinitely differentiable function)](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-smooth-function) | Definition | mds | 1 | 1 |
> | [Derivative of natural logarithm](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-deriv-log) | Theorem | mds | 1 | 1 |
> | [The integral of an even function over a symmetric interval is twice its integral over the right half](https://morrison-lab.github.io/mds/calculus-ftc.html#thm-integral-even-function) | Theorem | mds | 1 | 1 |
> | [Improper integral to infinity](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-improper-integral) | Definition | mds | 1 | 1 |
> | [Limit of a function at infinity](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-limit-at-infinity) | Definition | mds | 1 | 1 |
> | [Measurable function](https://morrison-lab.github.io/mds/measures-integrals.html#def-measurable-function) | Definition | mds | 1 | 1 |
> | [Conditional expectation is linear](https://morrison-lab.github.io/pds/conditional-expectation.html#thm-cond-linearity) | Theorem | pds | 1 | 1 |
> | [Variance of a sum of two random variables](https://morrison-lab.github.io/pds/covariance-matrix.html#cor-var-lincom2) | Corollary | pds | 1 | 1 |
> | [Gaussian distributions are closed under affine transformations](https://morrison-lab.github.io/pds/cumulative-distributions.html#thm-normal-affine) | Theorem | pds | 1 | 1 |
> | [The gamma distribution with shape 1 is the exponential](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-exponential) | Corollary | pds | 1 | 1 |
> | [Offset](https://morrison-lab.github.io/pds/distributions.html#def-offset) | Definition | pds | 1 | 1 |
> | [Mean and variance of the binomial distribution](https://morrison-lab.github.io/pds/distributions.html#thm-binomial-moments) | Theorem | pds | 1 | 1 |
> | [Law of the Unconscious Statistician (LOTUS)](https://morrison-lab.github.io/pds/expectation.html#thm-lotus) | Theorem | pds | 1 | 1 |
> | [Functions of separate groups of independent random variables are independent](https://morrison-lab.github.io/pds/independence.html#thm-indpt-groups) | Theorem | pds | 1 | 1 |
> | [Conditional density with respect to a measure](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-density) | Definition | pds | 1 | 1 |
> | [Mean and variance of a sample mean of IID random variables](https://morrison-lab.github.io/pds/limit-theorems.html#cor-mean-iid-moments) | Corollary | pds | 1 | 1 |
> | [p neg](https://morrison-lab.github.io/pds/probability-basics.html#cor-p-neg) | Corollary | pds | 1 | 1 |
> | [Stochastic process, random process](https://morrison-lab.github.io/pds/random-variables.html#def-stochastic-process) | Definition | pds | 1 | 1 |
> | [discrete hazard unit interval](https://morrison-lab.github.io/pds/survival-hazard.html#cor-discrete-hazard-unit-interval) | Corollary | pds | 1 | 1 |
> | [LASSO estimate](../chapters/automated-predictor-selection.llms.md#def-lasso) | Definition | rme | 1 | 1 |
> | [Prediction sum of squares (predicted residual sum of squares, PRESS)](../chapters/automated-predictor-selection.llms.md#def-press) | Definition | rme | 1 | 1 |
> | [AIC compares nested models as a likelihood ratio test does](../chapters/automated-predictor-selection.llms.md#thm-aic-lrt) | Theorem | rme | 1 | 1 |
> | [Odds are equal exactly when probabilities are equal](../chapters/binary-outcome-associations.llms.md#cor-equal-odds) | Corollary | rme | 1 | 1 |
> | [Treatment group](../chapters/binary-outcome-associations.llms.md#def-treatment-group) | Definition | rme | 1 | 1 |
> | [The logit function is the log of the probability divided by one minus the probability](../chapters/binary-outcome-associations.llms.md#thm-logit-function) | Theorem | rme | 1 | 1 |
> | [The probability of an event is a function of its log-odds](../chapters/binary-outcome-associations.llms.md#thm-prob-from-logodds) | Theorem | rme | 1 | 1 |
> | [Additive risk model](../chapters/binary-outcome-link-functions.llms.md#def-additive-risk-model) | Definition | rme | 1 | 1 |
> | [Modified Poisson regression](../chapters/binary-outcome-link-functions.llms.md#def-modified-poisson) | Definition | rme | 1 | 1 |
> | [The Poisson variance of a log risk ratio is the log-binomial variance plus 1 over each group size](../chapters/binary-outcome-link-functions.llms.md#thm-poisson-rr-variance) | Theorem | rme | 1 | 1 |
> | [Cox model with time-dependent covariates](../chapters/building-cox-models.llms.md#def-cox-time-dependent) | Definition | rme | 1 | 1 |
> | [Fine-Gray model, proportional subdistribution hazards model](../chapters/building-cox-models.llms.md#def-fine-gray) | Definition | rme | 1 | 1 |
> | [Covariate-by-time interaction in a Cox model](../chapters/building-cox-models.llms.md#def-ph-time-interaction) | Definition | rme | 1 | 1 |
> | [Scaled Schoenfeld residual](../chapters/building-cox-models.llms.md#def-scaled-schoenfeld) | Definition | rme | 1 | 1 |
> | [Score residual](../chapters/building-cox-models.llms.md#def-score-residual) | Definition | rme | 1 | 1 |
> | [Minus the log of a uniform random variable has an exponential distribution with rate 1](../chapters/building-cox-models.llms.md#lem-nlog-uniform) | Lemma | rme | 1 | 1 |
> | [The survival function at the event time has a uniform distribution](../chapters/building-cox-models.llms.md#lem-surv-uniform) | Lemma | rme | 1 | 1 |
> | [The hazard is the sum of the cause-specific hazards](../chapters/building-cox-models.llms.md#thm-cause-hazard-sum) | Theorem | rme | 1 | 1 |
> | [The hazard ratio between strata is the ratio of their baseline hazards times a constant](../chapters/building-cox-models.llms.md#thm-stratified-cox-hr) | Theorem | rme | 1 | 1 |
> | [The subdistribution hazard determines the cumulative incidence](../chapters/building-cox-models.llms.md#thm-subdist-cif) | Theorem | rme | 1 | 1 |
> | [With a canonical link and an intercept term, the residuals add up to zero](../chapters/canonical-links.llms.md#cor-canonical-resid-sum) | Corollary | rme | 1 | 1 |
> | [Under additive hazards, a randomized trial’s groups stay balanced among the people still at risk](../chapters/causal-hazard-contrasts.llms.md#thm-additive-balance) | Theorem | rme | 1 | 1 |
> | [Balancing score](../chapters/causal-inference.llms.md#def-balancing-score) | Definition | rme | 1 | 1 |
> | [Collider](../chapters/causal-inference.llms.md#def-collider) | Definition | rme | 1 | 1 |
> | [Fundamental problem of causal inference](../chapters/causal-inference.llms.md#def-fundamental-problem) | Definition | rme | 1 | 1 |
> | [Identified](../chapters/causal-inference.llms.md#def-identified) | Definition | rme | 1 | 1 |
> | [Inverse probability weighted estimator](../chapters/causal-inference.llms.md#def-ipw-estimator) | Definition | rme | 1 | 1 |
> | [Pseudo-population](../chapters/causal-inference.llms.md#def-pseudo-population) | Definition | rme | 1 | 1 |
> | [Treatment is exchangeable given a set that satisfies the backdoor criterion](../chapters/causal-inference.llms.md#prp-backdoor-exchangeability) | Proposition | rme | 1 | 1 |
> | [Averaging the stratum means over the population gives the mean potential outcome](../chapters/causal-inference.llms.md#thm-standardization) | Theorem | rme | 1 | 1 |
> | [Deviance residual in Poisson regression](../chapters/count-regression.llms.md#def-pois-deviance-residual) | Definition | rme | 1 | 1 |
> | [Pearson residual in Poisson regression](../chapters/count-regression.llms.md#def-pois-pearson-residual) | Definition | rme | 1 | 1 |
> | [Given their sum, one of two Poisson counts is binomial](../chapters/count-regression.llms.md#thm-pois-conditional-binomial) | Theorem | rme | 1 | 1 |
> | [Poisson regression reproduces observed totals](../chapters/count-regression.llms.md#thm-pois-fitted-totals) | Theorem | rme | 1 | 1 |
> | [A step of iteratively reweighted least squares is a Newton-Raphson step](../chapters/fitting-logistic-regression-models.llms.md#thm-irls-newton) | Theorem | rme | 1 | 1 |
> | [The logistic log-likelihood is concave](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-loglik-concave) | Theorem | rme | 1 | 1 |
> | [The estimated logistic regression coefficients are approximately Gaussian for large samples](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-mle-distribution) | Theorem | rme | 1 | 1 |
> | [The likelihood is approximately a product of per-interval factors](../chapters/fitting-proportional-hazards-models.llms.md#lem-lik-by-interval) | Lemma | rme | 1 | 1 |
> | [The best jump is one divided by the risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-breslow-mle) | Lemma | rme | 1 | 1 |
> | [The partial likelihood contribution approximates the “which subject” factor](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-which-subject) | Lemma | rme | 1 | 1 |
> | [The fitted values of penalized least squares are the smoother matrix times the outcomes](../chapters/generalized-additive-models.llms.md#cor-penalized-fitted-values) | Corollary | rme | 1 | 1 |
> | [Effective degrees of freedom](../chapters/generalized-additive-models.llms.md#def-effective-degrees-of-freedom) | Definition | rme | 1 | 1 |
> | [Local regression estimate at](../chapters/generalized-additive-models.llms.md#def-local-regression) $x_0$ | Definition | rme | 1 | 1 |
> | [Smoothing spline with an infinite penalty is the least-squares line](../chapters/generalized-additive-models.llms.md#thm-smoothing-spline-large-penalty) | Theorem | rme | 1 | 1 |
> | [A truncated power function is a spline](../chapters/generalized-additive-models.llms.md#thm-truncated-power-spline) | Theorem | rme | 1 | 1 |
> | [The confidence interval for each mean is the same after an invertible change of the covariates](../chapters/hers-linear-models.llms.md#cor-ci-invertible-change) | Corollary | rme | 1 | 1 |
> | [Estimated marginal mean, least-squares mean](../chapters/hers-linear-models.llms.md#def-emmean) | Definition | rme | 1 | 1 |
> | [Delta adjustment](../chapters/incomplete-data.llms.md#def-delta-adjustment) | Definition | rme | 1 | 1 |
> | [Missingness graph, m-graph](../chapters/incomplete-data.llms.md#def-m-graph) | Definition | rme | 1 | 1 |
> | [Within-imputation variance](../chapters/incomplete-data.llms.md#def-within-variance) | Definition | rme | 1 | 1 |
> | [Complete cases have the right conditional distribution when completeness doesn’t depend on the outcome](../chapters/incomplete-data.llms.md#thm-cc-conditional) | Theorem | rme | 1 | 1 |
> | [The complete-case mean is off by a covariance divided by the chance of a complete case](../chapters/incomplete-data.llms.md#thm-cc-mean-bias) | Theorem | rme | 1 | 1 |
> | [Autocorrelation of a covariate](../chapters/independence-diagnostics.llms.md#def-covariate-autocorrelation) | Definition | rme | 1 | 1 |
> | [Lag-1 residual autocorrelation](../chapters/independence-diagnostics.llms.md#def-resid-autocorrelation) | Definition | rme | 1 | 1 |
> | [The correlation of first-order autoregressive errors is a power of their coefficient](../chapters/independence-diagnostics.llms.md#prp-ar1-error-correlation) | Proposition | rme | 1 | 1 |
> | [Two-way crossed random-effects model](../chapters/intro-multilevel-models.llms.md#def-crossed-re) | Definition | rme | 1 | 1 |
> | [Intraclass correlation](../chapters/intro-multilevel-models.llms.md#def-icc) | Definition | rme | 1 | 1 |
> | [Method-of-moments estimators of the variance components](../chapters/intro-multilevel-models.llms.md#def-mom-vc) | Definition | rme | 1 | 1 |
> | [The expected batch mean square adds the batch variance times the batch size](../chapters/intro-multilevel-models.llms.md#thm-ems-nested-batch) | Theorem | rme | 1 | 1 |
> | [The expected laboratory mean square adds the measurements per laboratory times the laboratory variance](../chapters/intro-multilevel-models.llms.md#thm-ems-nested-top) | Theorem | rme | 1 | 1 |
> | [The expected between-group mean square adds the group size times the between-group variance](../chapters/intro-multilevel-models.llms.md#thm-ems-one-way) | Theorem | rme | 1 | 1 |
> | [The partial-pooling estimate of a group mean is a weighted average](../chapters/intro-multilevel-models.llms.md#thm-partial-pooling) | Theorem | rme | 1 | 1 |
> | [The covariance in the one-way model depends on whether two observations share a group](../chapters/intro-multilevel-models.llms.md#thm-re-cov) | Theorem | rme | 1 | 1 |
> | [Inverse link, inverse link function](../chapters/Intro-to-GLMs.llms.md#def-inverse-link) | Definition | rme | 1 | 1 |
> | [Incidence rate](../chapters/intro-to-survival-analysis.llms.md#def-incidence-rate) | Definition | rme | 1 | 1 |
> | [Log-logistic distribution](../chapters/intro-to-survival-analysis.llms.md#def-loglogistic) | Definition | rme | 1 | 1 |
> | [The event time’s factor of the likelihood is its survival function, times its hazard if the event was observed](../chapters/intro-to-survival-analysis.llms.md#prp-lik-hazard-survival) | Proposition | rme | 1 | 1 |
> | [The hat matrix gives the covariance of two residuals](../chapters/linear-model-diagnostics.llms.md#cor-resid-cov) | Corollary | rme | 1 | 1 |
> | [Auxiliary regression](../chapters/linear-model-diagnostics.llms.md#def-auxiliary-regression) | Definition | rme | 1 | 1 |
> | [Deviation of an observation from its subpopulation mean](../chapters/linear-model-diagnostics.llms.md#def-deviation-subpop-mean) | Definition | rme | 1 | 1 |
> | [Leaving out one observation shifts the coefficient estimates by a multiple of its residual](../chapters/linear-model-diagnostics.llms.md#lem-loo-coef-change) | Lemma | rme | 1 | 1 |
> | [Cell means parametrization](../chapters/linear-models-categorical-covariates-slides.llms.md#def-cell-means-parametrization) | Definition | rme | 1 | 1 |
> | [Corner-point parametrization](../chapters/linear-models-categorical-covariates-slides.llms.md#def-corner-point-parametrization) | Definition | rme | 1 | 1 |
> | [The intercept term in the sum-to-zero parametrization is the average of the level means](../chapters/linear-models-categorical-covariates-slides.llms.md#thm-sum-to-zero-intercept) | Theorem | rme | 1 | 1 |
> | [Without replicates, the deviance of a Gaussian linear model is its residual sum of squares divided by the variance](../chapters/linear-models-fit-and-selection.llms.md#cor-gaussian-deviance-no-replicates) | Corollary | rme | 1 | 1 |
> | [Null deviance](../chapters/linear-models-fit-and-selection.llms.md#def-null-deviance) | Definition | rme | 1 | 1 |
> | [Replicates](../chapters/linear-models-fit-and-selection.llms.md#def-replicates) | Definition | rme | 1 | 1 |
> | [Rotating independent Gaussian errors gives independent standard Gaussian variables](../chapters/linear-models-fit-and-selection.llms.md#lem-rotated-errors) | Lemma | rme | 1 | 1 |
> | [Setting one coefficient to a chosen value raises the residual sum of squares](../chapters/linear-models-fit-and-selection.llms.md#lem-rss-one-coef) | Lemma | rme | 1 | 1 |
> | [If the reduced model holds, each model’s residual sum of squares is a sum of squared rotated errors](../chapters/linear-models-fit-and-selection.llms.md#lem-rss-rotated) | Lemma | rme | 1 | 1 |
> | [The likelihood ratio statistic of two nested linear models is an increasing function of their partial F-statistic](../chapters/linear-models-fit-and-selection.llms.md#thm-lrt-from-partial-F) | Theorem | rme | 1 | 1 |
> | [The partial F-statistic is the deviance drop per extra coefficient, divided by the full model’s scaled residual sum of squares](../chapters/linear-models-fit-and-selection.llms.md#thm-partial-F-from-deviance) | Theorem | rme | 1 | 1 |
> | [Adding predictors never increases the RSS](../chapters/linear-models-fit-and-selection.llms.md#thm-rss-added-predictors) | Theorem | rme | 1 | 1 |
> | [Centered term](../chapters/linear-models-inference.llms.md#def-centered-term) | Definition | rme | 1 | 1 |
> | [In simple linear regression, the estimated standard error of the estimated mean grows with the distance from the average covariate value](../chapters/linear-models-inference.llms.md#prp-se-fitted-slr) | Proposition | rme | 1 | 1 |
> | [The Fisher information for](../chapters/linear-models-inference.llms.md#thm-lm-fisher-info) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is proportional to ${\mathbf{X}}^{\top} \mathbf{X}$ | Theorem | rme | 1 | 1 |
> | [Prediction interval: with probability](../chapters/linear-models-inference.llms.md#thm-prediction-interval) $1 - \alpha$, a new observation differs from its predicted value by at most a $t$ quantile times the estimated standard error of the prediction error | Theorem | rme | 1 | 1 |
> | [General procedure for interpreting a regression coefficient](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) | Definition | rme | 1 | 1 |
> | [The sum of squared errors is a quadratic polynomial in the coefficients](../chapters/Linear-models-overview.llms.md#lem-linreg-ssd-expanded) | Lemma | rme | 1 | 1 |
> | [The log-likelihood of one observation is a constant minus its squared error, divided by twice the residual variance](../chapters/Linear-models-overview.llms.md#prp-linreg-loglik-i) | Proposition | rme | 1 | 1 |
> | [The maximum likelihood estimate of the linear regression coefficients solves the normal equations](../chapters/Linear-models-overview.llms.md#thm-linreg-beta-mle) | Theorem | rme | 1 | 1 |
> | [The odds ratio is the exponential of](../chapters/logistic-regression.llms.md#cor-logistic-OR) $\Delta\eta$ | Corollary | rme | 1 | 1 |
> | [Odds multiplier](../chapters/logistic-regression.llms.md#def-odds-multiplier) | Definition | rme | 1 | 1 |
> | [The difference in log-odds is linear in the covariates](../chapters/logistic-regression.llms.md#lem-diff-logodds) | Lemma | rme | 1 | 1 |
> | [The likelihood of independent binary outcomes is a product of event and non-event probabilities](../chapters/logistic-regression.llms.md#thm-bernoulli-lik-general) | Theorem | rme | 1 | 1 |
> | [Derivative of odds function](../chapters/logistic-regression.llms.md#thm-deriv-odds) | Theorem | rme | 1 | 1 |
> | [The odds ratio is the exponential of](../chapters/logistic-regression.llms.md#thm-logistic-OR) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ | Theorem | rme | 1 | 1 |
> | [The population-averaged log odds ratio is closer to zero than the cluster-specific one](../chapters/marginal-models.llms.md#thm-averaged-odds-ratio) | Theorem | rme | 1 | 1 |
> | [Deviance information criterion](../chapters/mcmc-diagnostics.llms.md#def-dic) | Definition | rme | 1 | 1 |
> | [Acceptance ratio](../chapters/mcmc.llms.md#def-acceptance-ratio) | Definition | rme | 1 | 1 |
> | [First-order autoregressive chain](../chapters/mcmc.llms.md#def-ar1-chain) | Definition | rme | 1 | 1 |
> | [Burn-in](../chapters/mcmc.llms.md#def-burnin) | Definition | rme | 1 | 1 |
> | [Full conditional distribution](../chapters/mcmc.llms.md#def-full-conditional) | Definition | rme | 1 | 1 |
> | [Stationary distribution](../chapters/mcmc.llms.md#def-stationary-distribution) | Definition | rme | 1 | 1 |
> | [Binned residual](../chapters/multiple-logistic-regression.llms.md#def-binned-residual) | Definition | rme | 1 | 1 |
> | [Hosmer-Lemeshow statistic](../chapters/multiple-logistic-regression.llms.md#def-hosmer-lemeshow-stat) | Definition | rme | 1 | 1 |
> | [Pearson chi-squared statistic for covariate patterns](../chapters/multiple-logistic-regression.llms.md#def-pearson-chisq-logistic) | Definition | rme | 1 | 1 |
> | [Standardized Pearson residual](../chapters/multiple-logistic-regression.llms.md#def-standardized-pearson-residual) | Definition | rme | 1 | 1 |
> | [The Pearson residual of one binary outcome is determined by the outcome and the estimated odds](../chapters/multiple-logistic-regression.llms.md#prp-ungrouped-pearson-resid) | Proposition | rme | 1 | 1 |
> | [The deviance residual is a Pearson residual with another probability in its standard error](../chapters/multiple-logistic-regression.llms.md#thm-deviance-pearson-resid) | Theorem | rme | 1 | 1 |
> | [The saturated model for binary outcomes fits each covariate pattern with its observed proportion](../chapters/multiple-logistic-regression.llms.md#thm-saturated-mle) | Theorem | rme | 1 | 1 |
> | [The age coefficient is the slope of the log-odds of CHD over age for type B personalities](../chapters/multiple-logistic-regression.llms.md#thm-wcgs-age-slope) | Theorem | rme | 1 | 1 |
> | [The interaction coefficient is a difference between two slopes of the log-odds over age](../chapters/multiple-logistic-regression.llms.md#thm-wcgs-interaction) | Theorem | rme | 1 | 1 |
> | [The intercept term is the log-odds of CHD at age 0 for type B personalities](../chapters/multiple-logistic-regression.llms.md#thm-wcgs-intercept) | Theorem | rme | 1 | 1 |
> | [The personality coefficient is a difference in log-odds of CHD at age 0](../chapters/multiple-logistic-regression.llms.md#thm-wcgs-personality) | Theorem | rme | 1 | 1 |
> | [Approximate log-rank statistic](../chapters/nonparametric-survival-analysis.llms.md#def-approx-logrank) | Definition | rme | 1 | 1 |
> | [Kaplan-Meier estimator of the cumulative hazard](../chapters/nonparametric-survival-analysis.llms.md#def-km-cuhaz-est) | Definition | rme | 1 | 1 |
> | [Observed minus expected score](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-score) | Definition | rme | 1 | 1 |
> | [Log-rank test, Mantel-Cox test](../chapters/nonparametric-survival-analysis.llms.md#def-logrank-test) | Definition | rme | 1 | 1 |
> | [Conditional survival is a ratio of survival function values](../chapters/nonparametric-survival-analysis.llms.md#lem-cond-surv-ratio) | Lemma | rme | 1 | 1 |
> | [With independent truncation, the people under observation have the population’s chance of an event](../chapters/nonparametric-survival-analysis.llms.md#thm-delayed-entry-hazard) | Theorem | rme | 1 | 1 |
> | [Greenwood’s estimator for variance of Kaplan-Meier survival estimator](../chapters/nonparametric-survival-analysis.llms.md#thm-greenwood) | Theorem | rme | 1 | 1 |
> | [Reaching a possible event time is equivalent to surviving past the previous one](../chapters/nonparametric-survival-analysis.llms.md#thm-km-gaps) | Theorem | rme | 1 | 1 |
> | [The Nelson-Aalen survival estimate is at least the Kaplan-Meier estimate](../chapters/nonparametric-survival-analysis.llms.md#thm-na-above-km) | Theorem | rme | 1 | 1 |
> | [Causal marginal risk difference, CMRD, causal risk difference](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-rd) | Definition | rme | 1 | 1 |
> | [Collapsibility](../chapters/odds-ratio-alternatives.llms.md#def-collapsibility) | Definition | rme | 1 | 1 |
> | [Conditional risk difference](../chapters/odds-ratio-alternatives.llms.md#def-cond-rd) | Definition | rme | 1 | 1 |
> | [The causal marginal risk ratio is a weighted average of the conditional risk ratios](../chapters/odds-ratio-alternatives.llms.md#thm-causal-rr-weighted-average) | Theorem | rme | 1 | 1 |
> | [A covariance is what separates the marginal odds ratio from a constant conditional one](../chapters/odds-ratio-alternatives.llms.md#thm-marginal-or-covariance) | Theorem | rme | 1 | 1 |
> | [An identity link keeps the marginal mean linear](../chapters/odds-ratio-objections.llms.md#thm-marginal-mean-nonindep) | Theorem | rme | 1 | 1 |
> | [An interaction can make the marginal mean quadratic](../chapters/odds-ratio-objections.llms.md#thm-marginal-mean-nonindep-interaction) | Theorem | rme | 1 | 1 |
> | [The variance of a hurdle Poisson model depends on its mean and its untruncated Poisson mean](../chapters/overdispersion-excess-zeros.llms.md#thm-hurdle-variance) | Theorem | rme | 1 | 1 |
> | [The robust variance of a two-group log rate ratio is a sum of one term per group](../chapters/overdispersion-excess-zeros.llms.md#thm-robust-two-group) | Theorem | rme | 1 | 1 |
> | [At one covariate pattern, a zero-inflated Poisson model is a hurdle Poisson model with extra zeros](../chapters/overdispersion-excess-zeros.llms.md#thm-zip-as-hurdle) | Theorem | rme | 1 | 1 |
> | [Gamma regression model](../chapters/parametric-survival-models.llms.md#def-gamma-regression) | Definition | rme | 1 | 1 |
> | [Standard extreme value distribution](../chapters/parametric-survival-models.llms.md#def-std-extreme-value) | Definition | rme | 1 | 1 |
> | [An AFT model rescales both the time and the size of the baseline hazard](../chapters/parametric-survival-models.llms.md#thm-aft-hazard) | Theorem | rme | 1 | 1 |
> | [An exponential AFT model raises the baseline survival function to a power](../chapters/parametric-survival-models.llms.md#thm-exp-aft-surv) | Theorem | rme | 1 | 1 |
> | [Changing the unit of time multiplies the hazard by the size of the new unit](../chapters/parametric-survival-models.llms.md#thm-time-unit-hazard) | Theorem | rme | 1 | 1 |
> | [Change in estimate](../chapters/predictor-selection.llms.md#def-change-in-estimate) | Definition | rme | 1 | 1 |
> | [Concordant pair](../chapters/predictor-selection.llms.md#def-concordant-pair) | Definition | rme | 1 | 1 |
> | [Instrumental variable](../chapters/predictor-selection.llms.md#def-instrumental-variable) | Definition | rme | 1 | 1 |
> | [Negative confounding](../chapters/predictor-selection.llms.md#def-negative-confounding) | Definition | rme | 1 | 1 |
> | [Testimation bias](../chapters/predictor-selection.llms.md#def-testimation-bias) | Definition | rme | 1 | 1 |
> | [Adjustment multiplies the squared standard error by a ratio of residual variances and by the variance inflation factor](../chapters/predictor-selection.llms.md#thm-adjusted-se-ratio) | Theorem | rme | 1 | 1 |
> | [Balanced accuracy is a rescaled Youden’s J](../chapters/predictor-selection.llms.md#thm-balanced-accuracy-youden) | Theorem | rme | 1 | 1 |
> | [The estimated coefficient of the primary predictor is the same after an invertible change of the adjustment variables](../chapters/predictor-selection.llms.md#thm-recode-adjustment) | Theorem | rme | 1 | 1 |
> | [The slope without a second predictor is the adjusted slope plus a shift](../chapters/predictor-selection.llms.md#thm-unadjusted-slope) | Theorem | rme | 1 | 1 |
> | [The hazard ratio is the exponential of the difference in log-hazards](../chapters/proportional-hazards-models.llms.md#cor-hazard-ratio-diffloghaz) | Corollary | rme | 1 | 1 |
> | [Restricted mean survival time](../chapters/proportional-hazards-models.llms.md#def-rmst) | Definition | rme | 1 | 1 |
> | [Constant hazard of the exponential distribution](../chapters/proportional-hazards-models.llms.md#thm-exp-hazard) | Theorem | rme | 1 | 1 |
> | [The hazard ratio is the exponential of](../chapters/proportional-hazards-models.llms.md#thm-hazard-ratio-ph) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ at every time | Theorem | rme | 1 | 1 |
> | [Log cumulative hazards are parallel under proportional hazards](../chapters/proportional-hazards-models.llms.md#thm-log-cuhaz-parallel) | Theorem | rme | 1 | 1 |
> | [The log hazard ratio for one covariate is the covariate’s difference times its coefficient](../chapters/proportional-hazards-models.llms.md#thm-ph-one-covariate) | Theorem | rme | 1 | 1 |
> | [Survival functions are powers of the baseline survival function](../chapters/proportional-hazards-models.llms.md#thm-ph-surv) | Theorem | rme | 1 | 1 |
> | [Exponential correlation function](../chapters/spatial-statistics.llms.md#def-exponential-correlation) | Definition | rme | 1 | 1 |
> | [Moran’s I](../chapters/spatial-statistics.llms.md#def-morans-i) | Definition | rme | 1 | 1 |
> | [The conditional odds ratio for matched pairs is a ratio of discordant pairs](../chapters/study-designs.llms.md#thm-matched-pairs-or) | Theorem | rme | 1 | 1 |
> | [The odds ratio in a sample is the population odds ratio times a sampling factor](../chapters/study-designs.llms.md#thm-or-sampled) | Theorem | rme | 1 | 1 |
> | [Prevalence odds are the rate of new cases times the mean duration](../chapters/study-designs.llms.md#thm-prevalence-odds) | Theorem | rme | 1 | 1 |
> | [Prevalence](https://morrison-lab.github.io/sds/classification.html#def-prevalence) | Definition | sds | 1 | 1 |
> | [Ordinal variable](https://morrison-lab.github.io/sds/data.html#def-ordinal-var) | Definition | sds | 1 | 1 |
> | [Mean squared error](https://morrison-lab.github.io/sds/estimation.html#def-mse) | Definition | sds | 1 | 1 |
> | [Exponential family](https://morrison-lab.github.io/sds/exponential-families.html#def-exponential-family) | Definition | sds | 1 | 1 |
> | [Coverage probability](https://morrison-lab.github.io/sds/inference.html#def-coverage-probability) | Definition | sds | 1 | 1 |
> | [Margin of error, radius, half-width](https://morrison-lab.github.io/sds/inference.html#def-margin-error) | Definition | sds | 1 | 1 |
> | [Significance level](https://morrison-lab.github.io/sds/inference.html#def-significance-level) | Definition | sds | 1 | 1 |
> | [A sum of squared standard Gaussians has a chi-square distribution](https://morrison-lab.github.io/sds/inference.html#thm-chi-square-sum-squares) | Theorem | sds | 1 | 1 |
> | [A ratio of independent scaled chi-squares has an F-distribution](https://morrison-lab.github.io/sds/inference.html#thm-f-ratio) | Theorem | sds | 1 | 1 |
> | [Wald confidence interval](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-ci) | Definition | sds | 1 | 1 |
> | [Wald test](https://morrison-lab.github.io/sds/intro-MLEs.html#def-wald-test) | Definition | sds | 1 | 1 |
> | [Wilks’ theorem](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks) | Theorem | sds | 1 | 1 |
> | [The Gaussian log-likelihood and the residual sum of squares have the same optimizers](https://morrison-lab.github.io/sds/least-squares-likelihood.html#cor-mle-ols) | Corollary | sds | 1 | 1 |
> | [coef t test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) | Definition | sds | 1 | 1 |
> | [Fisher scoring (method of scoring)](https://morrison-lab.github.io/sds/mle-data-examples.html#def-fisher-scoring) | Definition | sds | 1 | 1 |
> | [Power](https://morrison-lab.github.io/sds/mle-data-examples.html#def-power) | Definition | sds | 1 | 1 |
> | [Adjusted coefficient of determination](https://morrison-lab.github.io/sds/model-validation.html#def-adjusted-r-squared) | Definition | sds | 1 | 1 |
> | [Expected prediction error at a covariate value](https://morrison-lab.github.io/sds/model-validation.html#def-epe) | Definition | sds | 1 | 1 |
> | [Contrast](https://morrison-lab.github.io/sds/multiple-testing.html#def-contrast) | Definition | sds | 1 | 1 |
> | [Exchangeable random variables](https://morrison-lab.github.io/sds/permutation-tests.html#def-exchangeable) | Definition | sds | 1 | 1 |
> | [Partial F-test](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-partial-f-test) | Definition | sds | 1 | 1 |
> | [Total sum of squares](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-tss) | Definition | sds | 1 | 1 |
> | [First-order characterization of convexity](https://morrison-lab.github.io/vcods/optimization-convexity.html#thm-convex-first-order) | Theorem | vcods | 1 | 1 |
>
> Table 2.1: All results with at least one descendant, sorted by number of total descendants (most-foundational first).

Back to top
