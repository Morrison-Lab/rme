# Spatial Statistics

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

When nearby observations are alike

Published

Last modified: 2026-12-25: 6:14:38 (UTC)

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

Much epidemiologic [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) comes with locations: a patient’s county, a sampled well, a clinic with a reported case. Nearby places often have similar [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), because they share soil, weather, laws, and neighbors. Methods for [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) can then make [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) too small [\[1, Sec. 7.4\]](#ref-rms2e), as [Theorem 2](#thm-correlated-mean) shows for the mean.

The main sources are Wood [\[2\]](#ref-wood2017generalized) and Rothman et al. [\[3, Ch. 30\]](#ref-me4).

> **NOTE:**
>
> From the [Multilevel Models](../chapters/intro-multilevel-models.llms.md) chapter:
>
> - the [radon data](../chapters/intro-multilevel-models.llms.md#exm-radon-data)
>
> From [Probability for Data Science](https://morrison-lab.github.io/pds/):
>
> - [covariance](https://morrison-lab.github.io/pds/variance-covariance.html#def-cov) and [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation)

Show R code

``` downlit
load(here::here("inst/extdata/radon.rda"))
minnesota <- readRDS(here::here("inst/extdata/minnesota_counties.rds"))

# each house compared with the average of all houses measured on its floor
floor_fit <- lm(log_radon ~ floor, data = radon)

county_mean <- function(x, county) {
  as.vector(tapply(x, county, mean))
}
# one row per county, with the center of the county in kilometers
# from 46 degrees north, 94.5 degrees west
counties <- data.frame(
  county = levels(radon$county),
  houses = as.vector(table(radon$county)),
  log_radon = county_mean(resid(floor_fit), radon$county),
  log_uranium = county_mean(radon$log_uranium, radon$county)
)
center_row <- match(counties$county, minnesota$centers$county)
counties$east <- minnesota$centers$east[center_row]
counties$north <- minnesota$centers$north[center_row]

# 1 for two counties that share a border, 0 otherwise
# (Hennepin and Sherburne only meet at a point, so they get 0)
neighbors <- minnesota$neighbors[counties$county, counties$county]

# a map of one value per county, grey where there is no value;
# every map has the same color scale, so that colors can be compared
plot_counties <- function(values, legend) {
  outlines <- minnesota$outlines
  outlines$value <- values[match(outlines$county, counties$county)]
  ggplot2::ggplot(outlines) +
    ggplot2::aes(
      x = east, # nolint: object_usage_linter.
      y = north, # nolint: object_usage_linter.
      group = county, # nolint: object_usage_linter.
      fill = value # nolint: object_usage_linter.
    ) +
    ggplot2::geom_polygon(colour = "white", linewidth = 0.2) +
    ggplot2::scale_fill_gradient2(
      low = "#1F82C0", mid = "grey95", high = "#D55E00",
      na.value = "grey60", name = legend, limits = c(-1, 1.6)
    ) +
    ggplot2::coord_equal() +
    ggplot2::labs(x = "Kilometers east", y = "Kilometers north") +
    ggplot2::theme_bw()
}
```

# 1 Patterns on a map

> **NOTE:**
>
> **Example 1 (Radon in the counties of Minnesota)** The [radon data](../chapters/intro-multilevel-models.llms.md#exm-radon-data) hold 919 houses in 85 counties. Basement readings run higher than first-floor readings, so we compare each house with all houses measured on the same floor. A county’s relative radon is the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of radon in its houses, minus the overall mean for the same floors.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_counties(counties$log_radon, "Relative\nlog radon")
> > ```
> >
> > [![Map of Minnesota with one color per county. Most counties in the south and west are orange, for more radon than average. Most counties in the northeast are blue, for less radon than average. Two counties are grey, for no measurements.](spatial-statistics_files/figure-html/radon-map-1.png)](spatial-statistics_files/figure-html/radon-map-1.png "Figure 1: Radon in each Minnesota county, relative to all houses measured on the same floors, in natural log units. The two gray counties have no measurements. Each axis is 0 near the middle of the state. The county outlines come from the maps R package [@becker2026maps].")
> >
> > Figure 1: Radon in each Minnesota county, relative to all houses measured on the same floors, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units. The two gray counties have no measurements. Each axis is 0 near the middle of the state. The county outlines come from the `maps` R package [\[4\]](#ref-becker2026maps).
>
> In [Figure 1](#fig-radon-map), neighboring counties tend to have similar colors. The pattern is clearest in the northeast, where every county has low radon.

> **NOTE:**
>
> **Definition 1 (Spatial autocorrelation, spatial dependence)**  
>
> A variable has **spatial autocorrelation**, also called **spatial dependence**, if its values at nearby places tend to be more alike, or less alike, than [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) values would be [\[3, Ch. 30\]](#ref-me4), [\[5\]](#ref-wikipedia_spatial_analysis).

> **NOTE:**
>
> **Example 2 (Each county and its neighbors)**  
>
> Show R code
>
> ``` downlit
> counties$neighbor_radon <- as.vector(
>   neighbors %*% counties$log_radon / rowSums(neighbors)
> )
> high_radon <- counties$log_radon > 0
> high_neighbors <- counties$neighbor_radon > 0
> ```
>
> [Figure 2](#fig-neighbor-means) compares each county with the mean of its neighbors. The mean of the neighbors is positive for 43 of the 50 counties with positive relative radon, and for only 17 of the 35 other counties. This contrast suggests that radon has positive [spatial autocorrelation](#def-spatial-autocorrelation) in Minnesota.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(counties) +
> >   ggplot2::aes(x = log_radon, y = neighbor_radon) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_vline(xintercept = 0, colour = "grey60") +
> >   ggplot2::geom_point(alpha = 0.6) +
> >   ggplot2::geom_smooth(
> >     method = "lm", formula = y ~ x, se = FALSE, colour = "#1F82C0"
> >   ) +
> >   ggplot2::labs(
> >     x = "Relative log radon, county",
> >     y = "Relative log radon,\nmean of its neighbors"
> >   ) +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Scatterplot with one point per county. The horizontal axis is the county's relative log radon, and the vertical axis is the mean of its neighbors. The points are widely scattered around a line that rises from left to right.](spatial-statistics_files/figure-html/neighbor-means-plot-1.png)](spatial-statistics_files/figure-html/neighbor-means-plot-1.png "Figure 2: Relative radon in each Minnesota county and the mean for the counties on its borders, in natural log units, with a least-squares line.")
> >
> > Figure 2: Relative radon in each Minnesota county and the mean for the counties on its borders, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units, with a [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line.

# 2 Measuring spatial autocorrelation

A single number for the pattern on a map lets us ask whether the pattern could be due to chance. First we need a rule for which places are near each other.

## 2.1 Neighbors and Moran’s I

> **NOTE:**
>
> **Definition 2 (Spatial weight)**  
>
> The **spatial weight** $w_{ij}$ says how strongly place $i$ is connected to place $j$ [\[6\]](#ref-wikipedia_spatial_weight_matrix). A place isn’t its own neighbor, so $w_{ii} = 0$. One common choice is the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of a shared border:
>
> $$w_{ij} \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(i \text{ and } j \text{ share a border}\right)\mathclose{}}
> \tag{1}$$

> **NOTE:**
>
> **Example 3 (Four districts in a row)**  
>
> Districts A, B, C, and D lie along a road, and each one borders the next. Their [spatial weights](#def-spatial-weights) are:
>
> Show R code
>
> ``` downlit
> districts <- c("A", "B", "C", "D")
> district_weights <- 1 * (abs(outer(1:4, 1:4, "-")) == 1)
> dimnames(district_weights) <- list(districts, districts)
> district_weights
> #>   A B C D
> #> A 0 1 0 0
> #> B 1 0 1 0
> #> C 0 1 0 1
> #> D 0 0 1 0
> ```
>
> Their [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) is 6, because each of the 3 borders gives a 1 in each direction.

> **NOTE:**
>
> **Definition 3 (Moran’s I)**  
>
> **Moran’s I** describes the [spatial autocorrelation](#def-spatial-autocorrelation) of a set of values [\[7\]](#ref-wikipedia_morans_i), [\[8\]](#ref-moran1950notes). For values $y_1, \ldots, y_n$, not all equal, with [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${\bar{y}}$ and [spatial weights](#def-spatial-weights) $w_{ij}$ with a positive [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation),
>
> $$I \stackrel{\text{def}}{=}
> \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}}
> \cdot
> \frac{\sum_{i=1}^n\sum_{j=1}^nw_{ij} {\mathopen{}\left(y_i - {\bar{y}}\right)\mathclose{}} {\mathopen{}\left(y_j - {\bar{y}}\right)\mathclose{}}}{\sum_{i=1}^n{\mathopen{}\left(y_i - {\bar{y}}\right)\mathclose{}}^{2}}
> \tag{2}$$

> **NOTE:**
>
> **Example 4 (Two arrangements of the same four values)**  
>
> Show R code
>
> ``` downlit
> morans_i <- function(y, w) {
>   d <- y - mean(y)
>   length(y) / sum(w) * sum(w * outer(d, d)) / sum(d^2)
> }
> sorted <- c(8, 6, 4, 2)
> alternating <- c(8, 2, 6, 4)
> c(
>   sorted = morans_i(sorted, district_weights),
>   alternating = morans_i(alternating, district_weights)
> )
> #>      sorted alternating 
> #>    0.333333   -0.866667
> ```
>
> [Figure 3](#fig-morans-i) shows two ways to give the values 2, 4, 6, and 8 to the districts of [Example 3](#exm-spatial-weights). When the values are sorted, bordering districts are alike, and [Moran’s I](#def-morans-i) is positive. When high and low values alternate, bordering districts are unlike each other, and Moran’s I is negative.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > arrangements <- data.frame(
> >   district = rep(districts, times = 2),
> >   value = c(sorted, alternating),
> >   arrangement = rep(
> >     c(
> >       sprintf("Sorted: I = %.2f", morans_i(sorted, district_weights)),
> >       sprintf(
> >         "Alternating: I = %.2f",
> >         morans_i(alternating, district_weights)
> >       )
> >     ),
> >     each = 4
> >   )
> > )
> > arrangements$arrangement <- factor(
> >   arrangements$arrangement,
> >   levels = unique(arrangements$arrangement)
> > )
> > ggplot2::ggplot(arrangements) +
> >   ggplot2::aes(x = district, y = 1, fill = value) +
> >   ggplot2::geom_tile(colour = "white", show.legend = FALSE) +
> >   ggplot2::geom_text(ggplot2::aes(label = value)) +
> >   ggplot2::scale_fill_gradient(low = "grey95", high = "#D55E00") +
> >   ggplot2::facet_wrap(ggplot2::vars(arrangement), ncol = 1) +
> >   ggplot2::labs(x = "District", y = NULL) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(
> >     axis.text.y = ggplot2::element_blank(),
> >     axis.ticks.y = ggplot2::element_blank(),
> >     panel.grid = ggplot2::element_blank()
> >   )
> > ```
> >
> > [![Two rows of four squares, for districts A to D. In the first row, the squares hold 8, 6, 4 and 2 and the color fades from left to right. In the second row, the squares hold 8, 2, 6 and 4 and dark and light squares alternate.](spatial-statistics_files/figure-html/morans-i-plot-1.png)](spatial-statistics_files/figure-html/morans-i-plot-1.png "Figure 3: Two arrangements of the values 2, 4, 6, and 8 in the four districts, with Moran’s I for each arrangement.")
> >
> > Figure 3: Two arrangements of the values 2, 4, 6, and 8 in the four districts, with [Moran’s I](#def-morans-i) for each arrangement.

## 2.2 Moran’s I without a pattern

To judge [Moran’s I](#def-morans-i) for a map, we need its usual values for maps without a pattern.

> **NOTE:**
>
> **Exercise 1 (Two places after a shuffle)** Three places have the values 1, 2, and 3, with [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) 2. We shuffle the three values over the three places, with all 6 orders equally likely.
>
> What is the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the first place’s value minus 2, times the second place’s value minus 2?

> **NOTE:**
>
> *Solution 1* (Two places after a shuffle). The values minus their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) are $-1$, $0$, and $1$. In four orders, one of the first two places gets a $0$, so the product is $0$. In the other two orders, the product is $-1$. The [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the product is
>
> $$\begin{aligned}
> \frac{4 \cdot 0 + 2 \cdot (-1)}{6}
> &= \frac{-2}{6}
> \\ &\quad \text{(multiply and add)}
> \\ &= -\frac{1}{3}
> \\ &\quad \text{(cancel the 2)}
> \end{aligned}
> \tag{3}$$
>
> The answer is negative. If one place gets a high value, the values left for the others are smaller on average.

> **NOTE:**
>
> **Theorem 1 (Moran’s I is negative on average when the values are shuffled)** Take at least two values, not all equal, one for each of $n$ places. Shuffle the values over the places, with every order equally likely. Let $I$ be [Moran’s I](#def-morans-i) of the shuffled values, for [spatial weights](#def-spatial-weights) $w_{ij}$ with a positive [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation). The [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $I$ is negative, and depends only on the number of places:
>
> $${\mathbb{E}\mathopen{}\left[I\right]\mathclose{}} = -\frac{1}{n- 1}
> \tag{4}$$
>
> With many places, the expected value is close to 0.

> **NOTE:**
>
> *Proof*. Let $\mathbb{d}_i \stackrel{\text{def}}{=}{\mathopen{}\left(y_i - {\bar{y}}\right)\mathclose{}}$ be the value for place $i$ before the shuffle, minus the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean). Let $\Delta_i$ be the same quantity after the shuffle. Shuffling changes neither the mean nor the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of [squares](https://morrison-lab.github.io/mds/algebra-basics.html#def-square) $\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}$.
>
> For two different places $i \ne j$, $(\Delta_i, \Delta_j)$ is equally likely to be each of the $n(n-1)$ [pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) $(\mathbb{d}_k, \mathbb{d}_l)$ with $k \ne l$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\Delta_i \Delta_j\right]\mathclose{}}
> &= \frac{1}{n(n-1)} \sum_{k=1}^{n} \sum_{l \ne k} \mathbb{d}_k \mathbb{d}_l
> \\ &\quad \text{(definition of expectation)}
> \\ &= \frac{1}{n(n-1)} \mathopen{}\left(\sum_{k=1}^{n} \sum_{l=1}^{n} \mathbb{d}_k \mathbb{d}_l - \sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}\right)\mathclose{}
> \\ &\quad \text{(all pairs, minus the pairs with } l = k \text{)}
> \\ &= \frac{1}{n(n-1)} \mathopen{}\left(\sum_{k=1}^{n} \mathbb{d}_k \sum_{l=1}^{n} \mathbb{d}_l - \sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}\right)\mathclose{}
> \\ &\quad \text{(factor the double sum)}
> \\ &= \frac{1}{n(n-1)} {\mathopen{}\left(0 - \sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}\right)\mathclose{}}
> \\ &\quad \text{(the } \mathbb{d}_k \text{ sum to 0)}
> \\ &= -\frac{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}}{n(n-1)}
> \\ &\quad \text{(simplify)}
> \end{aligned}
> \tag{5}$$
>
> Now take the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of [Moran’s I](#def-morans-i):
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[I\right]\mathclose{}}
> &= {\mathbb{E}\mathopen{}\left[\frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \frac{\sum_{i=1}^n\sum_{j=1}^nw_{ij} \Delta_i \Delta_j}{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}}\right]\mathclose{}}
> \\ &\quad \text{(definition of Moran's I)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \frac{\sum_{i=1}^n\sum_{j=1}^nw_{ij} {\mathbb{E}\mathopen{}\left[\Delta_i \Delta_j\right]\mathclose{}}}{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}}
> \\ &\quad \text{(linearity: shuffling changes only } \Delta_i \Delta_j \text{)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \frac{\sum_{i=1}^n\sum_{j \ne i} w_{ij} {\mathbb{E}\mathopen{}\left[\Delta_i \Delta_j\right]\mathclose{}}}{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}}
> \\ &\quad \text{(} w_{ii} = 0 \text{)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \frac{1}{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}} \sum_{i=1}^n\sum_{j \ne i} w_{ij} \mathopen{}\left(-\frac{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}}{n(n-1)}\right)\mathclose{}
> \\ &\quad \text{(substitute the expected product)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \frac{\sum_{i=1}^n\sum_{j \ne i} w_{ij}}{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}} \cdot \mathopen{}\left(-\frac{\sum_{k=1}^{n} {\mathopen{}\left(\mathbb{d}_k\right)\mathclose{}}^{2}}{n(n-1)}\right)\mathclose{}
> \\ &\quad \text{(factor out the constant)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \mathopen{}\left(-\frac{\sum_{i=1}^n\sum_{j \ne i} w_{ij}}{n(n-1)}\right)\mathclose{}
> \\ &\quad \text{(cancel the sum of squares)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \mathopen{}\left(-\frac{\sum_{i=1}^n\sum_{j=1}^nw_{ij}}{n(n-1)}\right)\mathclose{}
> \\ &\quad \text{(} w_{ii} = 0 \text{)}
> \\ &= -\frac{1}{n-1}
> \\ &\quad \text{(cancel the weights and } n\text{)}
> \end{aligned}
> \tag{6}$$

> **NOTE:**
>
> **Example 5 (All orders of four values)**  
>
> Show R code
>
> ``` downlit
> orders <- expand.grid(rep(list(sorted), times = 4))
> orders <- orders[apply(orders, 1, function(y) !anyDuplicated(y)), ]
> orders_i <- apply(orders, 1, morans_i, w = district_weights)
> c(orders = nrow(orders), mean = mean(orders_i))
> #>    orders      mean 
> #> 24.000000 -0.333333
> ```
>
> [Figure 4](#fig-all-orders) shows [Moran’s I](#def-morans-i) for every order of the values 2, 4, 6, and 8 in the districts of [Example 3](#exm-spatial-weights). The mean of the 24 values is -0.333. [Theorem 1](#thm-morans-i-mean) gives the same number, $-1 / (4 - 1)$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(data.frame(i = orders_i)) +
> >   ggplot2::aes(x = i) +
> >   ggplot2::geom_bar(width = 0.04, fill = "#1F82C0") +
> >   ggplot2::geom_vline(xintercept = mean(orders_i), linetype = "dashed") +
> >   ggplot2::labs(x = "Moran's I", y = "Number of orders") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Bar chart of Moran's I over the 24 orders of four values. The bars run from -1 to 0.33. A dashed line marks the mean, at -0.33.](spatial-statistics_files/figure-html/all-orders-plot-1.png)](spatial-statistics_files/figure-html/all-orders-plot-1.png "Figure 4: Moran’s I for each order of the values 2, 4, 6, and 8 in the four districts. The dashed line marks the mean.")
> >
> > Figure 4: [Moran’s I](#def-morans-i) for each order of the values 2, 4, 6, and 8 in the four districts. The dashed line marks the mean.

> **NOTE:**
>
> **Example 6 (A permutation test for the radon map)**  
>
> Show R code
>
> ``` downlit
> # the observed map counts as one of the shuffles
> permutation_p <- function(observed, shuffled) {
>   (1 + sum(shuffled >= observed)) / (1 + length(shuffled))
> }
> set.seed(204)
> radon_i <- morans_i(counties$log_radon, neighbors)
> radon_shuffled <- replicate(
>   999, morans_i(sample(counties$log_radon), neighbors)
> )
> c(I = radon_i, p = permutation_p(radon_i, radon_shuffled))
> #>        I        p 
> #> 0.233027 0.001000
> ```
>
> If location had nothing to do with radon, every shuffle of the county values would be as likely as the observed map. [Moran’s I](#def-morans-i) over all shuffles is its [permutation distribution](https://morrison-lab.github.io/sds/permutation-tests.html#def-permutation-distribution). There are too many shuffles to list, so [Figure 5](#fig-radon-permutation) uses [randomly](https://morrison-lab.github.io/pds/notation.html#def-random) chosen ones, 999 in all. We chose 30 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) for the [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram): fewer would hide detail, and more would make the heights of the bars noisier. Moran’s I for the observed map is 0.23. The value to compare it with isn’t 0 but the mean over all shuffles, which is -0.012 by [Theorem 1](#thm-morans-i-mean). Of the 999 shuffled maps, 0 have a Moran’s I as large as the observed map. The [Monte Carlo](https://morrison-lab.github.io/sds/permutation-tests.html#def-monte-carlo-p-value) $p$-value for positive [spatial autocorrelation](#def-spatial-autocorrelation) is therefore 0.001, and no $p$-value from 999 shuffles can be smaller than 0.001.
>
> The [permutation test](https://morrison-lab.github.io/sds/permutation-tests.html#def-permutation-distribution) is also approximate for a second reason. The value for a county with few houses varies more than the value for a county with many, so the shuffles aren’t exactly equally likely.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > ggplot2::ggplot(data.frame(i = radon_shuffled)) +
> >   ggplot2::aes(x = i) +
> >   ggplot2::geom_histogram(bins = 30, fill = "grey70", colour = "white") +
> >   ggplot2::geom_vline(
> >     xintercept = radon_i, colour = "#D55E00", linewidth = 1
> >   ) +
> >   ggplot2::labs(x = "Moran's I", y = "Number of shuffled maps") +
> >   ggplot2::theme_bw()
> > ```
> >
> > [![Histogram of Moran's I for 999 shuffled maps, centered near zero and mostly between -0.15 and 0.15. A solid line at 0.23 marks the observed map, to the right of every bar.](spatial-statistics_files/figure-html/radon-permutation-plot-1.png)](spatial-statistics_files/figure-html/radon-permutation-plot-1.png "Figure 5: Moran’s I for 999 shuffles of the county radon values. The orange line marks the observed map.")
> >
> > Figure 5: [Moran’s I](#def-morans-i) for 999 shuffles of the county radon values. The orange line marks the observed map.

# 3 Positively correlated observations carry less information

Methods for [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) use the wrong [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) for the mean of [correlated](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) ones.

> **NOTE:**
>
> **Exercise 2 (The mean of three correlated measurements)** Three wells along a road are tested for arsenic. Each measurement has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. The [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) is 0.5 between neighboring wells, and 0.2 between the first and the third.
>
> How many times as large is the variance of the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the three measurements as it would be for three [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated) measurements?

> **NOTE:**
>
> *Solution 2* (The mean of three correlated measurements). Let $Y_1$, $Y_2$, and $Y_3$ be the measurements.
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\frac{Y_1 + Y_2 + Y_3}{3}\right)\mathclose{}}
> &= \frac{1}{9} {\operatorname{Var}\mathopen{}\left(Y_1 + Y_2 + Y_3\right)\mathclose{}}
> \\ &\quad \text{(factor out the constant)}
> \\ &= \frac{1}{9} \mathopen{}\left(\sum_{i=1}^{3} {\operatorname{Var}\mathopen{}\left(Y_i\right)\mathclose{}} + 2 {\operatorname{Cov}\mathopen{}\left(Y_1, Y_2\right)\mathclose{}} + 2 {\operatorname{Cov}\mathopen{}\left(Y_2, Y_3\right)\mathclose{}} + 2 {\operatorname{Cov}\mathopen{}\left(Y_1, Y_3\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(variance of a sum)}
> \\ &= \frac{1}{9} \mathopen{}\left(3 \sigma^2+ 2 \cdot 0.5 \sigma^2+ 2 \cdot 0.5 \sigma^2+ 2 \cdot 0.2 \sigma^2\right)\mathclose{}
> \\ &\quad \text{(covariance is correlation times } \sigma^2\text{)}
> \\ &= \frac{5.4}{9} \sigma^2
> \\ &\quad \text{(add)}
> \\ &= 0.6 \sigma^2
> \\ &\quad \text{(divide)}
> \end{aligned}
> \tag{7}$$
>
> For [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated) measurements, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the mean would be $\sigma^2/ 3$. The variance is $0.6 \sigma^2/ (\sigma^2/ 3) = 1.8$ times as large.

> **NOTE:**
>
> **Theorem 2 (Positive correlation makes the variance of a mean larger)** Let $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $Y_1, \ldots, Y_n$, at least two of them, have the same positive [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Let ${\bar{r}}$ be the average [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) over the $n(n-1)$ [ordered pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of different observations. The variance of the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${\bar{Y}}$ is the variance for [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated) observations, $\sigma^2/ n$, times a factor. A positive average correlation makes the factor larger than 1:
>
> $${\operatorname{Var}\mathopen{}\left({\bar{Y}}\right)\mathclose{}} = \frac{\sigma^2}{n} \mathopen{}\left(1 + (n- 1) {\bar{r}}\right)\mathclose{}
> \tag{8}$$

> **NOTE:**
>
> *Proof*. $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left({\bar{Y}}\right)\mathclose{}}
> &= {\operatorname{Var}\mathopen{}\left(\frac{1}{n}\sum_{i=1}^{n} Y_i\right)\mathclose{}}
> \\ &\quad \text{(definition of the mean)}
> \\ &= \frac{1}{n^2} {\operatorname{Var}\mathopen{}\left(\sum_{i=1}^nY_i\right)\mathclose{}}
> \\ &\quad \text{(factor out the constant)}
> \\ &= \frac{1}{n^2} \sum_{i=1}^n\sum_{j=1}^n{\operatorname{Cov}\mathopen{}\left(Y_i, Y_j\right)\mathclose{}}
> \\ &\quad \text{(variance of a sum)}
> \\ &= \frac{1}{n^2} \mathopen{}\left(\sum_{i=1}^n{\operatorname{Var}\mathopen{}\left(Y_i\right)\mathclose{}} + \sum_{i=1}^n\sum_{j \ne i} {\operatorname{Cov}\mathopen{}\left(Y_i, Y_j\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(separate the terms with } j = i \text{)}
> \\ &= \frac{1}{n^2} \mathopen{}\left(n\sigma^2+ \sum_{i=1}^n\sum_{j \ne i} {\operatorname{Cov}\mathopen{}\left(Y_i, Y_j\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(equal variances)}
> \\ &= \frac{1}{n^2} \mathopen{}\left(n\sigma^2+ \sum_{i=1}^n\sum_{j \ne i} \sigma^2{\operatorname{Cor}\mathopen{}\left(Y_i, Y_j\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(definition of correlation, equal variances)}
> \\ &= \frac{1}{n^2} \mathopen{}\left(n\sigma^2+ \sigma^2\sum_{i=1}^n\sum_{j \ne i} {\operatorname{Cor}\mathopen{}\left(Y_i, Y_j\right)\mathclose{}}\right)\mathclose{}
> \\ &\quad \text{(factor out the constant)}
> \\ &= \frac{1}{n^2} \mathopen{}\left(n\sigma^2+ \sigma^2\, n(n- 1) {\bar{r}}\right)\mathclose{}
> \\ &\quad \text{(definition of the average correlation)}
> \\ &= \frac{n\sigma^2}{n^2} \mathopen{}\left(1 + (n- 1) {\bar{r}}\right)\mathclose{}
> \\ &\quad \text{(factor out } n\sigma^2\text{)}
> \\ &= \frac{\sigma^2}{n} \mathopen{}\left(1 + (n- 1) {\bar{r}}\right)\mathclose{}
> \\ &\quad \text{(cancel } n\text{)}
> \end{aligned}
> \tag{9}$$

> **NOTE:**
>
> **Example 7 (A weak correlation in a large study)**  
>
> Show R code
>
> ``` downlit
> variance_factor <- function(n, r) 1 + (n - 1) * r
> variance_factor(n = c(10, 100, 1000), r = 0.05)
> #> [1]  1.45  5.95 50.95
> ```
>
> Take an average [correlation](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) of only 0.05 between [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). By [Theorem 2](#thm-correlated-mean), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the mean of 100 observations is 6.0 times the variance for [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated) observations. The mean of those 100 observations has the same variance as the mean of only about 17 uncorrelated ones. In [Figure 6](#fig-variance-factor), the factor keeps growing with the size of the study.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > factor_grid <- expand.grid(n = 2:200, r = c(0.01, 0.05, 0.1))
> > factor_grid$factor <- variance_factor(factor_grid$n, factor_grid$r)
> > ggplot2::ggplot(factor_grid) +
> >   ggplot2::aes(
> >     x = n, y = factor, colour = factor(r), linetype = factor(r)
> >   ) +
> >   ggplot2::geom_line(linewidth = 0.8) +
> >   ggplot2::scale_colour_manual(values = c("#1F82C0", "#D55E00", "#009E73")) +
> >   ggplot2::labs(
> >     x = "Number of observations",
> >     y = "Variance of the mean,\nrelative to no correlation",
> >     colour = "Average correlation",
> >     linetype = "Average correlation"
> >   ) +
> >   ggplot2::theme_bw() +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Three straight lines that start at 1 and rise with the number of observations, up to 200. The line for an average correlation of 0.1 rises fastest, to about 21. The lines for 0.05 and 0.01 end at about 11 and 3.](spatial-statistics_files/figure-html/variance-factor-plot-1.png)](spatial-statistics_files/figure-html/variance-factor-plot-1.png "Figure 6: Variance of a mean of correlated observations, divided by the variance for the same number of uncorrelated observations.")
> >
> > Figure 6: [Variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a mean of [correlated](https://morrison-lab.github.io/pds/variance-covariance.html#def-correlation) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), divided by the variance for the same number of [uncorrelated](https://morrison-lab.github.io/pds/variance-covariance.html#def-uncorrelated) observations.

# 4 Further reading

- Wood [\[2, Sec. 5.8\]](#ref-wood2017generalized) covers smooths for areas such as counties and for locations such as wells.
- Rothman et al. [\[3, Ch. 30\]](#ref-me4) cover studies that compare groups of people in different places, and the [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) of those studies.
- Bunn [\[9\]](#ref-bunn2026spatial) is a [free online textbook](https://spatial.andybunn.org/) with worked examples in R. It covers point patterns, [spatial autocorrelation](#def-spatial-autocorrelation), kriging, and spatial regression, mostly with environmental [data](https://morrison-lab.github.io/sds/#def-data).

# References

\[1\]

F. E. Harrell, *Regression modeling strategies: With applications to linear models, logistic regression, and survival analysis*, 2nd ed. Springer, 2015. doi: [10.1007/978-3-319-19425-7](https://doi.org/10.1007/978-3-319-19425-7).

\[2\]

S. N. Wood, *Generalized additive models: An introduction with r*, 2nd ed. Chapman; Hall/CRC, 2017.

\[3\]

K. J. Rothman, T. L. Lash, T. J. VanderWeele, and S. Haneuse, *Modern epidemiology*, Fourth edition. Philadelphia: Wolters Kluwer, 2021.

\[4\]

R. A. Becker, A. R. Wilks, R. Brownrigg, T. P. Minka, and A. Deckmyn, *Maps: Draw geographical maps*. 2026. Available: <https://github.com/adeckmyn/maps>

\[5\]

Wikipedia contributors, “Spatial analysis — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Spatial_analysis>

\[6\]

Wikipedia contributors, “Spatial weight matrix — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Spatial_weight_matrix>

\[7\]

Wikipedia contributors, “Moran’s I — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Moran%27s_I>

\[8\]

P. A. P. Moran, “Notes on continuous stochastic phenomena,” *Biometrika*, vol. 37, no. 1–2, pp. 17–23, 1950, doi: [10.1093/biomet/37.1-2.17](https://doi.org/10.1093/biomet/37.1-2.17).

\[9\]

A. G. Bunn, *Spatial analysis for environmental data: An R-based introduction*. 2026. doi: [10.5281/zenodo.20651828](https://doi.org/10.5281/zenodo.20651828).

Back to top
