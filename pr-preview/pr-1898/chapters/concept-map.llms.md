# Concept Map: Definitions and Results

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

Published

Last modified: 2026-12-27: 18:15:43 (UTC)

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

Each render reads the map from `chapters/dependency-graph.json`, which `tools/build_dependency_graph.py` builds from the cross-references in the source files. The same file draws the foldable “Dependencies” diagram under each definition and result.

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

There are 605 labeled definitions and results in the notes. They use 165 prerequisites from other sites, and there are 1318 direct dependency links in all.

# 1 Dependency diagram

[Figure 1](#fig-concept-map) shows the [results](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) that at least one other result uses, laid out so that connected results sit near each other. Color encodes the type of result, and the prerequisites on other sites are gray. Results that nothing else uses are omitted from the diagram. Node labels are larger for results with more total descendants, so the most foundational results are visually prominent. The most foundational results (most descendants) appear near the center. Long names are abbreviated in the diagram. [Table 1](#tbl-descendants) gives each result’s full name. Labels are shifted to avoid overlap. A gray line connects a shifted label to its node position. Zoom in with Ctrl+scroll (or pinch on mobile) to read individual labels.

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
> [![Network diagram of several hundred labeled boxes in a disc. The box for each result is colored by its type, and thin arrows run from the center outward. Predictors, linear predictor, regression model, and outcome are in the middle, with the largest labels, next to gray boxes for random variable, conditional expectation, linear combination, and probability, which are prerequisites on other sites. About half of the boxes are gray.](concept-map_files/figure-html/concept-map-ggraph-1.png)](concept-map_files/figure-html/concept-map-ggraph-1.png "Figure 1: Dependency structure of the definitions and results in the notes. An arrow points from a result to each result that uses it. Color indicates result type (see legend). Results with more descendants have larger names. They also appear closer to the center.")
>
> Figure 1: Dependency structure of the definitions and results in the notes. An arrow points from a result to each result that uses it. Color indicates result type (see legend). Results with more descendants have larger names. They also appear closer to the center.

# 2 Descendants of each result

[Table 1](#tbl-descendants) lists every result that has at least one descendant, sorted by the number of total descendants (direct or transitive). Click a name to open the result.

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
> | [Predictors (regressors, covariates, independent variables, explanatory variables, risk factors, exposure variables, input variables, exogenous variables, candidate variables, carriers, manipulated variables, features)](../chapters/Intro-to-GLMs.llms.md#def-predictors) | Definition | rme | 42 | 121 |
> | [Outcome (response variable, regressand, predicted variable, explained variable, experimental variable, output variable, dependent variable, endogenous variable, target, label)](../chapters/Intro-to-GLMs.llms.md#def-outcome) | Definition | rme | 54 | 113 |
> | [Linear predictor (linear component)](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) | Definition | rme | 47 | 110 |
> | [random variable](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable) | Definition | pds | 9 | 92 |
> | [Regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) | Definition | rme | 8 | 88 |
> | [pdf](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) | Definition | pds | 2 | 64 |
> | [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) | Definition | mds | 8 | 59 |
> | [cond expectation](https://morrison-lab.github.io/pds/expectation.html#def-cond-expectation) | Definition | pds | 4 | 54 |
> | [Predicted value](../chapters/Linear-models-overview.llms.md#def-predicted-value) | Definition | rme | 7 | 51 |
> | [expectation](https://morrison-lab.github.io/pds/expectation.html#def-expectation) | Definition | pds | 9 | 50 |
> | [indpt](https://morrison-lab.github.io/pds/independence.html#def-indpt) | Definition | pds | 14 | 50 |
> | [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) | Definition | pds | 3 | 50 |
> | [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) | Definition | pds | 3 | 49 |
> | [hazard](https://morrison-lab.github.io/pds/random-variables.html#def-hazard) | Definition | pds | 1 | 48 |
> | [Hazard function, hazard rate, hazard rate function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) | Definition | rme | 26 | 47 |
> | [linear combination](https://morrison-lab.github.io/mds/linear-algebra-vectors.html#def-linear-combination) | Definition | mds | 5 | 45 |
> | [Fitted value](../chapters/Linear-models-overview.llms.md#def-fitted-value) | Definition | rme | 18 | 45 |
> | [odds](https://morrison-lab.github.io/pds/probability-basics.html#def-odds) | Definition | pds | 1 | 43 |
> | [Odds](../chapters/binary-outcome-associations.llms.md#def-odds) | Definition | rme | 23 | 42 |
> | [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) | Definition | pds | 11 | 40 |
> | [Risk Set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) | Definition | rme | 8 | 40 |
> | [sample mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) | Definition | sds | 8 | 37 |
> | [difference in log-hazard from baseline](../chapters/proportional-hazards-models.llms.md#def-difflog-hazard-from-baseline) | Definition | rme | 1 | 35 |
> | [Cox proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) | Definition | rme | 6 | 34 |
> | [Potential outcomes (counterfactual outcomes)](../chapters/causal-inference.llms.md#def-potential-outcomes) | Definition | rme | 13 | 29 |
> | [Number at Risk](../chapters/nonparametric-survival-analysis.llms.md#def-number-at-risk) | Definition | rme | 15 | 29 |
> | [surv fn](https://morrison-lab.github.io/pds/random-variables.html#def-surv-fn) | Definition | pds | 1 | 28 |
> | [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) | Definition | rme | 19 | 28 |
> | [Survival function, survivor function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) | Definition | rme | 20 | 27 |
> | [General form of a Gaussian linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form) | Definition | rme | 15 | 27 |
> | [Risk Score (hazard multiplier, partial hazard)](../chapters/proportional-hazards-models.llms.md#def-risk-score) | Definition | rme | 9 | 26 |
> | [event rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) | Definition | pds | 2 | 25 |
> | [binary](https://morrison-lab.github.io/sds/data.html#def-binary) | Definition | sds | 1 | 23 |
> | [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) | Definition | sds | 14 | 23 |
> | [logistic regression](https://morrison-lab.github.io/sds/logistic-inference.html#def-logistic-regression) | Definition | sds | 1 | 23 |
> | [Logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) | Definition | rme | 13 | 22 |
> | [differentiable](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-differentiable) | Definition | mds | 1 | 21 |
> | [cind](https://morrison-lab.github.io/pds/independence.html#def-cind) | Definition | pds | 2 | 21 |
> | [link function](https://morrison-lab.github.io/sds/exponential-families.html#def-link-function) | Definition | sds | 1 | 21 |
> | [person years](https://morrison-lab.github.io/mds/algebra-sums.html#def-person-years) | Definition | mds | 1 | 20 |
> | [exposure](https://morrison-lab.github.io/pds/distributions.html#def-exposure) | Definition | pds | 1 | 20 |
> | [poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) | Definition | pds | 1 | 20 |
> | [Link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) | Definition | rme | 7 | 20 |
> | [ols](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) | Definition | sds | 10 | 20 |
> | [poisson regression](https://morrison-lab.github.io/sds/poisson-regression.html#def-poisson-regression) | Definition | sds | 1 | 20 |
> | [summation](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) | Definition | mds | 11 | 19 |
> | [log odds](https://morrison-lab.github.io/pds/probability-basics.html#def-log-odds) | Definition | pds | 1 | 19 |
> | [Poisson regression model](../chapters/count-regression.llms.md#def-poisson-reg) | Definition | rme | 10 | 19 |
> | [log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds) | Definition | rme | 10 | 18 |
> | [Confounder](../chapters/causal-inference.llms.md#def-confounder) | Definition | rme | 1 | 18 |
> | [Outcome distribution (random component)](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution) | Definition | rme | 2 | 18 |
> | [slr covariate vector](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) | Definition | sds | 8 | 18 |
> | [cuhaz](https://morrison-lab.github.io/pds/random-variables.html#def-cuhaz) | Definition | pds | 1 | 17 |
> | [Confounding](../chapters/causal-inference.llms.md#def-confounding-obs) | Definition | rme | 3 | 17 |
> | [Outcome event](../chapters/Intro-to-GLMs.llms.md#def-outcome-event) | Definition | rme | 1 | 17 |
> | [glm](https://morrison-lab.github.io/sds/exponential-families.html#def-glm) | Definition | sds | 1 | 17 |
> | [mle](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) | Definition | sds | 13 | 17 |
> | [covariate pattern](https://morrison-lab.github.io/sds/logistic-inference.html#def-covariate-pattern) | Definition | sds | 10 | 17 |
> | [pmf](https://morrison-lab.github.io/pds/random-variables.html#def-pmf) | Definition | pds | 1 | 16 |
> | [Risk (incidence proportion, cumulative incidence)](../chapters/binary-outcome-associations.llms.md#def-risk-epi) | Definition | rme | 8 | 16 |
> | [Risk-set score total](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-score) | Definition | rme | 8 | 16 |
> | [Random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) | Definition | rme | 8 | 16 |
> | [Generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm) | Definition | rme | 8 | 16 |
> | [cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) | Definition | rme | 10 | 16 |
> | [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) | Definition | sds | 12 | 16 |
> | [Exponential dispersion family](../chapters/canonical-links.llms.md#def-exponential-dispersion-family) | Definition | rme | 7 | 15 |
> | [Exchangeability (no unmeasured confounding, ignorability)](../chapters/causal-inference.llms.md#def-exchangeability) | Definition | rme | 8 | 15 |
> | [Observed outcome](../chapters/causal-inference.llms.md#def-observed-outcome) | Definition | rme | 1 | 15 |
> | [Consistency](../chapters/causal-inference.llms.md#def-consistency) | Definition | rme | 10 | 14 |
> | [Non-informative censoring](../chapters/intro-to-survival-analysis.llms.md#def-noninformative-censoring) | Definition | rme | 5 | 14 |
> | [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) | Definition | mds | 1 | 13 |
> | [Positivity](../chapters/causal-inference.llms.md#def-positivity) | Definition | rme | 8 | 12 |
> | [reference level](https://morrison-lab.github.io/sds/data.html#def-reference-level) | Definition | sds | 3 | 12 |
> | [covariate](https://morrison-lab.github.io/sds/model-validation.html#def-covariate) | Definition | sds | 10 | 12 |
> | [Dispersion parameter](../chapters/canonical-links.llms.md#def-dispersion-parameter) | Definition | rme | 3 | 11 |
> | [Cox PH partial likelihood](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-partial-lik) | Definition | rme | 3 | 11 |
> | [Zero-truncated Poisson distribution](../chapters/overdispersion-excess-zeros.llms.md#def-zero-truncated-poisson) | Definition | rme | 6 | 11 |
> | [binary var](https://morrison-lab.github.io/sds/data.html#def-binary-var) | Definition | sds | 2 | 11 |
> | [glm saturated model](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-saturated-model) | Definition | sds | 1 | 11 |
> | [loglik](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) | Definition | sds | 7 | 11 |
> | [ratio](https://morrison-lab.github.io/mds/algebra-sums.html#def-ratio) | Definition | mds | 3 | 10 |
> | [Saturated model (full model, maximal model)](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model) | Definition | rme | 7 | 10 |
> | [column vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) | Definition | lads | 4 | 9 |
> | [Risk-set covariate mean](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-mean) | Definition | rme | 6 | 9 |
> | [Conditional predicted risk (conditional risk)](../chapters/odds-ratio-alternatives.llms.md#def-cond-predicted-risk) | Definition | rme | 4 | 9 |
> | [Potential mean (mean potential outcome)](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean) | Definition | rme | 2 | 9 |
> | [continuous rv](https://morrison-lab.github.io/pds/random-variables.html#def-continuous-rv) | Definition | pds | 3 | 8 |
> | [Conditional odds](../chapters/binary-outcome-associations.llms.md#def-c-odds) | Definition | rme | 1 | 8 |
> | [The log partial likelihood is a sum over the event times](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-loglik) | Theorem | rme | 2 | 8 |
> | [Observation indicator, response indicator](../chapters/incomplete-data.llms.md#def-observation-indicator) | Definition | rme | 3 | 8 |
> | [Causal marginal risk (potential probability, potential marginal risk)](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-risk) | Definition | rme | 6 | 8 |
> | [Hurdle Poisson regression model](../chapters/overdispersion-excess-zeros.llms.md#def-hurdle-reg) | Definition | rme | 8 | 8 |
> | [baseline hazard (base hazard, reference hazard)](../chapters/proportional-hazards-models.llms.md#def-base-hazard) | Definition | rme | 5 | 8 |
> | [odds ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-odds-ratio) | Definition | sds | 1 | 8 |
> | [risk ratio](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-ratio) | Definition | sds | 1 | 8 |
> | [glm deviance](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-deviance) | Definition | sds | 1 | 8 |
> | [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) | Definition | sds | 7 | 8 |
> | [data set](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) | Definition | sds | 5 | 8 |
> | [rate ratio](https://morrison-lab.github.io/sds/poisson-regression.html#def-rate-ratio) | Definition | sds | 1 | 8 |
> | [outer product](https://morrison-lab.github.io/lads/linear-algebra-orthonormal-bases.html#def-outer-product) | Definition | lads | 2 | 7 |
> | [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) | Definition | mds | 4 | 7 |
> | [conditional prob](https://morrison-lab.github.io/pds/probability-basics.html#def-conditional-prob) | Definition | pds | 2 | 7 |
> | [discrete hazard](https://morrison-lab.github.io/pds/random-variables.html#def-discrete-hazard) | Definition | pds | 1 | 7 |
> | [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) | Definition | pds | 6 | 7 |
> | [deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation) | Definition | pds | 2 | 7 |
> | [Odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) | Definition | rme | 6 | 7 |
> | [Relative risk ratio (risk ratio, probability ratio)](../chapters/binary-outcome-associations.llms.md#def-RR) | Definition | rme | 7 | 7 |
> | [Estimated Risk Score](../chapters/building-cox-models.llms.md#def-estimated-risk-score) | Definition | rme | 3 | 7 |
> | [Average Treatment Effect (ATE)](../chapters/causal-inference.llms.md#def-ate) | Definition | rme | 6 | 7 |
> | [Rate ratio between covariate patterns](../chapters/count-regression.llms.md#def-rate-ratio-patterns) | Definition | rme | 5 | 7 |
> | [Imputation](../chapters/incomplete-data.llms.md#def-imputation) | Definition | rme | 3 | 7 |
> | [One-way random-effects model](../chapters/intro-multilevel-models.llms.md#def-one-way-re) | Definition | rme | 7 | 7 |
> | [Deviance and residual deviance](../chapters/linear-models-fit-and-selection.llms.md#def-deviance) | Definition | rme | 7 | 7 |
> | [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) | Definition | sds | 4 | 7 |
> | [r squared](https://morrison-lab.github.io/sds/correlation-regression.html#def-r-squared) | Definition | sds | 3 | 7 |
> | [lik](https://morrison-lab.github.io/sds/intro-MLEs.html#def-lik) | Definition | sds | 2 | 7 |
> | [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) | Definition | lads | 5 | 6 |
> | [full column rank](https://morrison-lab.github.io/mds/linear-algebra-subspaces.html#def-full-column-rank) | Definition | mds | 1 | 6 |
> | [bayes](https://morrison-lab.github.io/pds/probability-basics.html#thm-bayes) | Theorem | pds | 1 | 6 |
> | [total prob](https://morrison-lab.github.io/pds/probability-basics.html#thm-total-prob) | Theorem | pds | 1 | 6 |
> | [inverse odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds) | Definition | rme | 3 | 6 |
> | [Variance function](../chapters/canonical-links.llms.md#def-variance-function) | Definition | rme | 1 | 6 |
> | [Discrete-time hazard](../chapters/intro-to-survival-analysis.llms.md#def-discrete-haz-risk) | Definition | rme | 4 | 6 |
> | [Hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) | Definition | rme | 5 | 6 |
> | [Right Censoring](../chapters/intro-to-survival-analysis.llms.md#def-right-censor) | Definition | rme | 2 | 6 |
> | [Hazard equals density over survival](../chapters/intro-to-survival-analysis.llms.md#thm-hazard-dens-surv) | Theorem | rme | 1 | 6 |
> | [Reduced model](../chapters/linear-models-fit-and-selection.llms.md#def-reduced-model) | Definition | rme | 2 | 6 |
> | [risk difference](https://morrison-lab.github.io/sds/categorical-tests.html#def-risk-difference) | Definition | sds | 1 | 6 |
> | [slr intercept](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept) | Definition | sds | 5 | 6 |
> | [hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian) | Definition | sds | 2 | 6 |
> | [standardization](https://morrison-lab.github.io/cie/competing-events.html#def-standardization) | Definition | cie | 1 | 5 |
> | [exponential function](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) | Definition | mds | 2 | 5 |
> | [iid](https://morrison-lab.github.io/pds/independence.html#def-iid) | Definition | pds | 3 | 5 |
> | [deviation pop mean](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) | Definition | pds | 3 | 5 |
> | [Additive hazards model, Aalen’s additive model](../chapters/additive-hazards-models.llms.md#def-additive-haz) | Definition | rme | 3 | 5 |
> | [Risk difference](../chapters/binary-outcome-associations.llms.md#def-RD) | Definition | rme | 5 | 5 |
> | [One minus inverse-odds](../chapters/binary-outcome-associations.llms.md#lem-one-minus-odds-inv) | Lemma | rme | 1 | 5 |
> | [Competing Risks Data](../chapters/building-cox-models.llms.md#def-competing-risks) | Definition | rme | 1 | 5 |
> | [Schoenfeld Residual](../chapters/building-cox-models.llms.md#def-schoenfeld-residual) | Definition | rme | 3 | 5 |
> | [Derivative of log-odds with respect to coefficients](../chapters/fitting-logistic-regression-models.llms.md#lem-d_logodds-d_vb) | Lemma | rme | 3 | 5 |
> | [Risk-set covariate covariance matrix](../chapters/fitting-proportional-hazards-models.llms.md#def-ph-risk-set-cov) | Definition | rme | 2 | 5 |
> | [Multiple imputation](../chapters/incomplete-data.llms.md#def-multiple-imputation) | Definition | rme | 3 | 5 |
> | [Pearson residual](../chapters/Intro-to-GLMs.llms.md#def-pearson-residual-glm) | Definition | rme | 2 | 5 |
> | [Standardized residual, internally studentized residual](../chapters/linear-model-diagnostics.llms.md#def-stred) | Definition | rme | 5 | 5 |
> | [Full model](../chapters/linear-models-fit-and-selection.llms.md#def-full-model) | Definition | rme | 1 | 5 |
> | [Exact mean and covariance of](../chapters/linear-models-inference.llms.md#thm-ols-mean-cov) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ | Theorem | rme | 3 | 5 |
> | [Causal marginal risk under identification assumptions](../chapters/odds-ratio-alternatives.llms.md#thm-causal-marginal-risk) | Theorem | rme | 3 | 5 |
> | [Zero-inflated Poisson regression model](../chapters/overdispersion-excess-zeros.llms.md#def-zip-reg) | Definition | rme | 5 | 5 |
> | [log-hazard](../chapters/proportional-hazards-models.llms.md#def-loghaz) | Definition | rme | 3 | 5 |
> | [The population hazard is a mean over the people still at risk](../chapters/proportional-hazards-models.llms.md#thm-population-hazard) | Theorem | rme | 3 | 5 |
> | [Matched set](../chapters/study-designs.llms.md#def-matched-set) | Definition | rme | 3 | 5 |
> | [rss](https://morrison-lab.github.io/sds/correlation-regression.html#def-rss) | Definition | sds | 3 | 5 |
> | [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation) | Definition | sds | 4 | 5 |
> | [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) | Definition | lads | 2 | 4 |
> | [riemann integral](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) | Definition | mds | 1 | 4 |
> | [diagonal matrix](https://morrison-lab.github.io/mds/linear-algebra-special-matrices.html#def-diagonal-matrix) | Definition | mds | 1 | 4 |
> | [chain vec](https://morrison-lab.github.io/mds/vector-calculus.html#thm-chain-vec) | Theorem | mds | 1 | 4 |
> | [marginal](https://morrison-lab.github.io/pds/random-variables.html#def-marginal) | Definition | pds | 2 | 4 |
> | [cov](https://morrison-lab.github.io/pds/variance-covariance.html#def-cov) | Definition | pds | 2 | 4 |
> | [One plus odds in terms of non-event probability](../chapters/binary-outcome-associations.llms.md#cor-inverse-odds-nonevent) | Corollary | rme | 1 | 4 |
> | [Log-odds as a function of probability](../chapters/binary-outcome-associations.llms.md#thm-logodds-pi) | Theorem | rme | 1 | 4 |
> | [Subdistribution hazard](../chapters/building-cox-models.llms.md#def-subdist-hazard) | Definition | rme | 4 | 4 |
> | [Always-survivors](../chapters/causal-hazard-contrasts.llms.md#def-always-survivors) | Definition | rme | 3 | 4 |
> | [Classical measurement error](../chapters/causal-inference.llms.md#def-classical-error) | Definition | rme | 4 | 4 |
> | [Censored-data likelihood](../chapters/fitting-proportional-hazards-models.llms.md#lem-censored-lik) | Lemma | rme | 1 | 4 |
> | [The partial Hessian is minus the sum of the risk-set covariance matrices](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-hessian) | Theorem | rme | 4 | 4 |
> | [Spline](../chapters/generalized-additive-models.llms.md#def-spline) | Definition | rme | 3 | 4 |
> | [Complete case](../chapters/incomplete-data.llms.md#def-complete-case) | Definition | rme | 3 | 4 |
> | [Missing at random, MAR](../chapters/incomplete-data.llms.md#def-mar) | Definition | rme | 4 | 4 |
> | [transform survival to hazard](../chapters/intro-to-survival-analysis.llms.md#thm-h-logS) | Theorem | rme | 1 | 4 |
> | [Nested linear models](../chapters/linear-models-fit-and-selection.llms.md#def-nested-lm) | Definition | rme | 4 | 4 |
> | [Derivative of odds w.r.t. log-odds](../chapters/logistic-regression.llms.md#lem-deriv-invodds) | Lemma | rme | 1 | 4 |
> | [G-computation (g-formula, standardization)](../chapters/odds-ratio-alternatives.llms.md#def-g-computation) | Definition | rme | 3 | 4 |
> | [Logistic model for matched sets](../chapters/study-designs.llms.md#def-set-logistic) | Definition | rme | 2 | 4 |
> | [categorical var](https://morrison-lab.github.io/sds/data.html#def-categorical-var) | Definition | sds | 3 | 4 |
> | [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) | Definition | sds | 3 | 4 |
> | [population](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population) | Definition | sds | 2 | 4 |
> | [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) | Definition | sds | 3 | 4 |
> | [fitted model](https://morrison-lab.github.io/sds/model-validation.html#def-fitted-model) | Definition | sds | 3 | 4 |
> | [leverage](https://morrison-lab.github.io/sds/model-validation.html#def-leverage) | Definition | sds | 2 | 4 |
> | [path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-path) | Definition | cie | 3 | 3 |
> | [matrix column](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) | Definition | lads | 3 | 3 |
> | [power exponent](https://morrison-lab.github.io/mds/algebra-basics.html#def-power-exponent) | Definition | mds | 2 | 3 |
> | [follow up](https://morrison-lab.github.io/mds/algebra-sums.html#def-follow-up) | Definition | mds | 3 | 3 |
> | [exponential](https://morrison-lab.github.io/pds/random-variables.html#def-exponential) | Definition | pds | 3 | 3 |
> | [Cumulative coefficient](../chapters/additive-hazards-models.llms.md#def-cumulative-coef) | Definition | rme | 2 | 3 |
> | [expit function, logistic function, inverse-logit function](../chapters/binary-outcome-associations.llms.md#def-expit) | Definition | rme | 1 | 3 |
> | [Odds function](../chapters/binary-outcome-associations.llms.md#def-odds-fn) | Definition | rme | 3 | 3 |
> | [Cox-Snell generalized residuals](../chapters/building-cox-models.llms.md#def-CS-resid) | Definition | rme | 2 | 3 |
> | [Mean and variance in an exponential dispersion family](../chapters/canonical-links.llms.md#thm-edf-mean-variance) | Theorem | rme | 2 | 3 |
> | [Causal hazard ratio](../chapters/causal-hazard-contrasts.llms.md#def-causal-hazard-ratio) | Definition | rme | 2 | 3 |
> | [Frailty](../chapters/causal-hazard-contrasts.llms.md#def-frailty) | Definition | rme | 2 | 3 |
> | [Population least squares slope](../chapters/causal-inference.llms.md#def-population-slope) | Definition | rme | 3 | 3 |
> | [Reliability ratio](../chapters/causal-inference.llms.md#def-reliability-ratio) | Definition | rme | 3 | 3 |
> | [Unconditional exchangeability](../chapters/causal-inference.llms.md#def-unconditional-exchangeability) | Definition | rme | 3 | 3 |
> | [Per-observation log-likelihood component](../chapters/fitting-logistic-regression-models.llms.md#lem-logistic-loglik-component) | Lemma | rme | 1 | 3 |
> | [Gradient of odds w.r.t. coefficients](../chapters/fitting-logistic-regression-models.llms.md#thm-d_odds_d_beta) | Theorem | rme | 2 | 3 |
> | [Point-mass optimality of the profile baseline hazard](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-breslow-point-mass) | Lemma | rme | 1 | 3 |
> | [The partial score is a sum of observed minus expected covariates](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-partial-score) | Theorem | rme | 3 | 3 |
> | [Breusch-Godfrey regression](../chapters/independence-diagnostics.llms.md#def-breusch-godfrey-regression) | Definition | rme | 1 | 3 |
> | [Pearson chi-squared statistic](../chapters/Intro-to-GLMs.llms.md#def-pearson-chisq-glm) | Definition | rme | 1 | 3 |
> | [Survival function from the cumulative hazard](../chapters/intro-to-survival-analysis.llms.md#cor-surv-int-haz) | Corollary | rme | 2 | 3 |
> | [Hat matrix](../chapters/linear-model-diagnostics.llms.md#def-hat-matrix) | Definition | rme | 3 | 3 |
> | [Weighted hat matrix for a GLM](../chapters/multiple-logistic-regression.llms.md#def-weighted-hat-matrix-glm) | Definition | rme | 1 | 3 |
> | [Risk set with delayed entry](../chapters/nonparametric-survival-analysis.llms.md#def-delayed-entry-risk-set) | Definition | rme | 3 | 3 |
> | [Interval failure probability](../chapters/nonparametric-survival-analysis.llms.md#def-interval-fail-prob) | Definition | rme | 2 | 3 |
> | [Kaplan-Meier Product-Limit Estimator of Survival Function](../chapters/nonparametric-survival-analysis.llms.md#def-KM-estimator) | Definition | rme | 2 | 3 |
> | [Left truncation](../chapters/nonparametric-survival-analysis.llms.md#def-left-truncation) | Definition | rme | 1 | 3 |
> | [Nelson-Aalen Cumulative Hazard Estimator](../chapters/nonparametric-survival-analysis.llms.md#def-na-cuhaz-est) | Definition | rme | 3 | 3 |
> | [Marginal risk as a conditional expectation](../chapters/odds-ratio-alternatives.llms.md#thm-observed-marginal-risk) | Theorem | rme | 3 | 3 |
> | [Given one case per set, the case probabilities don’t depend on the set intercept term](../chapters/study-designs.llms.md#thm-matched-set-prob) | Theorem | rme | 2 | 3 |
> | [normal equations](https://morrison-lab.github.io/sds/correlation-regression.html#def-normal-equations) | Definition | sds | 2 | 3 |
> | [continuous var](https://morrison-lab.github.io/sds/data.html#def-continuous-var) | Definition | sds | 1 | 3 |
> | [indicator variable](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) | Definition | sds | 3 | 3 |
> | [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) | Definition | sds | 3 | 3 |
> | [canonical link](https://morrison-lab.github.io/sds/exponential-families.html#def-canonical-link) | Definition | sds | 1 | 3 |
> | [interaction](https://morrison-lab.github.io/sds/exponential-families.html#def-interaction) | Definition | sds | 1 | 3 |
> | [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) | Definition | sds | 3 | 3 |
> | [cauchy schwarz](https://morrison-lab.github.io/lads/linear-algebra-inner-products.html#thm-cauchy-schwarz) | Theorem | lads | 1 | 2 |
> | [matrix induced inner product](https://morrison-lab.github.io/lads/linear-algebra-mahalanobis.html#def-matrix-induced-inner-product) | Definition | lads | 1 | 2 |
> | [matrix row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) | Definition | lads | 2 | 2 |
> | [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrix-multiplication.html#def-diagonal-entry) | Definition | lads | 2 | 2 |
> | [square](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) | Definition | mds | 2 | 2 |
> | [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-logarithm) | Definition | mds | 2 | 2 |
> | [denominator](https://morrison-lab.github.io/mds/algebra-sums.html#def-denominator) | Definition | mds | 2 | 2 |
> | [rate](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate) | Definition | mds | 1 | 2 |
> | [partial derivative](https://morrison-lab.github.io/mds/vector-calculus.html#def-partial-derivative) | Definition | mds | 1 | 2 |
> | [binomial](https://morrison-lab.github.io/pds/distributions.html#def-binomial) | Definition | pds | 2 | 2 |
> | [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma) | Definition | pds | 2 | 2 |
> | [outcome](https://morrison-lab.github.io/pds/loss-risk.html#def-outcome) | Definition | pds | 1 | 2 |
> | [prediction](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction) | Definition | pds | 2 | 2 |
> | [bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) | Definition | pds | 2 | 2 |
> | [cond pdf](https://morrison-lab.github.io/pds/random-variables.html#def-cond-pdf) | Definition | pds | 1 | 2 |
> | [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) | Definition | pds | 2 | 2 |
> | [normal](https://morrison-lab.github.io/pds/random-variables.html#def-normal) | Definition | pds | 2 | 2 |
> | [sd](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) | Definition | pds | 2 | 2 |
> | [Cumulative Incidence Function](../chapters/building-cox-models.llms.md#def-cumulative-incidence) | Definition | rme | 2 | 2 |
> | [Martingale Residual](../chapters/building-cox-models.llms.md#def-martingale-residual) | Definition | rme | 2 | 2 |
> | [Canonical link](../chapters/canonical-links.llms.md#def-canonical-link) | Definition | rme | 1 | 2 |
> | [The causal hazard ratio is the hazard ratio at a fixed frailty](../chapters/causal-hazard-contrasts.llms.md#thm-causal-hr-frailty) | Theorem | rme | 2 | 2 |
> | [Average Treatment Effect on the Treated (ATT)](../chapters/causal-inference.llms.md#def-att) | Definition | rme | 2 | 2 |
> | [Average Treatment Effect on the Untreated (ATU)](../chapters/causal-inference.llms.md#def-atu) | Definition | rme | 2 | 2 |
> | [Propensity score](../chapters/causal-inference.llms.md#def-propensity-score) | Definition | rme | 2 | 2 |
> | [Chain rule applied to the score component](../chapters/fitting-logistic-regression-models.llms.md#lem-logistic-score-comp) | Lemma | rme | 1 | 2 |
> | [Breslow estimator of the baseline cumulative hazard](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-baseline-cuhaz-est) | Definition | rme | 2 | 2 |
> | [Profile likelihood in terms of point masses](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-breslow-profile-lik) | Lemma | rme | 2 | 2 |
> | [The full log-likelihood is a sum over the subjects](../chapters/fitting-proportional-hazards-models.llms.md#thm-ph-full-loglik) | Theorem | rme | 2 | 2 |
> | [Knot](../chapters/generalized-additive-models.llms.md#def-knot) | Definition | rme | 1 | 2 |
> | [Natural cubic spline](../chapters/generalized-additive-models.llms.md#def-natural-cubic-spline) | Definition | rme | 2 | 2 |
> | [Smoothing spline (penalized least squares)](../chapters/generalized-additive-models.llms.md#def-smoothing-spline) | Definition | rme | 1 | 2 |
> | [Reference grid](../chapters/hers-linear-models.llms.md#def-reference-grid) | Definition | rme | 1 | 2 |
> | [Pooled estimate](../chapters/incomplete-data.llms.md#def-pooled-estimate) | Definition | rme | 2 | 2 |
> | [Proxy variable](../chapters/incomplete-data.llms.md#def-proxy-variable) | Definition | rme | 1 | 2 |
> | [Breusch-Godfrey statistic](../chapters/independence-diagnostics.llms.md#def-breusch-godfrey-diagnostic) | Definition | rme | 2 | 2 |
> | [Durbin-Watson statistic](../chapters/independence-diagnostics.llms.md#def-durbin-watson-diagnostic) | Definition | rme | 2 | 2 |
> | [Crossed random effects](../chapters/intro-multilevel-models.llms.md#def-crossed-effects) | Definition | rme | 1 | 2 |
> | [Working correlation](../chapters/intro-multilevel-models.llms.md#def-working-correlation) | Definition | rme | 2 | 2 |
> | [Interaction](../chapters/Intro-to-GLMs.llms.md#def-interaction) | Definition | rme | 2 | 2 |
> | [Inverse survival function (survival quantile function)](../chapters/intro-to-survival-analysis.llms.md#def-inv-surv-fn) | Definition | rme | 1 | 2 |
> | [Conditional survival probability at an event time](../chapters/intro-to-survival-analysis.llms.md#def-kappa) | Definition | rme | 1 | 2 |
> | [The estimated hazard of an exponential distribution is events divided by follow-up time](../chapters/intro-to-survival-analysis.llms.md#thm-mle-exp) | Theorem | rme | 2 | 2 |
> | [Levene’s test](../chapters/linear-model-diagnostics.llms.md#def-levene-test) | Definition | rme | 2 | 2 |
> | [Null model](../chapters/linear-models-fit-and-selection.llms.md#def-null-model) | Definition | rme | 1 | 2 |
> | [Partial F-statistic](../chapters/linear-models-fit-and-selection.llms.md#def-partial-F-statistic) | Definition | rme | 2 | 2 |
> | [The deviance of a Gaussian linear model is its residual sum of squares in excess of the saturated model’s, divided by the variance](../chapters/linear-models-fit-and-selection.llms.md#thm-gaussian-deviance) | Theorem | rme | 2 | 2 |
> | [The prediction error has mean zero](../chapters/linear-models-inference.llms.md#thm-prediction-error-mean) | Theorem | rme | 2 | 2 |
> | [Difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds) | Definition | rme | 1 | 2 |
> | [General formula for odds ratios in logistic regression](../chapters/logistic-regression.llms.md#lem-logistic-OR) | Lemma | rme | 1 | 2 |
> | [dfbeta](../chapters/multiple-logistic-regression.llms.md#def-dfbeta) | Definition | rme | 2 | 2 |
> | [Leverage for a GLM](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm) | Definition | rme | 2 | 2 |
> | [Likelihood ratio test statistic](../chapters/multiple-logistic-regression.llms.md#def-lrt-statistic) | Definition | rme | 2 | 2 |
> | [Pearson residual](../chapters/multiple-logistic-regression.llms.md#def-pearson-residual) | Definition | rme | 1 | 2 |
> | [Response residual](../chapters/multiple-logistic-regression.llms.md#def-response-residual-logistic) | Definition | rme | 1 | 2 |
> | [Independent truncation](../chapters/nonparametric-survival-analysis.llms.md#def-independent-truncation) | Definition | rme | 2 | 2 |
> | [Collapsibility](../chapters/odds-ratio-alternatives.llms.md#def-collapsibility) | Definition | rme | 2 | 2 |
> | [Observed marginal risk](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-risk) | Definition | rme | 2 | 2 |
> | [Exposed-subgroup predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-subgroup-predictive-margin) | Definition | rme | 2 | 2 |
> | [Consistency of g-computation](../chapters/odds-ratio-alternatives.llms.md#thm-g-computation-consistency) | Theorem | rme | 2 | 2 |
> | [Negative binomial regression model](../chapters/overdispersion-excess-zeros.llms.md#def-nb-reg) | Definition | rme | 2 | 2 |
> | [Quasipoisson regression](../chapters/overdispersion-excess-zeros.llms.md#def-quasipoisson) | Definition | rme | 2 | 2 |
> | [Sandwich variance estimator, robust variance estimator](../chapters/overdispersion-excess-zeros.llms.md#def-sandwich-variance) | Definition | rme | 2 | 2 |
> | [Structural zero](../chapters/overdispersion-excess-zeros.llms.md#def-structural-zero) | Definition | rme | 2 | 2 |
> | [Acceleration factor](../chapters/parametric-survival-models.llms.md#def-acceleration-factor) | Definition | rme | 1 | 2 |
> | [baseline cumulative hazard (base cumulative hazard, reference cumulative hazard)](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) | Definition | rme | 2 | 2 |
> | [Baseline survival function](../chapters/proportional-hazards-models.llms.md#def-baseline-surv) | Definition | rme | 1 | 2 |
> | [Spatial autocorrelation, spatial dependence](../chapters/spatial-statistics.llms.md#def-spatial-autocorrelation) | Definition | rme | 1 | 2 |
> | [Spatial weight](../chapters/spatial-statistics.llms.md#def-spatial-weights) | Definition | rme | 2 | 2 |
> | [Conditional likelihood for matched sets](../chapters/study-designs.llms.md#def-matched-conditional-lik) | Definition | rme | 2 | 2 |
> | [glm null deviance](https://morrison-lab.github.io/sds/exponential-families.html#def-glm-null-deviance) | Definition | sds | 1 | 2 |
> | [interaction term](https://morrison-lab.github.io/sds/exponential-families.html#def-interaction-term) | Definition | sds | 1 | 2 |
> | [oinf](https://morrison-lab.github.io/sds/intro-MLEs.html#def-oinf) | Definition | sds | 2 | 2 |
> | [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) | Definition | sds | 1 | 2 |
> | [noise](https://morrison-lab.github.io/sds/model-validation.html#def-noise) | Definition | sds | 1 | 2 |
> | [tuning parameter](https://morrison-lab.github.io/sds/model-validation.html#def-tuning-parameter) | Definition | sds | 1 | 2 |
> | [blocked path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-blocked-path) | Definition | cie | 1 | 1 |
> | [causal path](https://morrison-lab.github.io/cie/causal-diagrams.html#def-causal-path) | Definition | cie | 1 | 1 |
> | [dag](https://morrison-lab.github.io/cie/causal-diagrams.html#def-dag) | Definition | cie | 1 | 1 |
> | [backdoor path](https://morrison-lab.github.io/cie/confounding.html#def-backdoor-path) | Definition | cie | 1 | 1 |
> | [determinant](https://morrison-lab.github.io/lads/linear-algebra-determinants.html#def-determinant) | Definition | lads | 1 | 1 |
> | [matrix inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) | Definition | lads | 1 | 1 |
> | [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank) | Definition | lads | 1 | 1 |
> | [orthogonal vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-orthogonal-vectors) | Definition | lads | 1 | 1 |
> | [reciprocal](https://morrison-lab.github.io/mds/algebra-basics.html#def-reciprocal) | Definition | mds | 1 | 1 |
> | [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) | Definition | mds | 1 | 1 |
> | [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-concave) | Definition | mds | 1 | 1 |
> | [slope](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-slope) | Definition | mds | 1 | 1 |
> | [numerator](https://morrison-lab.github.io/mds/algebra-sums.html#def-numerator) | Definition | mds | 1 | 1 |
> | [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) | Definition | mds | 1 | 1 |
> | [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) | Definition | mds | 1 | 1 |
> | [smooth function](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-smooth-function) | Definition | mds | 1 | 1 |
> | [identity matrix](https://morrison-lab.github.io/mds/linear-algebra-matrices.html#def-identity-matrix) | Definition | mds | 1 | 1 |
> | [deriv lincom](https://morrison-lab.github.io/mds/vector-calculus.html#thm-deriv-lincom) | Theorem | mds | 1 | 1 |
> | [gamma variance](https://morrison-lab.github.io/pds/distributions.html#cor-gamma-variance) | Corollary | pds | 1 | 1 |
> | [prediction error](https://morrison-lab.github.io/pds/loss-risk.html#def-prediction-error) | Definition | pds | 1 | 1 |
> | [prob subset](https://morrison-lab.github.io/pds/probability-basics.html#thm-prob-subset) | Theorem | pds | 1 | 1 |
> | [quantile function](https://morrison-lab.github.io/pds/random-variables.html#def-quantile-function) | Definition | pds | 1 | 1 |
> | [realization](https://morrison-lab.github.io/pds/random-variables.html#def-realization) | Definition | pds | 1 | 1 |
> | [cond variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cond-variance) | Definition | pds | 1 | 1 |
> | [cov vec x](https://morrison-lab.github.io/pds/variance-covariance.html#def-cov-vec-x) | Definition | pds | 1 | 1 |
> | [homosked](https://morrison-lab.github.io/pds/variance-covariance.html#def-homosked) | Definition | pds | 1 | 1 |
> | [precision](https://morrison-lab.github.io/pds/variance-covariance.html#def-precision) | Definition | pds | 1 | 1 |
> | [Aalen estimator](../chapters/additive-hazards-models.llms.md#def-aalen-est) | Definition | rme | 1 | 1 |
> | [LASSO estimate](../chapters/automated-predictor-selection.llms.md#def-lasso) | Definition | rme | 1 | 1 |
> | [Prediction sum of squares (predicted residual sum of squares, PRESS)](../chapters/automated-predictor-selection.llms.md#def-press) | Definition | rme | 1 | 1 |
> | [Probability as a function of odds](../chapters/binary-outcome-associations.llms.md#thm-odds-to-prob) | Theorem | rme | 1 | 1 |
> | [Cause-Specific Hazard Function](../chapters/building-cox-models.llms.md#def-cause-specific-hazard) | Definition | rme | 1 | 1 |
> | [Fine-Gray model, proportional subdistribution hazards model](../chapters/building-cox-models.llms.md#def-fine-gray) | Definition | rme | 1 | 1 |
> | [Covariate-by-time interaction in a Cox model](../chapters/building-cox-models.llms.md#def-ph-time-interaction) | Definition | rme | 1 | 1 |
> | [Scaled Schoenfeld residual](../chapters/building-cox-models.llms.md#def-scaled-schoenfeld) | Definition | rme | 1 | 1 |
> | [Score residual](../chapters/building-cox-models.llms.md#def-score-residual) | Definition | rme | 1 | 1 |
> | [Minus the log of a uniform random variable has an exponential distribution with rate 1](../chapters/building-cox-models.llms.md#lem-nlog-uniform) | Lemma | rme | 1 | 1 |
> | [The survival function at the event time has a uniform distribution](../chapters/building-cox-models.llms.md#lem-surv-uniform) | Lemma | rme | 1 | 1 |
> | [The subdistribution hazard determines the cumulative incidence](../chapters/building-cox-models.llms.md#thm-subdist-cif) | Theorem | rme | 1 | 1 |
> | [Score function of a GLM with a canonical link](../chapters/canonical-links.llms.md#thm-canonical-score) | Theorem | rme | 1 | 1 |
> | [Under additive hazards, a randomized trial’s groups stay balanced among the people still at risk](../chapters/causal-hazard-contrasts.llms.md#thm-additive-balance) | Theorem | rme | 1 | 1 |
> | [Balancing score](../chapters/causal-inference.llms.md#def-balancing-score) | Definition | rme | 1 | 1 |
> | [Collider](../chapters/causal-inference.llms.md#def-collider) | Definition | rme | 1 | 1 |
> | [Inverse probability weighting (IPW)](../chapters/causal-inference.llms.md#def-ipw) | Definition | rme | 1 | 1 |
> | [Given their sum, one of two Poisson counts is binomial](../chapters/count-regression.llms.md#thm-pois-conditional-binomial) | Theorem | rme | 1 | 1 |
> | [Poisson regression estimates for two groups](../chapters/count-regression.llms.md#thm-pois-two-group-mle) | Theorem | rme | 1 | 1 |
> | [Score function decomposes over observations](../chapters/fitting-logistic-regression-models.llms.md#lem-score-logistic) | Lemma | rme | 1 | 1 |
> | [The logistic log-likelihood is concave](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-loglik-concave) | Theorem | rme | 1 | 1 |
> | [Score component for one observation](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-comp) | Theorem | rme | 1 | 1 |
> | [Variance of the estimated difference in log-odds](../chapters/fitting-logistic-regression-models.llms.md#thm-var-diff-logodds) | Theorem | rme | 1 | 1 |
> | [Variance of the estimated log-odds](../chapters/fitting-logistic-regression-models.llms.md#thm-var-logodds) | Theorem | rme | 1 | 1 |
> | [Breslow’s partial likelihood for tied failures](../chapters/fitting-proportional-hazards-models.llms.md#def-breslow-ties) | Definition | rme | 1 | 1 |
> | [First-order interval failure probability](../chapters/fitting-proportional-hazards-models.llms.md#def-first-order-interval-fail-prob) | Definition | rme | 1 | 1 |
> | [Per-interval likelihood factor](../chapters/fitting-proportional-hazards-models.llms.md#def-interval-lik-factor) | Definition | rme | 1 | 1 |
> | [Profile maximum likelihood estimate of each point mass](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-breslow-mle) | Lemma | rme | 1 | 1 |
> | [The which-subject-fails factor](../chapters/fitting-proportional-hazards-models.llms.md#lem-ph-which-subject) | Lemma | rme | 1 | 1 |
> | [Basis expansion](../chapters/generalized-additive-models.llms.md#def-basis-expansion) | Definition | rme | 1 | 1 |
> | [Cutpoint](../chapters/generalized-additive-models.llms.md#def-cutpoint) | Definition | rme | 1 | 1 |
> | [Local regression at](../chapters/generalized-additive-models.llms.md#def-local-regression) $x_0$ | Definition | rme | 1 | 1 |
> | [Piecewise polynomial](../chapters/generalized-additive-models.llms.md#def-piecewise-polynomial) | Definition | rme | 1 | 1 |
> | [Smoothing spline with an infinite penalty is the least-squares line](../chapters/generalized-additive-models.llms.md#thm-smoothing-spline-large-penalty) | Theorem | rme | 1 | 1 |
> | [Estimated marginal mean, least-squares mean](../chapters/hers-linear-models.llms.md#def-emmean) | Definition | rme | 1 | 1 |
> | [Between-imputation variance](../chapters/incomplete-data.llms.md#def-between-variance) | Definition | rme | 1 | 1 |
> | [Missingness graph, m-graph](../chapters/incomplete-data.llms.md#def-m-graph) | Definition | rme | 1 | 1 |
> | [Within-imputation variance](../chapters/incomplete-data.llms.md#def-within-variance) | Definition | rme | 1 | 1 |
> | [Complete cases have the right conditional distribution when completeness doesn’t depend on the outcome](../chapters/incomplete-data.llms.md#thm-cc-conditional) | Theorem | rme | 1 | 1 |
> | [Autoregressive errors](../chapters/independence-diagnostics.llms.md#def-autoregressive-errors) | Definition | rme | 1 | 1 |
> | [Lag-1 residual autocorrelation](../chapters/independence-diagnostics.llms.md#def-resid-autocorrelation) | Definition | rme | 1 | 1 |
> | [Two-way crossed random-effects model](../chapters/intro-multilevel-models.llms.md#def-crossed-re) | Definition | rme | 1 | 1 |
> | [Fixed effect](../chapters/intro-multilevel-models.llms.md#def-fixed-effect) | Definition | rme | 1 | 1 |
> | [Marginal model, population-averaged model](../chapters/intro-multilevel-models.llms.md#def-marginal-model) | Definition | rme | 1 | 1 |
> | [Two-level nested random-effects model](../chapters/intro-multilevel-models.llms.md#def-nested-re) | Definition | rme | 1 | 1 |
> | [Interaction term](../chapters/Intro-to-GLMs.llms.md#def-interaction-term) | Definition | rme | 1 | 1 |
> | [Discrete-time risk](../chapters/intro-to-survival-analysis.llms.md#def-discrete-risk) | Definition | rme | 1 | 1 |
> | [Incidence rate](../chapters/intro-to-survival-analysis.llms.md#def-incidence-rate) | Definition | rme | 1 | 1 |
> | [Median survival time](../chapters/intro-to-survival-analysis.llms.md#def-median-survival) | Definition | rme | 1 | 1 |
> | [Mean as the integral of the survival function](../chapters/intro-to-survival-analysis.llms.md#thm-surv-and-mean) | Theorem | rme | 1 | 1 |
> | [Auxiliary regression](../chapters/linear-model-diagnostics.llms.md#def-auxiliary-regression) | Definition | rme | 1 | 1 |
> | [Cook’s distance](../chapters/linear-model-diagnostics.llms.md#def-cooks-distance) | Definition | rme | 1 | 1 |
> | [Deviation of an observation from its subpopulation mean](../chapters/linear-model-diagnostics.llms.md#def-deviation-subpop-mean) | Definition | rme | 1 | 1 |
> | [Residuals are orthogonal to the covariates](../chapters/linear-model-diagnostics.llms.md#thm-ols-resid-orthogonal) | Theorem | rme | 1 | 1 |
> | [Null deviance](../chapters/linear-models-fit-and-selection.llms.md#def-null-deviance) | Definition | rme | 1 | 1 |
> | [Rotating independent Gaussian errors gives independent standard Gaussian variables](../chapters/linear-models-fit-and-selection.llms.md#lem-rotated-errors) | Lemma | rme | 1 | 1 |
> | [Setting one coefficient to a chosen value raises the residual sum of squares](../chapters/linear-models-fit-and-selection.llms.md#lem-rss-one-coef) | Lemma | rme | 1 | 1 |
> | [If the reduced model holds, each model’s residual sum of squares is a sum of squared rotated errors](../chapters/linear-models-fit-and-selection.llms.md#lem-rss-rotated) | Lemma | rme | 1 | 1 |
> | [Centered term](../chapters/linear-models-inference.llms.md#def-centered-term) | Definition | rme | 1 | 1 |
> | [Confidence interval for a predicted mean](../chapters/linear-models-inference.llms.md#thm-ci-mean) | Theorem | rme | 1 | 1 |
> | [In simple linear regression, the variance of the estimated mean grows with the squared distance from the average covariate value](../chapters/linear-models-inference.llms.md#thm-var-fitted-slr) | Theorem | rme | 1 | 1 |
> | [General procedure for interpreting a regression coefficient](../chapters/Linear-models-overview.llms.md#def-coef-interp-procedure) | Definition | rme | 1 | 1 |
> | [Shorthand general formula for odds ratios in logistic regression](../chapters/logistic-regression.llms.md#cor-logistic-OR) | Corollary | rme | 1 | 1 |
> | [Difference in covariate patterns](../chapters/logistic-regression.llms.md#def-diff-covs) | Definition | rme | 1 | 1 |
> | [Difference in log-odds](../chapters/logistic-regression.llms.md#lem-diff-logodds) | Lemma | rme | 1 | 1 |
> | [Likelihood of independent binary outcomes](../chapters/logistic-regression.llms.md#thm-bernoulli-lik-general) | Theorem | rme | 1 | 1 |
> | [Derivative of probability w.r.t. log-odds](../chapters/logistic-regression.llms.md#thm-d_prob-d_logodds) | Theorem | rme | 1 | 1 |
> | [Odds ratio from difference in covariate patterns](../chapters/logistic-regression.llms.md#thm-logistic-OR) | Theorem | rme | 1 | 1 |
> | [Binned residual](../chapters/multiple-logistic-regression.llms.md#def-binned-residual) | Definition | rme | 1 | 1 |
> | [Hosmer-Lemeshow statistic](../chapters/multiple-logistic-regression.llms.md#def-hosmer-lemeshow-stat) | Definition | rme | 1 | 1 |
> | [Standardized Pearson residual](../chapters/multiple-logistic-regression.llms.md#def-standardized-pearson-residual) | Definition | rme | 1 | 1 |
> | [With independent truncation, the people under observation have the population’s chance of an event](../chapters/nonparametric-survival-analysis.llms.md#thm-delayed-entry-hazard) | Theorem | rme | 1 | 1 |
> | [Greenwood’s estimator for variance of Kaplan-Meier survival estimator](../chapters/nonparametric-survival-analysis.llms.md#thm-greenwood) | Theorem | rme | 1 | 1 |
> | [Log-rank statistic, two groups](../chapters/nonparametric-survival-analysis.llms.md#thm-logrank-two-group) | Theorem | rme | 1 | 1 |
> | [Additive risk model](../chapters/odds-ratio-alternatives.llms.md#def-additive-risk-model) | Definition | rme | 1 | 1 |
> | [Full-sample predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-full-sample-predictive-margin) | Definition | rme | 1 | 1 |
> | [Log-binomial model](../chapters/odds-ratio-alternatives.llms.md#def-log-binomial-model) | Definition | rme | 1 | 1 |
> | [Marginal mean under an identity link when the covariates are associated](../chapters/odds-ratio-alternatives.llms.md#thm-marginal-mean-nonindep) | Theorem | rme | 1 | 1 |
> | [Marginal mean under an identity link with an interaction](../chapters/odds-ratio-alternatives.llms.md#thm-marginal-mean-nonindep-interaction) | Theorem | rme | 1 | 1 |
> | [The variance of a hurdle Poisson model depends on its mean and its untruncated Poisson mean](../chapters/overdispersion-excess-zeros.llms.md#thm-hurdle-variance) | Theorem | rme | 1 | 1 |
> | [At one covariate pattern, a zero-inflated Poisson model is a hurdle Poisson model with extra zeros](../chapters/overdispersion-excess-zeros.llms.md#thm-zip-as-hurdle) | Theorem | rme | 1 | 1 |
> | [Accelerated failure time model](../chapters/parametric-survival-models.llms.md#def-aft) | Definition | rme | 1 | 1 |
> | [Gamma regression model](../chapters/parametric-survival-models.llms.md#def-gamma-regression) | Definition | rme | 1 | 1 |
> | [Changing the unit of time multiplies the hazard by the size of the new unit](../chapters/parametric-survival-models.llms.md#thm-time-unit-hazard) | Theorem | rme | 1 | 1 |
> | [A Weibull proportional hazards model is an AFT model](../chapters/parametric-survival-models.llms.md#thm-weibull-ph-aft) | Theorem | rme | 1 | 1 |
> | [Instrumental variable](../chapters/predictor-selection.llms.md#def-instrumental-variable) | Definition | rme | 1 | 1 |
> | [Variance inflation factor, VIF](../chapters/predictor-selection.llms.md#def-vif) | Definition | rme | 1 | 1 |
> | [baseline log-hazard](../chapters/proportional-hazards-models.llms.md#def-base-loghaz) | Definition | rme | 1 | 1 |
> | [conditional hazard](../chapters/proportional-hazards-models.llms.md#def-cond-hazard) | Definition | rme | 1 | 1 |
> | [difference in log-hazards](../chapters/proportional-hazards-models.llms.md#def-diffloghaz) | Definition | rme | 1 | 1 |
> | [Restricted mean survival time](../chapters/proportional-hazards-models.llms.md#def-rmst) | Definition | rme | 1 | 1 |
> | [Proportional-hazards decomposition of the hazard](../chapters/proportional-hazards-models.llms.md#thm-ph-haz-decomp) | Theorem | rme | 1 | 1 |
> | [Survival functions are exponential multiples of](../chapters/proportional-hazards-models.llms.md#thm-ph-surv) $\mathbb{S}_0(t)$ | Theorem | rme | 1 | 1 |
> | [Exponential correlation function](../chapters/spatial-statistics.llms.md#def-exponential-correlation) | Definition | rme | 1 | 1 |
> | [Moran’s I](../chapters/spatial-statistics.llms.md#def-morans-i) | Definition | rme | 1 | 1 |
> | [Conditional logistic regression](../chapters/study-designs.llms.md#def-conditional-logistic) | Definition | rme | 1 | 1 |
> | [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) | Definition | sds | 1 | 1 |
> | [slr slope](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-slope) | Definition | sds | 1 | 1 |
> | [count](https://morrison-lab.github.io/sds/data.html#def-count) | Definition | sds | 1 | 1 |
> | [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) | Definition | sds | 1 | 1 |
> | [natural parameter](https://morrison-lab.github.io/sds/exponential-families.html#def-natural-parameter) | Definition | sds | 1 | 1 |
> | [chi square dist](https://morrison-lab.github.io/sds/inference.html#def-chi-square-dist) | Definition | sds | 1 | 1 |
> | [f dist](https://morrison-lab.github.io/sds/inference.html#def-f-dist) | Definition | sds | 1 | 1 |
> | [p value](https://morrison-lab.github.io/sds/inference.html#def-p-value) | Definition | sds | 1 | 1 |
> | [t dist](https://morrison-lab.github.io/sds/inference.html#def-t-dist) | Definition | sds | 1 | 1 |
> | [wilks](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks) | Theorem | sds | 1 | 1 |
> | [coef t test](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-coef-t-test) | Definition | sds | 1 | 1 |
> | [estimated standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-estimated-standard-error) | Definition | sds | 1 | 1 |
> | [replicates](https://morrison-lab.github.io/sds/logistic-inference.html#def-replicates) | Definition | sds | 1 | 1 |
> | [epe](https://morrison-lab.github.io/sds/model-validation.html#def-epe) | Definition | sds | 1 | 1 |
> | [mean function](https://morrison-lab.github.io/sds/model-validation.html#def-mean-function) | Definition | sds | 1 | 1 |
> | [outcome vector](https://morrison-lab.github.io/sds/model-validation.html#def-outcome-vector) | Definition | sds | 1 | 1 |
> | [empirical cdf](https://morrison-lab.github.io/sds/nonparametric-models.html#def-empirical-cdf) | Definition | sds | 1 | 1 |
> | [exchangeable](https://morrison-lab.github.io/sds/permutation-tests.html#def-exchangeable) | Definition | sds | 1 | 1 |
>
> Table 1: All results with at least one descendant, sorted by number of total descendants (most-foundational first).

Back to top
