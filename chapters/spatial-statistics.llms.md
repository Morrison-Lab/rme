# Spatial Statistics

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

When nearby observations are alike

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

Much epidemiologic [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) comes with locations: a patient’s county, a sampled well, a clinic with a reported case. Nearby places often have similar [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome), because they share soil, weather, laws, and neighbors. Methods for [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) can then make [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) too small [\[1, Sec. 7.4\]](#ref-rms2e), as [Theorem 3.1](#thm-correlated-mean) shows for the mean.

The main sources are Wood [\[2\]](#ref-wood2017generalized) and Rothman et al. [\[3, Ch. 30\]](#ref-me4).

> **NOTE:**
>
> From the [Linear Models Overview](../chapters/Linear-models-overview.llms.md) chapter:
>
> - the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form)
>
> From the [Multilevel Models](../chapters/intro-multilevel-models.llms.md) chapter:
>
> - [random effects](../chapters/intro-multilevel-models.llms.md#def-random-effect)
> - the [radon data](../chapters/intro-multilevel-models.llms.md#exm-radon-data)
>
> From the [Generalized Additive Models](../chapters/generalized-additive-models.llms.md) chapter:
>
> - [generalized additive models](../chapters/generalized-additive-models.llms.md#def-gam)
>
> From [Probability for Data Science](https://morrison-lab.github.io/pds/):
>
> - [covariance](https://morrison-lab.github.io/pds/covariance.html#def-cov) and [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation)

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
  # a wide color bar keeps the numbers below it apart
  key_width <- ggplot2::unit(1.2, "cm")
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
    ggplot2::theme(
      legend.key.width = key_width,
      legend.title.position = "top"
    )
}
```

# 1 Patterns on a map

> **NOTE:**
>
> **Example 1.1 (Radon in the counties of Minnesota)** The [radon data](../chapters/intro-multilevel-models.llms.md#exm-radon-data) hold 919 houses in 85 counties. Basement readings run higher than first-floor readings, so we compare each house with all houses measured on the same floor. A county’s relative radon is the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of radon in its houses, minus the overall mean for the same floors.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_counties(counties$log_radon, "Relative\nlog radon")
> > ```
> >
> > [![Map of Minnesota with one color per county. Most counties in the south and west are orange, for more radon than average. Most counties in the northeast are blue, for less radon than average. Two counties are grey, for no measurements.](spatial-statistics_files/figure-revealjs/radon-map-1.png)](spatial-statistics_files/figure-revealjs/radon-map-1.png "Figure 1.1: Radon in each Minnesota county, relative to all houses measured on the same floors, in natural log units. The two gray counties have no measurements. Each axis is 0 near the middle of the state. The county outlines come from the maps R package [@becker2026maps].")
> >
> > Figure 1.1: Radon in each Minnesota county, relative to all houses measured on the same floors, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units. The two gray counties have no measurements. Each axis is 0 near the middle of the state. The county outlines come from the `maps` R package [\[4\]](#ref-becker2026maps).
>
> In [Figure 1.1](#fig-radon-map), neighboring counties tend to have similar colors. The pattern is clearest in the northeast, where every county has low radon.

> **NOTE:**
>
> **Definition 1.1 (Spatial autocorrelation, spatial dependence)**
>
> A variable has **spatial autocorrelation**, also called **spatial dependence**, if its values at nearby places tend to be more alike, or less alike, than [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) values would be [\[3, Ch. 30\]](#ref-me4), [\[5\]](#ref-wikipedia_spatial_analysis).

> **NOTE:**
>
> **Example 1.2 (Each county and its neighbors)**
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
> [Figure 1.2](#fig-neighbor-means) compares each county with the mean of its neighbors. The mean of the neighbors is positive for 43 of the 50 counties with positive relative radon, and for only 17 of the 35 other counties. This contrast suggests that radon has positive [spatial autocorrelation](#def-spatial-autocorrelation) in Minnesota.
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
> >   )
> > ```
> >
> > [![Scatterplot with one point per county. The horizontal axis is the county's relative log radon, and the vertical axis is the mean of its neighbors. The points are widely scattered around a line that rises from left to right.](spatial-statistics_files/figure-revealjs/neighbor-means-plot-1.png)](spatial-statistics_files/figure-revealjs/neighbor-means-plot-1.png "Figure 1.2: Relative radon in each Minnesota county and the mean for the counties on its borders, in natural log units, with a least-squares line.")
> >
> > Figure 1.2: Relative radon in each Minnesota county and the mean for the counties on its borders, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units, with a [least-squares](https://morrison-lab.github.io/sds/correlation-regression.html#def-ols) line.

# 2 Measuring spatial autocorrelation

A single number for the pattern on a map lets us ask whether the pattern could be due to chance. First we need a rule for which places are near each other.

## 2.1 Neighbors and Moran’s I

> **NOTE:**
>
> **Definition 2.1 (Spatial weight)**
>
> The **spatial weight** $w_{ij}$ says how strongly place $i$ is connected to place $j$ [\[6\]](#ref-wikipedia_spatial_weight_matrix). A place isn’t its own neighbor, so $w_{ii} = 0$. One common choice is the [indicator](https://morrison-lab.github.io/sds/data.html#def-indicator-variable) of a shared border:
>
> $$w_{ij} \stackrel{\text{def}}{=}{\mathbb{1}\mathopen{}\left(i \text{ and } j \text{ share a border}\right)\mathclose{}}
> \tag{2.1}$$

> **NOTE:**
>
> **Example 2.1 (Four districts in a row)**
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
> **Definition 2.2 (Moran’s I)**
>
> **Moran’s I** describes the [spatial autocorrelation](#def-spatial-autocorrelation) of a set of values [\[7\]](#ref-wikipedia_morans_i), [\[8\]](#ref-moran1950notes). For values $y_1, \ldots, y_n$, not all equal, with [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${\bar{y}}$ and [spatial weights](#def-spatial-weights) $w_{ij}$ with a positive [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation),
>
> $$I \stackrel{\text{def}}{=}
> \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}}
> \cdot
> \frac{\sum_{i=1}^n\sum_{j=1}^nw_{ij} {\mathopen{}\left(y_i - {\bar{y}}\right)\mathclose{}} {\mathopen{}\left(y_j - {\bar{y}}\right)\mathclose{}}}{\sum_{i=1}^n{\mathopen{}\left(y_i - {\bar{y}}\right)\mathclose{}}^{2}}
> \tag{2.2}$$

> **NOTE:**
>
> **Example 2.2 (Two arrangements of the same four values)**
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
> [Figure 2.1](#fig-morans-i) shows two ways to give the values 2, 4, 6, and 8 to the districts of [Example 2.1](#exm-spatial-weights). When the values are sorted, bordering districts are alike, and [Moran’s I](#def-morans-i) is positive. When high and low values alternate, bordering districts are unlike each other, and Moran’s I is negative.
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
> >   ggplot2::theme(
> >     axis.text.y = ggplot2::element_blank(),
> >     axis.ticks.y = ggplot2::element_blank(),
> >     panel.grid = ggplot2::element_blank()
> >   )
> > ```
> >
> > [![Two rows of four squares, for districts A to D. In the first row, the squares hold 8, 6, 4 and 2 and the color fades from left to right. In the second row, the squares hold 8, 2, 6 and 4 and dark and light squares alternate.](spatial-statistics_files/figure-revealjs/morans-i-plot-1.png)](spatial-statistics_files/figure-revealjs/morans-i-plot-1.png "Figure 2.1: Two arrangements of the values 2, 4, 6, and 8 in the four districts, with Moran’s I for each arrangement.")
> >
> > Figure 2.1: Two arrangements of the values 2, 4, 6, and 8 in the four districts, with [Moran’s I](#def-morans-i) for each arrangement.

## 2.2 Moran’s I without a pattern

To judge [Moran’s I](#def-morans-i) for a map, we need its usual values for maps without a pattern.

> **NOTE:**
>
> **Exercise 2.1 (Two places after a shuffle)** Three places have the values 1, 2, and 3, with [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) 2. We shuffle the three values over the three places, with all 6 orders equally likely.
>
> What is the [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the first place’s value minus 2, times the second place’s value minus 2?

> **NOTE:**
>
> *Solution 2.1* (Two places after a shuffle). The values minus their [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) are $-1$, $0$, and $1$. In four orders, one of the first two places gets a $0$, so the product is $0$. In the other two orders, the product is $-1$. The [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of the product is
>
> $$\begin{aligned}
> \frac{4 \cdot 0 + 2 \cdot (-1)}{6}
> &= \frac{-2}{6}
> \\ &\quad \text{(multiply and add)}
> \\ &= -\frac{1}{3}
> \\ &\quad \text{(divide top and bottom by 2)}
> \end{aligned}
> \tag{2.3}$$
>
> The answer is negative. If one place gets a high value, the values left for the others are smaller on average.

> **NOTE:**
>
> **Theorem 2.1 (Moran’s I is negative on average when the values are shuffled)** Take at least two values, not all equal, one for each of $n$ places. Shuffle the values over the places, with every order equally likely. Let $I$ be [Moran’s I](#def-morans-i) of the shuffled values, for [spatial weights](#def-spatial-weights) $w_{ij}$ with a positive [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation). The [expected value](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $I$ is negative, and depends only on the number of places:
>
> $${\mathbb{E}\mathopen{}\left[I\right]\mathclose{}} = -\frac{1}{n- 1}
> \tag{2.4}$$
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
> \tag{2.5}$$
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
> \\ &\quad \text{(divide by the sum of squares)}
> \\ &= \frac{n}{\sum_{i=1}^n\sum_{j=1}^nw_{ij}} \cdot \mathopen{}\left(-\frac{\sum_{i=1}^n\sum_{j=1}^nw_{ij}}{n(n-1)}\right)\mathclose{}
> \\ &\quad \text{(} w_{ii} = 0 \text{)}
> \\ &= -\frac{n}{n(n-1)}
> \\ &\quad \text{(divide top and bottom by the sum of the weights)}
> \\ &= -\frac{1}{n-1}
> \\ &\quad \text{(divide top and bottom by } n\text{)}
> \end{aligned}
> \tag{2.6}$$

> **NOTE:**
>
> **Example 2.3 (All orders of four values)**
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
> [Figure 2.2](#fig-all-orders) shows [Moran’s I](#def-morans-i) for every order of the values 2, 4, 6, and 8 in the districts of [Example 2.1](#exm-spatial-weights). The mean of the 24 values is -0.333. [Theorem 2.1](#thm-morans-i-mean) gives the same number, $-1 / (4 - 1)$.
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
> >   ggplot2::labs(x = "Moran's I", y = "Number of orders")
> > ```
> >
> > [![Bar chart of Moran's I over the 24 orders of four values. The bars run from -1 to 0.33. A dashed line marks the mean, at -0.33.](spatial-statistics_files/figure-revealjs/all-orders-plot-1.png)](spatial-statistics_files/figure-revealjs/all-orders-plot-1.png "Figure 2.2: Moran’s I for each order of the values 2, 4, 6, and 8 in the four districts. The dashed line marks the mean.")
> >
> > Figure 2.2: [Moran’s I](#def-morans-i) for each order of the values 2, 4, 6, and 8 in the four districts. The dashed line marks the mean.

> **NOTE:**
>
> **Example 2.4 (A permutation test for the radon map)**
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
> If location had nothing to do with radon, every shuffle of the county values would be as likely as the observed map. [Moran’s I](#def-morans-i) over all shuffles is its [permutation distribution](https://morrison-lab.github.io/sds/permutation-tests.html#def-permutation-distribution). There are too many shuffles to list, so [Figure 2.3](#fig-radon-permutation) uses [randomly](https://morrison-lab.github.io/pds/notation.html#def-random) chosen ones, 999 in all. We chose 30 [bins](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-bin) for the [histogram](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-histogram): fewer would hide detail, and more would make the heights of the bars noisier. Moran’s I for the observed map is 0.23. The value to compare it with isn’t 0 but the mean over all shuffles, which is -0.012 by [Theorem 2.1](#thm-morans-i-mean). Of the 999 shuffled maps, 0 have a Moran’s I as large as the observed map. The [Monte Carlo](https://morrison-lab.github.io/sds/permutation-tests.html#def-monte-carlo-p-value) $p$-value for positive [spatial autocorrelation](#def-spatial-autocorrelation) is therefore 0.001, and no $p$-value from 999 shuffles can be smaller than 0.001.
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
> >   ggplot2::labs(x = "Moran's I", y = "Number of shuffled maps")
> > ```
> >
> > [![Histogram of Moran's I for 999 shuffled maps, centered near zero and mostly between -0.15 and 0.15. A solid line at 0.23 marks the observed map, to the right of every bar.](spatial-statistics_files/figure-revealjs/radon-permutation-plot-1.png)](spatial-statistics_files/figure-revealjs/radon-permutation-plot-1.png "Figure 2.3: Moran’s I for 999 shuffles of the county radon values. The orange line marks the observed map.")
> >
> > Figure 2.3: [Moran’s I](#def-morans-i) for 999 shuffles of the county radon values. The orange line marks the observed map.

# 3 Positively correlated observations carry less information

Methods for [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) use the wrong [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) for the mean of [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) ones.

> **NOTE:**
>
> **Exercise 3.1 (The mean of three correlated measurements)** Three wells along a road are tested for arsenic. Each measurement has [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. The [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) is 0.5 between neighboring wells, and 0.2 between the first and the third.
>
> How many times as large is the variance of the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) of the three measurements as it would be for three [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) measurements?

> **NOTE:**
>
> *Solution 3.1* (The mean of three correlated measurements). Let $Y_1$, $Y_2$, and $Y_3$ be the measurements.
>
> $$\begin{aligned}
> &{\operatorname{Var}\mathopen{}\left(\frac{Y_1 + Y_2 + Y_3}{3}\right)\mathclose{}}
> \\ &= \frac{1}{9} {\operatorname{Var}\mathopen{}\left(Y_1 + Y_2 + Y_3\right)\mathclose{}}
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
> \tag{3.1}$$
>
> For [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) measurements, the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the mean would be $\sigma^2/ 3$. The variance is $0.6 \sigma^2/ (\sigma^2/ 3) = 1.8$ times as large.

> **NOTE:**
>
> **Theorem 3.1 (Positive correlation makes the variance of a mean larger)** Let $n$ [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) $Y_1, \ldots, Y_n$, at least two of them, have the same positive [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$. Let ${\bar{r}}$ be the average [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) over the $n(n-1)$ [ordered pairs](https://morrison-lab.github.io/mcs/chapters/cartesian-products.html#def-ordered-pair) of different observations. The variance of the [mean](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample-mean) ${\bar{Y}}$ is the variance for [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) observations, $\sigma^2/ n$, times a factor. A positive average correlation makes the factor larger than 1:
>
> $${\operatorname{Var}\mathopen{}\left({\bar{Y}}\right)\mathclose{}} = \frac{\sigma^2}{n} \mathopen{}\left(1 + (n- 1) {\bar{r}}\right)\mathclose{}
> \tag{3.2}$$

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
> \\ &\quad \text{(} n/ n^2 = 1 / n\text{)}
> \end{aligned}
> \tag{3.3}$$

> **NOTE:**
>
> **Example 3.1 (A weak correlation in a large study)**
>
> Show R code
>
> ``` downlit
> variance_factor <- function(n, r) 1 + (n - 1) * r
> variance_factor(n = c(10, 100, 1000), r = 0.05)
> #> [1]  1.45  5.95 50.95
> ```
>
> Take an average [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) of only 0.05 between [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation). By [Theorem 3.1](#thm-correlated-mean), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of the mean of 100 observations is 6.0 times the variance for [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) observations. The mean of those 100 observations has the same variance as the mean of only about 17 uncorrelated ones. In [Figure 3.1](#fig-variance-factor), the factor keeps growing with the size of the study.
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
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Three straight lines that start at 1 and rise with the number of observations, up to 200. The line for an average correlation of 0.1 rises fastest, to about 21. The lines for 0.05 and 0.01 end at about 11 and 3.](spatial-statistics_files/figure-revealjs/variance-factor-plot-1.png)](spatial-statistics_files/figure-revealjs/variance-factor-plot-1.png "Figure 3.1: Variance of a mean of correlated observations, divided by the variance for the same number of uncorrelated observations.")
> >
> > Figure 3.1: [Variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a mean of [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), divided by the variance for the same number of [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) observations.

# 4 Modeling the correlation

One way to handle [spatial autocorrelation](#def-spatial-autocorrelation) is to let the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) of a [regression model](../chapters/Intro-to-GLMs.llms.md#def-regression-model) be [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation), more strongly for nearby places than for distant ones.

> **NOTE:**
>
> **Definition 4.1 (Exponential correlation function)**
>
> The **exponential correlation function** makes the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) ${\operatorname{Cor}\mathopen{}\left(\varepsilon_i, \varepsilon_j\right)\mathclose{}}$ between two [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) fall with the [distance](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-euclidean-distance) ${d_{i j}}$ between their places [\[1, Sec. 7.5\]](#ref-rms2e), [\[9\]](#ref-wikipedia_covariance_function):
>
> $${\operatorname{Cor}\mathopen{}\left(\varepsilon_i, \varepsilon_j\right)\mathclose{}} \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{-{d_{i j}} / \rho\right\}\mathclose{}}
> \tag{4.1}$$
>
> The parameter $\rho > 0$ is a distance. The larger it is, the farther the correlation reaches.

> **NOTE:**
>
> **Example 4.1 (Correlation at three distances)**
>
> Show R code
>
> ``` downlit
> exponential_correlation <- function(distance, range) exp(-distance / range)
> exponential_correlation(distance = c(10, 50, 150), range = 50)
> #> [1] 0.8187308 0.3678794 0.0497871
> ```
>
> With $\rho = 50$ km, places 10 km apart have a [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) of 0.82, and places 150 km apart have a correlation of 0.05. [Figure 4.1](#fig-exponential-correlation) compares three values of $\rho$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > correlation_grid <- expand.grid(distance = 0:300, range = c(20, 50, 150))
> > correlation_grid$correlation <- exponential_correlation(
> >   correlation_grid$distance, correlation_grid$range
> > )
> > ggplot2::ggplot(correlation_grid) +
> >   ggplot2::aes(
> >     x = distance, y = correlation,
> >     colour = factor(range), linetype = factor(range)
> >   ) +
> >   ggplot2::geom_line(linewidth = 0.8) +
> >   ggplot2::scale_colour_manual(values = c("#1F82C0", "#D55E00", "#009E73")) +
> >   ggplot2::labs(
> >     x = "Distance (km)", y = "Correlation",
> >     colour = expression(rho ~ "(km)"), linetype = expression(rho ~ "(km)")
> >   ) +
> >   ggplot2::theme(legend.position = "bottom")
> > ```
> >
> > [![Three curves of correlation against distance from 0 to 300 kilometers. All start at 1. The curve for a range of 20 kilometers is close to zero by 100 kilometers, the curve for 50 by 250, and the curve for 150 is still near 0.14 at 300.](spatial-statistics_files/figure-revealjs/exponential-correlation-plot-1.png)](spatial-statistics_files/figure-revealjs/exponential-correlation-plot-1.png "Figure 4.1: Exponential correlation functions for three values of \rho.")
> >
> > Figure 4.1: [Exponential correlation functions](#def-exponential-correlation) for three values of $\rho$.

> **NOTE:**
>
> **Definition 4.2 (Nugget)**
>
> The **nugget** $\nu$ of a spatial [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) function is the amount by which it falls short of 1 for two places that are almost next to each other [\[10\]](#ref-wikipedia_variogram). For $\nu \in [0, 1)$, the [exponential correlation function](#def-exponential-correlation) for two different places becomes [\[11\]](#ref-pinheiro2026nlme)
>
> $${\operatorname{Cor}\mathopen{}\left(\varepsilon_i, \varepsilon_j\right)\mathclose{}} \stackrel{\text{def}}{=}{\mathopen{}\left(1 - \nu\right)\mathclose{}} {\operatorname{exp}\mathopen{}\left\{-{d_{i j}} / \rho\right\}\mathclose{}}
> \tag{4.2}$$

> **NOTE:**
>
> **Example 4.2 (Two causes of variation)**
>
> Show R code
>
> ``` downlit
> nugget_correlation <- function(distance, range, nugget) {
>   (1 - nugget) * exp(-distance / range)
> }
> nugget_correlation(distance = c(0.1, 10, 50), range = 50, nugget = 0.4)
> #> [1] 0.598801 0.491238 0.220728
> ```
>
> With $\rho = 50$ km and a [nugget](#def-nugget) of 0.4, even places 100 meters apart have a [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) of only 0.60. A nugget fits when part of the variation is particular to each place, such as the variation from one reading to the next, and the rest is shared with the places around it. [Figure 4.2](#fig-nugget) compares the curves with and without this nugget.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > nugget_grid <- expand.grid(distance = 0:200, nugget = c(0, 0.4))
> > nugget_grid$correlation <- nugget_correlation(
> >   nugget_grid$distance, 50, nugget_grid$nugget
> > )
> > ggplot2::ggplot(nugget_grid) +
> >   ggplot2::aes(
> >     x = distance, y = correlation,
> >     colour = factor(nugget), linetype = factor(nugget)
> >   ) +
> >   ggplot2::geom_line(linewidth = 0.8) +
> >   ggplot2::scale_colour_manual(values = c("#1F82C0", "#D55E00")) +
> >   ggplot2::coord_cartesian(ylim = c(0, 1)) +
> >   ggplot2::labs(
> >     x = "Distance (km)", y = "Correlation",
> >     colour = "Nugget", linetype = "Nugget"
> >   )
> > ```
> >
> > [![Two curves of correlation against distance from 0 to 200 kilometers. The curve without a nugget starts at 1. The curve with a nugget of 0.4 starts at 0.6. Both fall toward zero, and the curve with a nugget stays under the other.](spatial-statistics_files/figure-revealjs/nugget-plot-1.png)](spatial-statistics_files/figure-revealjs/nugget-plot-1.png "Figure 4.2: Exponential correlation functions with \rho = 50 km, without and with a nugget.")
> >
> > Figure 4.2: [Exponential correlation functions](#def-exponential-correlation) with $\rho = 50$ km, without and with a [nugget](#def-nugget).

> **NOTE:**
>
> **Definition 4.3 (Generalized least squares, GLS)**
>
> Take [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ with mean $\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$, as in a [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), where the [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) $\mathbf{X}$ has [full column rank](https://morrison-lab.github.io/lads/linear-algebra-subspaces.html#def-full-column-rank) and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ holds the $p + 1$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). Let the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ have any [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\Sigma$ with an [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse), so they need not be [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) or have equal [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). **Generalized least squares** (**GLS**) [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ by [\[1, Sec. 7.4\]](#ref-rms2e), [\[12\]](#ref-wikipedia_generalized_least_squares)
>
> $$\underbrace{\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}}_{(p+1) \times 1} \stackrel{\text{def}}{=}
> \underbrace{{\mathopen{}\left({\mathbf{X}}^{\top} {\Sigma^{-1}} \mathbf{X}\right)\mathclose{}}^{-1}}_{(p+1) \times (p+1)}
> \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n}
> \underbrace{{\Sigma^{-1}}}_{n\times n}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}_{n\times 1}
> \tag{4.3}$$

> **NOTE:**
>
> **Example 4.3 (Mean radon with and without correlated errors)**
>
> Show R code
>
> ``` downlit
> fit_counties <- function(formula, data, correlation = NULL) {
>   nlme::gls(
>     formula,
>     data = data,
>     weights = nlme::varFixed(~ 1 / houses),
>     correlation = correlation,
>     method = "ML"
>   )
> }
> by_distance <- nlme::corExp(value = 50, form = ~ east + north)
> mean_uncorrelated <- fit_counties(log_radon ~ 1, counties)
> mean_correlated <- fit_counties(log_radon ~ 1, counties, by_distance)
> by_distance_nugget <- nlme::corExp(
>   value = c(50, 0.5), form = ~ east + north, nugget = TRUE
> )
> mean_nugget <- fit_counties(log_radon ~ 1, counties, by_distance_nugget)
> fitted_range <- function(fit) {
>   coef(fit$modelStruct$corStruct, unconstrained = FALSE)[["range"]]
> }
> fitted_nugget <- function(fit) {
>   coef(fit$modelStruct$corStruct, unconstrained = FALSE)[["nugget"]]
> }
> se_ratio <- sqrt(
>   as.vector(vcov(mean_correlated)) / as.vector(vcov(mean_uncorrelated))
> )
> ```
>
> We [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) the mean county value by [generalized least squares](#def-gls) three times: with [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean), with the [exponential correlation function](#def-exponential-correlation), and with that function and a [nugget](#def-nugget). The `gls()` function in the `nlme` package first estimates the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the errors, here by [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) [\[11\]](#ref-pinheiro2026nlme).
>
> A county’s value is a mean over its houses, so all three models make the error [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to 1 divided by the number of houses. That choice is a simplification, because counties also vary for reasons that more houses wouldn’t remove.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > options(knitr.kable.NA = "")
> > gls_row <- function(fit, errors, range = NA, nugget = NA) {
> >   data.frame(
> >     errors = errors,
> >     mean = coef(fit)[["(Intercept)"]],
> >     se = sqrt(vcov(fit)[1, 1]),
> >     range = range,
> >     nugget = nugget,
> >     aic = AIC(fit)
> >   )
> > }
> > rbind(
> >   gls_row(mean_uncorrelated, "uncorrelated"),
> >   gls_row(mean_correlated, "exponential", fitted_range(mean_correlated)),
> >   gls_row(
> >     mean_nugget, "exponential, nugget",
> >     fitted_range(mean_nugget), fitted_nugget(mean_nugget)
> >   )
> > ) |>
> >   knitr::kable(
> >     digits = c(0, 3, 3, 0, 2, 1),
> >     col.names = c("Errors", "Mean", "SE", "$\\rho$ (km)", "Nugget", "AIC")
> >   )
> > ```
> >
> > | Errors              |   Mean |    SE | $\rho$ (km) | Nugget |   AIC |
> > |:--------------------|-------:|------:|------------:|-------:|------:|
> > | uncorrelated        |  0.000 | 0.041 |             |        | 129.5 |
> > | exponential         | -0.080 | 0.065 |          53 |        | 114.8 |
> > | exponential, nugget | -0.141 | 0.068 |         453 |   0.38 | 102.9 |
> >
> > Table 4.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean of the county radon values, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units, with its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) (SE), the parameters of the [exponential correlation function](#def-exponential-correlation), and the model’s [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic).
>
> In [Table 4.1](#tbl-gls-radon), both models with [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) errors have a smaller [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) than the model without, and the [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) is 1.6 times as large with the [exponential correlation function](#def-exponential-correlation). The mean for uncorrelated errors is 0, because weighting each county by its houses gives the average over all houses.
>
> The [nugget](#def-nugget) makes the AIC smaller still, and changes the picture. Without it, the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of $\rho$ is 53 km. With it, the estimate is 453 km: the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) starts at a smaller value and reaches much farther. This estimate is very uncertain: much smaller and much larger values fit nearly as well. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean also moves, from -0.08 to -0.14.
>
> [Figure 4.3](#fig-gls-radon) shows what the curve without a nugget misses. Counties about 75 to 225 km apart look more alike than the curve without a nugget says.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > county_distance <- as.matrix(dist(counties[c("east", "north")]))
> > scaled <- as.vector(residuals(mean_correlated, type = "pearson"))
> > products <- data.frame(
> >   distance = county_distance[upper.tri(county_distance)],
> >   product = outer(scaled, scaled)[upper.tri(county_distance)]
> > )
> > products <- products[products$distance < 300, ]
> > band <- cut(products$distance, breaks = seq(0, 300, by = 30))
> > bands <- data.frame(
> >   distance = as.vector(tapply(products$distance, band, mean)),
> >   product = as.vector(tapply(products$product, band, mean)),
> >   pairs = as.vector(table(band))
> > )
> > curve <- data.frame(distance = 0:300)
> > curve$product <- exponential_correlation(
> >   curve$distance, fitted_range(mean_correlated)
> > )
> > ggplot2::ggplot(bands) +
> >   ggplot2::aes(x = distance, y = product) +
> >   ggplot2::geom_hline(yintercept = 0, colour = "grey60") +
> >   ggplot2::geom_line(data = curve, colour = "#1F82C0", linewidth = 0.8) +
> >   ggplot2::geom_point(ggplot2::aes(size = pairs)) +
> >   ggplot2::scale_size_area(max_size = 4) +
> >   ggplot2::labs(
> >     x = "Distance between two counties (km)",
> >     y = "Average product of\nscaled residuals",
> >     size = "Pairs of\ncounties"
> >   )
> > ```
> >
> > [![Points show the average product of two counties' scaled residuals in bands of distance up to 300 kilometers. A small point for the few closest pairs is near zero. The other points fall slowly from about 0.35 near 50 kilometers to about 0.05 near 280. The fitted exponential curve falls faster, and the points from about 75 kilometers on lie over it.](spatial-statistics_files/figure-revealjs/radon-gls-plot-1.png)](spatial-statistics_files/figure-revealjs/radon-gls-plot-1.png "Figure 4.3: Average product of the residuals of two counties, each divided by the estimated standard deviation of its error, grouped by the distance between the counties (dots). The curve is the estimated exponential correlation function without a nugget.")
> >
> > Figure 4.3: Average product of the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) of two counties, each divided by the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of its [error](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean), grouped by the [distance](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-euclidean-distance) between the counties (dots). The curve is the estimated [exponential correlation function](#def-exponential-correlation) without a [nugget](#def-nugget).

> **NOTE:**
>
> **Theorem 4.1 (The generalized least squares mean of uncorrelated outcomes is a weighted average)** Suppose that the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_1, \ldots, Y_{n}$ share one [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$. The [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) is then a single [column of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) ones, $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}$. Suppose that the outcomes are [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated), and that outcome $i$ has the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2/ w_i$ for a known positive number $w_i$. Then the [generalized least squares](#def-gls) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\mu}_{\text{GLS}}$ is the [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the outcomes with weights $w_i$:
>
> $$\hat{\mu}_{\text{GLS}} = \frac{\sum_{i=1}^nw_i Y_i}{\sum_{i=1}^nw_i} \tag{4.4}$$

> **NOTE:**
>
> *Proof*. The [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\Sigma$ is [diagonal](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-diagonal-matrix) with entries $\sigma^2/ w_i$, so its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-matrix-inverse) is diagonal with entries $w_i / \sigma^2$. The first factor in [Equation 4.3](#eq-gls) uses the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the entries of that inverse:
>
> $$\begin{aligned}
> \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} {\Sigma^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}_{1 \times 1}
> &= \sum_{i=1}^n1 \cdot\frac{w_i}{\sigma^2} \cdot 1
> \\ &\quad \text{(the inverse is diagonal)}
> \\ &= \sum_{i=1}^n\frac{w_i}{\sigma^2}
> \\ &\quad \text{(multiply by 1)}
> \\ &= \frac{1}{\sigma^2} \sum_{i=1}^nw_i
> \\ &\quad \text{(factor out } 1 / \sigma^2\text{)}
> \end{aligned}
> \tag{4.5}$$
>
> The remaining factors in [Equation 4.3](#eq-gls) multiply each [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) by its entry:
>
> $$\begin{aligned}
> \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{1}}\vphantom{1}}}^{\top} {\Sigma^{-1}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}}_{1 \times 1}
> &= \sum_{i=1}^n1 \cdot\frac{w_i}{\sigma^2} \cdot Y_i
> \\ &\quad \text{(the inverse is diagonal)}
> \\ &= \sum_{i=1}^n\frac{w_i}{\sigma^2} Y_i
> \\ &\quad \text{(multiply by 1)}
> \\ &= \frac{1}{\sigma^2} \sum_{i=1}^nw_i Y_i
> \\ &\quad \text{(factor out } 1 / \sigma^2\text{)}
> \end{aligned}
> \tag{4.6}$$
>
> Substitute both into [Equation 4.3](#eq-gls):
>
> $$\begin{aligned}
> \hat{\mu}_{\text{GLS}}
> &= {\mathopen{}\left(\frac{1}{\sigma^2} \sum_{i=1}^nw_i\right)\mathclose{}}^{-1} \mathopen{}\left(\frac{1}{\sigma^2} \sum_{i=1}^nw_i Y_i\right)\mathclose{}
> \\ &\quad \text{(substitute)}
> \\ &= \frac{\frac{1}{\sigma^2} \sum_{i=1}^nw_i Y_i}{\frac{1}{\sigma^2} \sum_{i=1}^nw_i}
> \\ &\quad \text{(the inverse of a number is its reciprocal)}
> \\ &= \frac{\sum_{i=1}^nw_i Y_i}{\sum_{i=1}^nw_i}
> \\ &\quad \text{(multiply top and bottom by } \sigma^2\text{)}
> \end{aligned}
> \tag{4.7}$$

> **NOTE:**
>
> **Example 4.4 (Weighting counties by their houses)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > weighted_radon <- weighted.mean(counties$log_radon, w = counties$houses)
> > unweighted_radon <- mean(counties$log_radon)
> > gls_radon <- coef(mean_uncorrelated)[["(Intercept)"]]
> > stopifnot(abs(weighted_radon - gls_radon) < 1e-8)
> > tibble::tribble(
> >   ~Method, ~Mean,
> >   "Generalized least squares", gls_radon,
> >   "Average weighted by houses", weighted_radon,
> >   "Average without weights", unweighted_radon
> > ) |>
> >   # adding 0 prints a tiny negative number as 0
> >   dplyr::mutate(Mean = round(Mean, 6) + 0) |>
> >   knitr::kable(digits = 3)
> > ```
> >
> > | Method                     |  Mean |
> > |:---------------------------|------:|
> > | Generalized least squares  | 0.000 |
> > | Average weighted by houses | 0.000 |
> > | Average without weights    | 0.145 |
> >
> > Table 4.2: Three [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the county radon values, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units.
>
> The model for [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) in [Example 4.3](#exm-gls-radon) takes the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a county’s value to be [proportional](https://morrison-lab.github.io/mds/algebra-sums.html#def-proportional) to 1 divided by its number of houses. The weight $w_i$ in [Theorem 4.1](#thm-gls-weighted-mean) is therefore the number of houses in county $i$. [Table 4.2](#tbl-gls-weighted-mean) shows that this [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) equals the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) from `gls()`.
>
> Weighting by houses turns the county [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) back into the average over all 919 houses. The house values are [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) from a [linear regression](https://morrison-lab.github.io/sds/correlation-regression.html#def-linear-regression) with an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), so their average is 0 by [Corollary: With an intercept term, the residuals sum to zero](../chapters/linear-model-diagnostics.llms.md#cor-ols-resid-sum-zero). Without weights, the average is 0.15, because a county with few houses then has the same weight as a county with many.

> **NOTE:**
>
> **Theorem 4.2 (The covariance matrix of generalized least squares uses the inverse of the error covariance matrix)** Suppose that the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\Sigma$ of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ in [Definition 4.3](#def-gls) is known. Then the [generalized least squares](#def-gls) [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}$ has the covariance matrix:
>
> $${\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}\right)\mathclose{}}
> = \underbrace{{\mathopen{}\left({\mathbf{X}}^{\top} {\Sigma^{-1}} \mathbf{X}\right)\mathclose{}}^{-1}}_{(p+1) \times (p+1)}
> \tag{4.8}$$

> **NOTE:**
>
> *Proof*. Let $\mathbf{M}$ and $\mathbf{A}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) two [matrices](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) from [Equation 4.3](#eq-gls):
>
> $$\begin{aligned}
> \underbrace{\mathbf{M}}_{(p+1) \times (p+1)} &\stackrel{\text{def}}{=}{\mathbf{X}}^{\top} {\Sigma^{-1}} \mathbf{X}
> \\ \underbrace{\mathbf{A}}_{(p+1) \times n} &\stackrel{\text{def}}{=}{\mathbf{M}^{-1}} {\mathbf{X}}^{\top} {\Sigma^{-1}} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> \end{aligned}
> \tag{4.9}$$
>
> The [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) is then $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}} = \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$. The matrix $\Sigma$ is [symmetric](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#def-symmetric-matrix), so its [inverse](https://morrison-lab.github.io/lads/linear-algebra-special-matrices.html#cor-inverse-symmetric) is symmetric. The matrix $\mathbf{M}$ is therefore symmetric too, and so is ${\mathbf{M}^{-1}}$. The [transpose](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) of $\mathbf{A}$ is:
>
> $$\begin{aligned}
> \underbrace{{\mathbf{A}}^{\top}}_{n\times (p+1)} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> &= {\mathopen{}\left({\mathbf{M}^{-1}} {\mathbf{X}}^{\top} {\Sigma^{-1}}\right)\mathclose{}}^{\top} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(definition of } \mathbf{A} \text{)}
> \\ &= {\mathopen{}\left({\Sigma^{-1}}\right)\mathclose{}}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top}\right)\mathclose{}}^{\top} {\mathopen{}\left({\mathbf{M}^{-1}}\right)\mathclose{}}^{\top}
> && \text{(transpose of a product)}
> \\ &= {\Sigma^{-1}} \, {\mathopen{}\left({\mathbf{X}}^{\top}\right)\mathclose{}}^{\top} {\mathbf{M}^{-1}} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(symmetric matrices)}
> \\ &= {\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}}
> && \text{(transpose twice)}
> \end{aligned}
> \tag{4.10}$$
>
> The [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ have the same [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) as the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$, because their mean $\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is constant. When a constant matrix $\mathbf{A}$ multiplies a [random vector](https://morrison-lab.github.io/pds/random-variables.html#def-random-variable), the covariance matrix gains the factor $\mathbf{A}$ on the left and the factor ${\mathbf{A}}^{\top}$ on the right:
>
> $$\begin{aligned}
> {\operatorname{Cov}\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}\right)\mathclose{}}
> &= \mathbf{A} \Sigma{\mathbf{A}}^{\top}
> && \text{(constant matrix)}
> \\ &= \mathopen{}\left({\mathbf{M}^{-1}} {\mathbf{X}}^{\top} {\Sigma^{-1}}\right)\mathclose{} \Sigma\mathopen{}\left({\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}}\right)\mathclose{} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(substitute)}
> \\ &= {\mathbf{M}^{-1}} {\mathbf{X}}^{\top} \mathopen{}\left({\Sigma^{-1}} \Sigma\right)\mathclose{} {\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(regroup)}
> \\ &= {\mathbf{M}^{-1}} {\mathbf{X}}^{\top} \mathbb{I}_{n} {\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(inverse times matrix)}
> \\ &= {\mathbf{M}^{-1}} \mathopen{}\left({\mathbf{X}}^{\top} {\Sigma^{-1}} \mathbf{X}\right)\mathclose{} {\mathbf{M}^{-1}} % <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(identity matrix)}
> \\ &= {\mathbf{M}^{-1}} \mathbf{M} {\mathbf{M}^{-1}}
> && \text{(definition of } \mathbf{M} \text{)}
> \\ &= \mathbb{I}_{p+1} {\mathbf{M}^{-1}}
> && \text{(inverse times matrix)}
> \\ &= {\mathbf{M}^{-1}}
> && \text{(identity matrix)}
> \end{aligned}
> \tag{4.11}$$

> **NOTE:**
>
> **Example 4.5 (Computing the standard errors of the mean radon)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > n_counties <- nrow(counties)
> > error_covariance <- function(fit, correlation) {
> >   error_sd <- fit$sigma / sqrt(counties$houses)
> >   correlation * outer(error_sd, error_sd)
> > }
> > theorem_se <- function(covariance) {
> >   inverse_covariance <- solve(covariance)
> >   variance <- 1 / sum(inverse_covariance)
> >   sqrt(variance * n_counties / (n_counties - 1))
> > }
> > gls_se <- function(fit) {
> >   covariance <- vcov(fit)
> >   sqrt(covariance[1, 1])
> > }
> > no_correlation <- diag(n_counties)
> > range_km <- fitted_range(mean_correlated)
> > correlation_by_distance <- exponential_correlation(county_distance, range_km)
> > covariance_uncorrelated <- error_covariance(mean_uncorrelated, no_correlation)
> > covariance_correlated <- error_covariance(
> >   mean_correlated, correlation_by_distance
> > )
> > theorem_uncorrelated <- theorem_se(covariance_uncorrelated)
> > theorem_correlated <- theorem_se(covariance_correlated)
> > gls_uncorrelated <- gls_se(mean_uncorrelated)
> > gls_correlated <- gls_se(mean_correlated)
> > stopifnot(
> >   abs(theorem_uncorrelated - gls_uncorrelated) < 1e-6,
> >   abs(theorem_correlated - gls_correlated) < 1e-6
> > )
> > tibble::tribble(
> >   ~Errors, ~`Theorem SE`, ~`gls() SE`,
> >   "uncorrelated", theorem_uncorrelated, gls_uncorrelated,
> >   "exponential", theorem_correlated, gls_correlated
> > ) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Errors       | Theorem SE | gls() SE |
> > |:-------------|-----------:|---------:|
> > | uncorrelated |     0.0413 |   0.0413 |
> > | exponential  |     0.0649 |   0.0649 |
> >
> > Table 4.3: [Standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) (SE) of the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) mean county radon value, from [Theorem 4.2](#thm-gls-cov) and from `gls()`.
>
> The models in [Example 4.3](#exm-gls-radon) have only an [intercept term](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-intercept), so $\mathbf{X}$ is one [column of](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-column) ones. The [matrix](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) ${\mathbf{X}}^{\top} {\Sigma^{-1}} \mathbf{X}$ in [Theorem 4.2](#thm-gls-cov) is then a single number, the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of every entry of ${\Sigma^{-1}}$. For a known $\Sigma$, the [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) is 1 divided by the [square root](https://morrison-lab.github.io/mds/algebra-basics.html#def-square-root) of that sum.
>
> [Theorem 4.2](#thm-gls-cov) takes $\Sigma$ as known, but `gls()` [estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate) it. When it uses [maximum likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle), `gls()` also multiplies the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) by $n/ (n- 1)$ when the model has one [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). The standard errors in [Table 4.3](#tbl-gls-cov) include that factor for the 85 counties, and they equal the ones from `gls()`.

> **NOTE:**
>
> **Theorem 4.3 (No linear unbiased estimator has a smaller variance than generalized least squares)** Suppose that the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) $\Sigma$ of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ in [Definition 4.3](#def-gls) is known. Let $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ be a constant [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) with $p + 1$ entries, such as the [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) of one person. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}$ be a constant vector with $n$ entries. Suppose that the [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) is an [unbiased estimator](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) of $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ for every value of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Then the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of that [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) is at least the variance of the [generalized least squares](#def-gls) estimator:
>
> $${\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}} \ge {\operatorname{Var}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}\right)\mathclose{}}
> \tag{4.12}$$
>
> For [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated) errors with equal variances, this [result](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) is the Gauss-Markov [theorem](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-theorem) [\[2, p. 18\]](#ref-wood2017generalized).

> **NOTE:**
>
> *Proof*. First, we use the [unbiasedness](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$. The [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of this [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) is:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right]\mathclose{}}
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot {\mathbb{E}\mathopen{}\left[\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right]\mathclose{}}
> && \text{(}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}\text{ is constant)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot \mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> && \text{(mean of the outcomes)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}}^{\top} \mathopen{}\left(\mathbf{X}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> && \text{(write as a matrix product)}
> \\ &= \mathopen{}\left({\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}}^{\top} \mathbf{X}\right)\mathclose{} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}% <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(regroup)}
> \\ &= {\mathopen{}\left({\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(transpose of a product)}
> \\ &= \mathopen{}\left({\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(write as a dot product)}
> \end{aligned}
> \tag{4.13}$$
>
> The mean equals $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Two [vectors](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) that have the same [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product) with every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ are equal, so:
>
> $$\underbrace{{\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}}_{(p+1) \times 1} = \underbrace{\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}_{(p+1) \times 1}
> \tag{4.14}$$
>
> Next, we write the [generalized least squares](#def-gls) estimator as a [linear combination](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) too. Take the [matrices](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix) $\mathbf{M}$ and $\mathbf{A}$ from [Equation 4.9](#eq-prf-gls-cov-names), so that $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}} = \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$. Let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the weights of that linear combination, and let $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$ denote the [difference between](https://morrison-lab.github.io/mds/algebra-basics.html#def-signed-difference) the two vectors of weights:
>
> $$\begin{aligned}
> \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}_{n\times 1} &\stackrel{\text{def}}{=}{\mathbf{A}}^{\top} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> \\ \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}_{n\times 1} &\stackrel{\text{def}}{=}\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> \end{aligned}
> \tag{4.15}$$
>
> Then:
>
> $$\begin{aligned}
> \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}
> &= {\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}^{\top} \mathbf{A} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}
> && \text{(write as a matrix product)}
> \\ &= {\mathopen{}\left({\mathbf{A}}^{\top} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}
> && \text{(transpose of a product)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}
> && \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\text{)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}
> && \text{(write as a dot product)}
> \end{aligned}
> \tag{4.16}$$
>
> [Equation 4.10](#eq-prf-gls-cov-transpose) gives the [transpose](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-transpose) of $\mathbf{A}$. Substitute it into the [definition of](https://morrison-lab.github.io/mcs/chapters/direct-proof.html#def-definition) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$:
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}= {\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> \tag{4.17}$$
>
> The vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ satisfies the same equation as $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}$:
>
> $$\begin{aligned}
> {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> &= {\mathbf{X}}^{\top} {\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}% <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\text{)}
> \\ &= \mathbf{M} {\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> && \text{(definition of } \mathbf{M} \text{)}
> \\ &= \mathbb{I}_{p+1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> && \text{(matrix times its inverse)}
> \\ &= \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> && \text{(identity matrix)}
> \end{aligned}
> \tag{4.18}$$
>
> [Equation 4.14](#eq-prf-gls-smallest-unbiased) and [Equation 4.18](#eq-prf-gls-smallest-a) then give:
>
> $$\begin{aligned}
> {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> &= {\mathbf{X}}^{\top} \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}- \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\right)\mathclose{}
> && \text{(definition of } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\text{)}
> \\ &= {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} - {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> && \text{(distribute)}
> \\ &= \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> && \text{(substitute both)}
> \\ &= \mathbf{0}_{(p+1) \times 1}
> && \text{(subtract)}
> \end{aligned}
> \tag{4.19}$$
>
> The product ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ is therefore 0:
>
> $$\begin{aligned}
> {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma{\Sigma^{-1}} \mathbf{X}{\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}% <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\text{)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbb{I}_{n} \mathbf{X}{\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}% <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(matrix times its inverse)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \mathbf{X}{\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}% <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(identity matrix)}
> \\ &= {\mathopen{}\left({\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}}^{\top} {\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}% <!-- check-macro-expansions: allow: this row shows the separate factors -->
> && \text{(transpose of a product)}
> \\ &= \mathbf{0}_{1 \times (p+1)} {\mathbf{M}^{-1}} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
> && \text{(substitute } {\mathbf{X}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \text{)}
> \\ &= 0
> && \text{(multiply by zeros)}
> \end{aligned}
> \tag{4.20}$$
>
> In other words, $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}$ and the generalized least squares estimator are [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated).
>
> Finally, we compare the two [variances](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance). The vector $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}$ is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}$ and $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$, by the definition of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}$. The outcomes have the same [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) as the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean). Two lines of the next display use [Theorem 3 in Covariance matrices (Probability for Data Science)](https://morrison-lab.github.io/pds/covariance-matrix.html#thm-var-lincom), as their reasons say:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}}
> &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}
> \\ &\quad \text{(variance of a linear combination)}
> \\ &= {\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}+ \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}}^{\top} \Sigma \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}+ \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}\right)\mathclose{}
> \\ &\quad \text{(substitute } \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{w}}\vphantom{w}}\text{)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> \\ &\quad \text{(expand the product)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} + 2 \, {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> \\ &\quad \text{(} \Sigma\text{ is symmetric, so the middle terms are equal)}
> \\ &= {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} + {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}}^{\top} \Sigma \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}}
> \\ &\quad \text{(the middle term is 0)}
> \\ &= {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}}
> \\ &\quad \text{(variance of a linear combination)}
> \\ &= {\operatorname{Var}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{\text{GLS}}\right)\mathclose{}} + {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{d}}\vphantom{d}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{Y}}\vphantom{Y}}\right)\mathclose{}}
> \\ &\quad \text{(} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\text{ gives generalized least squares)}
> \end{aligned}
> \tag{4.21}$$
>
> The last variance is at least 0, which gives [Equation 4.12](#eq-gls-smallest-variance).

> **NOTE:**
>
> **Example 4.6 (Three ways to average the counties)**
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > average_se <- function(weights) {
> >   variance <- t(weights) %*% covariance_correlated %*% weights
> >   sqrt(variance[1, 1])
> > }
> > inverse_correlated <- solve(covariance_correlated)
> > gls_weights <- rowSums(inverse_correlated) / sum(inverse_correlated)
> > house_weights <- counties$houses / sum(counties$houses)
> > equal_weights <- rep(1 / n_counties, times = n_counties)
> > gls_mean <- sum(gls_weights * counties$log_radon)
> > stopifnot(abs(gls_mean - coef(mean_correlated)[["(Intercept)"]]) < 1e-6)
> > smallest_se <- average_se(gls_weights)
> > houses_se <- average_se(house_weights)
> > equal_se <- average_se(equal_weights)
> > stopifnot(smallest_se < houses_se, smallest_se < equal_se)
> > excess_houses <- houses_se / smallest_se - 1
> > tibble::tribble(
> >   ~Method, ~Mean, ~SE,
> >   "Generalized least squares", gls_mean, smallest_se,
> >   "Average weighted by houses", weighted_radon, houses_se,
> >   "Average without weights", unweighted_radon, equal_se
> > ) |>
> >   # adding 0 prints a tiny negative number as 0
> >   dplyr::mutate(Mean = round(Mean, 6) + 0) |>
> >   knitr::kable(digits = 4)
> > ```
> >
> > | Method                     |    Mean |     SE |
> > |:---------------------------|--------:|-------:|
> > | Generalized least squares  | -0.0800 | 0.0645 |
> > | Average weighted by houses |  0.0000 | 0.1013 |
> > | Average without weights    |  0.1454 | 0.1613 |
> >
> > Table 4.4: Three [averages](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the county radon values, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units, with their [standard errors](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) (SE) under the [exponential correlation function](#def-exponential-correlation).
>
> Suppose that the county values have the [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) that `gls()` [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) with the [exponential correlation function](#def-exponential-correlation) in [Example 4.3](#exm-gls-radon). Each method in [Table 4.4](#tbl-gls-smallest-variance) is a [weighted average](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-weighted-average) of the county values, and its weights add up to 1. All three are therefore [unbiased](https://morrison-lab.github.io/sds/estimation.html#def-unbiased) for the mean that the counties share.
>
> - [Generalized least squares](#def-gls) has the smallest [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error), as [Theorem 4.3](#thm-gls-smallest-variance) says.
> - According to [Theorem 4.1](#thm-gls-weighted-mean), weighting by houses is [generalized least squares](#def-gls) when the county values are [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated), so it would have the smallest standard error then. With this covariance matrix, its standard error is 57% larger than the smallest one.
> - The average without weights uses neither the numbers of houses nor the [correlations](https://morrison-lab.github.io/pds/covariance.html#def-correlation).
>
> [Theorem 4.3](#thm-gls-smallest-variance) takes the covariance matrix as known, so this table leaves out the factor for an estimated [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Example 4.5](#exm-gls-cov).

# 5 Explaining the pattern

A second way is to find out why nearby places are alike, and to put the reason in the model.

> **NOTE:**
>
> **Example 5.1 (Uranium explains most of the pattern in radon)**
>
> Show R code
>
> ``` downlit
> uranium_fit <- lm(log_radon ~ floor + log_uranium, data = radon)
> counties$after_uranium <- county_mean(
>   resid(uranium_fit), radon$county
> )
> uranium_i <- morans_i(counties$after_uranium, neighbors)
> set.seed(204)
> uranium_p <- permutation_p(
>   uranium_i,
>   replicate(999, morans_i(sample(counties$after_uranium), neighbors))
> )
> c(
>   before = radon_i,
>   after = uranium_i,
>   p_after = uranium_p
> )
> #>     before      after    p_after 
> #>  0.2330273 -0.0353167  0.6400000
> ```
>
> Radon comes from the decay of uranium in soil and rock [\[13\]](#ref-wikipedia_radon), and uranium in the soil has strong [spatial autocorrelation](#def-spatial-autocorrelation): [Moran’s I](#def-morans-i) of the counties’ [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) uranium is 0.76. We add this uranium variable to the [linear regression model](../chapters/Linear-models-overview.llms.md#def-lm-general-form), and average the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) over each county.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > plot_counties(counties$after_uranium, "Mean\nresidual")
> > ```
> >
> > [![Map of Minnesota with one color per county, for the mean residual after adjusting for uranium. Orange and blue counties are mixed over most of the state. The far northeast is still blue, but paler than before.](spatial-statistics_files/figure-revealjs/uranium-pattern-map-1.png)](spatial-statistics_files/figure-revealjs/uranium-pattern-map-1.png "Figure 5.1: Mean residual in each Minnesota county, after adjusting for the floor of the measurement and the county’s uranium.")
> >
> > Figure 5.1: Mean [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) in each Minnesota county, after adjusting for the floor of the measurement and the county’s uranium.
>
> High and low counties are more mixed in [Figure 5.1](#fig-uranium-pattern) than in [Figure 1.1](#fig-radon-map). Moran’s I falls from 0.23 to -0.04, and the [Monte Carlo](https://morrison-lab.github.io/sds/permutation-tests.html#def-monte-carlo-p-value) $p$-value is 0.64. So we have no sign that neighboring counties are still alike after adjusting for uranium.

> **NOTE:**
>
> **Example 5.2 (Correlated errors add nothing once uranium is in the model)**
>
> Show R code
>
> ``` downlit
> uranium_uncorrelated <- fit_counties(log_radon ~ log_uranium, counties)
> uranium_correlated <- fit_counties(
>   log_radon ~ log_uranium, counties, by_distance
> )
> uranium_nugget <- fit_counties(
>   log_radon ~ log_uranium, counties, by_distance_nugget
> )
> closest <- min(county_distance[upper.tri(county_distance)])
> largest_correlation <- max(
>   exponential_correlation(closest, fitted_range(uranium_correlated)),
>   nugget_correlation(
>     closest, fitted_range(uranium_nugget), fitted_nugget(uranium_nugget)
>   )
> )
> ```
>
> We repeat the comparison of [Example 4.3](#exm-gls-radon) with the [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of uranium in the model.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > slope_row <- function(fit, errors) {
> >   data.frame(
> >     errors = errors,
> >     slope = coef(fit)[["log_uranium"]],
> >     se = sqrt(vcov(fit)["log_uranium", "log_uranium"]),
> >     aic = AIC(fit)
> >   )
> > }
> > rbind(
> >   slope_row(uranium_uncorrelated, "uncorrelated"),
> >   slope_row(uranium_correlated, "exponential"),
> >   slope_row(uranium_nugget, "exponential, nugget")
> > ) |>
> >   knitr::kable(
> >     digits = c(0, 3, 3, 1),
> >     col.names = c("Errors", "Uranium coefficient", "SE", "AIC")
> >   )
> > ```
> >
> > | Errors              | Uranium coefficient |    SE |  AIC |
> > |:--------------------|--------------------:|------:|-----:|
> > | uncorrelated        |               0.751 | 0.078 | 68.3 |
> > | exponential         |               0.751 | 0.078 | 70.3 |
> > | exponential, nugget |               0.751 | 0.078 | 72.3 |
> >
> > Table 5.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) uranium [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) over the counties of Minnesota, with its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) (SE) and the model’s [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic).
>
> In [Table 5.1](#tbl-uranium-gls), the three fits agree on the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error). The models with [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) have the higher [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), because they fit no better and have more parameters. Their largest [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between two counties is 0.000, so they treat the counties as [uncorrelated](https://morrison-lab.github.io/pds/covariance.html#def-uncorrelated).

> **NOTE:**
>
> *Remark 5.1* (Look for the predictor first). [Residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) with [spatial autocorrelation](#def-spatial-autocorrelation) often mean that the model lacks a [predictor](../chapters/Intro-to-GLMs.llms.md#def-predictors) with a spatial pattern. Rothman et al. [\[3, Ch. 30\]](#ref-me4) name unmeasured [risk factors](../chapters/Intro-to-GLMs.llms.md#def-predictors) as the reason why nearby regions tend to have similar disease [rates](https://morrison-lab.github.io/mds/algebra-sums.html#def-rate). A plot of residuals against [fitted values](../chapters/Linear-models-overview.llms.md#def-fitted-value) doesn’t show the problem, because it leaves out the locations [\[2, Sec. 7.6, p. 364\]](#ref-wood2017generalized). Map the residuals, or compute [Moran’s I](#def-morans-i) from them.

# 6 Smooth terms for location

A third way is to let the mean [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) vary smoothly over the map. A [generalized additive model](../chapters/generalized-additive-models.llms.md#def-gam) can include a smooth term in two variables, such as a place’s east and north coordinates. The `mgcv` package fits one with the term `s(east, north, bs = "gp")`, a method also known as [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) process regression or kriging [\[2, Sec. 5.8.2\]](#ref-wood2017generalized).

> **NOTE:**
>
> **Example 6.1 (A smooth map of radon)**
>
> Show R code
>
> ``` downlit
> radon$east <- counties$east[radon$county]
> radon$north <- counties$north[radon$county]
> location_gam <- mgcv::gam(
>   log_radon ~ floor +
>     s(east, north, bs = "gp", k = 40) +
>     s(county, bs = "re"),
>   data = radon,
>   method = "REML"
> )
> stopifnot(location_gam$converged)
> ```
>
> This model has a smooth term for the location of the county’s center, and a [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) for the county. The random effect lets a county differ from the counties around it, however many houses it has. [Figure 6.1](#fig-location-smooth) maps the smooth term.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > smooth_of_location <- predict(
> >   location_gam,
> >   newdata = data.frame(
> >     floor = 0,
> >     county = counties$county,
> >     east = counties$east,
> >     north = counties$north
> >   ),
> >   type = "terms"
> > )[, "s(east,north)"]
> > plot_counties(smooth_of_location, "Smooth\nterm")
> > ```
> >
> > [![Map of Minnesota with one color per county, for the smooth term of the model. The color changes gradually, from orange in the south and west to blue in the northeast.](spatial-statistics_files/figure-revealjs/location-smooth-map-1.png)](spatial-statistics_files/figure-revealjs/location-smooth-map-1.png "Figure 6.1: Estimated smooth term for location in Minnesota, at the center of each county, in natural log units of radon.")
> >
> > Figure 6.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) smooth term for location in Minnesota, at the center of each county, in [natural log](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) units of radon.

> **NOTE:**
>
> **Example 6.2 (The uranium coefficient with and without location)**
>
> Show R code
>
> ``` downlit
> uranium_gam <- mgcv::gam(
>   log_radon ~ floor + log_uranium + s(county, bs = "re"),
>   data = radon,
>   method = "REML"
> )
> uranium_location_gam <- mgcv::gam(
>   log_radon ~ floor + log_uranium +
>     s(east, north, bs = "gp", k = 40) +
>     s(county, bs = "re"),
>   data = radon,
>   method = "REML"
> )
> stopifnot(uranium_gam$converged, uranium_location_gam$converged)
> ```
>
> Uranium and location compete to explain the same pattern.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > uranium_row <- function(fit, terms) {
> >   data.frame(
> >     terms = terms,
> >     slope = coef(fit)[["log_uranium"]],
> >     se = sqrt(vcov(fit)["log_uranium", "log_uranium"])
> >   )
> > }
> > uranium_slopes <- rbind(
> >   uranium_row(uranium_gam, "uranium"),
> >   uranium_row(uranium_location_gam, "uranium and location")
> > )
> > knitr::kable(
> >   uranium_slopes,
> >   digits = 2,
> >   col.names = c("Model includes", "Uranium coefficient", "SE")
> > )
> > ```
> >
> > | Model includes       | Uranium coefficient |   SE |
> > |:---------------------|--------------------:|-----:|
> > | uranium              |                0.70 | 0.09 |
> > | uranium and location |                0.49 | 0.11 |
> >
> > Table 6.1: [Estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) uranium [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), with its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) (SE), in two models with the floor of the measurement and a [random effect](../chapters/intro-multilevel-models.llms.md#def-random-effect) for the county.
>
> In [Table 6.1](#tbl-spatial-confounding), adding location changes the [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) from 0.70 to 0.49, and its [standard error](https://morrison-lab.github.io/sds/linear-regression-inference.html#def-standard-error) grows. These two fits can’t say why. The smooth term may stand for causes of radon other than uranium, or it may take over part of the pattern that uranium itself makes: the [correlation](https://morrison-lab.github.io/pds/covariance.html#def-correlation) between the counties’ uranium and the smooth term of [Example 6.1](#exm-location-smooth) is 0.81.
>
> The model with location also has the smaller [AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic), 2045.9 against 2053.8. Some broad pattern therefore remains after adjusting for uranium, although neither the comparison of neighbors in [Example 5.1](#exm-uranium-pattern) nor the [correlated](https://morrison-lab.github.io/pds/covariance.html#def-correlation) [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) in [Example 5.2](#exm-uranium-gls) showed it.

> **NOTE:**
>
> *Remark 6.1* (Decide what the smooth is for). A [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) that changes when location enters the model may show [confounding](../chapters/causal-inference.llms.md#def-confounding-obs) by location, which Rothman et al. [\[3, Ch. 30\]](#ref-me4) discuss for studies of regions. If the goal is to [predict](../chapters/Linear-models-overview.llms.md#def-predicted-value) radon, the smooth of location helps, because nearby counties are alike. If the goal is the effect of an exposure, the smooth can adjust for unmeasured causes with a spatial pattern. The smooth can also absorb part of the exposure’s own effect, if the exposure has the same pattern. Report the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) with and without the smooth, say which one answers the question, and give the reason.

# 7 Further reading

- Wood [\[2, Sec. 5.8\]](#ref-wood2017generalized) covers smooths for areas such as counties and for locations such as wells.
- Rothman et al. [\[3, Ch. 30\]](#ref-me4) cover studies that compare groups of people in different places, and the [bias](https://morrison-lab.github.io/sds/estimation.html#def-bias) of those studies.
- Bunn [\[14\]](#ref-bunn2026spatial) is a [free online textbook](https://spatial.andybunn.org/) with worked examples in R. It covers point patterns, [spatial autocorrelation](#def-spatial-autocorrelation), kriging, and spatial regression, mostly with environmental [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set).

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

Wikipedia contributors, “Covariance function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Covariance_function>

\[10\]

Wikipedia contributors, “Variogram — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Variogram>

\[11\]

J. Pinheiro, D. Bates, and R Core Team, *Nlme: Linear and nonlinear mixed effects models*. 2026. doi: [10.32614/CRAN.package.nlme](https://doi.org/10.32614/CRAN.package.nlme).

\[12\]

Wikipedia contributors, “Generalized least squares — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Generalized_least_squares>

\[13\]

Wikipedia contributors, “Radon — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Radon>

\[14\]

A. G. Bunn, *Spatial analysis for environmental data: An R-based introduction*. 2026. doi: [10.5281/zenodo.20651828](https://doi.org/10.5281/zenodo.20651828).

Back to top
