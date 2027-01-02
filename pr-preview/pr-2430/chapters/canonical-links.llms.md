# Canonical Links

Code

- [Show All Code](javascript:void(0))

- [Hide All Code](javascript:void(0))

- 

  ------------------------------------------------------------------------

- [View Source](javascript:void(0))

The link that each outcome distribution singles out

Published

Last modified: 2027-01-02: 9:38:31 (UTC)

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

The [link functions](../chapters/Intro-to-GLMs.llms.md#def-link-function) listed in the structure of a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) are not all on the same footing. For each outcome distribution, the form of its density singles out one link. To say which, we need the density’s *natural parameter*.

> **NOTE:**
>
> From the [Introduction to GLMs](../chapters/Intro-to-GLMs.llms.md) chapter:
>
> - the parts of a [generalized linear model](../chapters/Intro-to-GLMs.llms.md#def-glm): the [outcome distribution](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution), the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), and the [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function)

# 1 Exponential dispersion families

> **NOTE:**
>
> **Definition 1.1 (Exponential dispersion family)**
>
> A distribution belongs to the **exponential dispersion family** if its [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) (or [probability mass function](https://morrison-lab.github.io/pds/random-variables.html#def-pmf)) can be written as
>
> $$\mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}
> = {\operatorname{exp}\mathopen{}\left\{\frac{y\,\theta- b(\theta)}{\phi} + c(y, \phi)\right\}\mathclose{}}
> \tag{1.1}$$
>
> for some functions $b(\cdot)$ and $c(\cdot, \cdot)$ [\[1, Ch. 3\]](#ref-dobson4e), [\[2, Ch. 5\]](#ref-dunn2018generalized). The distributions that share one $b(\cdot)$ and one $c(\cdot, \cdot)$ make up one exponential dispersion family, such as the [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) family.

> **NOTE:**
>
> **Definition 1.2 (Natural parameter)**
>
> In an exponential dispersion family ([Definition 1.1](#def-exponential-dispersion-family)), the parameter $\theta$ is the **[natural parameter](https://morrison-lab.github.io/sds/exponential-families.html#def-natural-parameter)** [\[1, Ch. 3\]](#ref-dobson4e), [\[2, Ch. 5\]](#ref-dunn2018generalized), [\[3\]](#ref-wikipedia_natural_parameter).

> **NOTE:**
>
> **Definition 1.3 (Dispersion parameter)** In an exponential dispersion family ([Definition 1.1](#def-exponential-dispersion-family)), the parameter $\phi > 0$ is the **dispersion parameter** [\[1, Ch. 3\]](#ref-dobson4e), [\[2, Ch. 5\]](#ref-dunn2018generalized).

> **NOTE:**
>
> **Example 1.1 (Poisson and Bernoulli distributions in exponential dispersion form)**
>
> For a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) with mean $\mu$,
>
> $$\mathbb{f}\mathopen{}\left(y; \mu\right)\mathclose{}
> = \frac{\mu^y{\operatorname{exp}\mathopen{}\left\{-\mu\right\}\mathclose{}}}{y!}
> = {\operatorname{exp}\mathopen{}\left\{y{\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}} - \mu- {\operatorname{log}\mathopen{}\left\{y!\right\}\mathclose{}}\right\}\mathclose{}},
> \tag{1.2}$$
>
> so $\theta\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$, $b(\theta) \stackrel{\text{def}}{=}{\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}$, and the [dispersion parameter](#def-dispersion-parameter) is $\phi \stackrel{\text{def}}{=}1$. For a [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) outcome with success [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$,
>
> $$\mathbb{f}\mathopen{}\left(y; \pi\right)\mathclose{}
> = \pi^y(1 - \pi)^{1 - y}
> = {\operatorname{exp}\mathopen{}\left\{y{\operatorname{log}\mathopen{}\left\{\frac{\pi}{1 - \pi}\right\}\mathclose{}} + {\operatorname{log}\mathopen{}\left\{1 - \pi\right\}\mathclose{}}\right\}\mathclose{}},
> \tag{1.3}$$
>
> so $\theta\stackrel{\text{def}}{=}{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}$, $b(\theta) \stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}\right\}\mathclose{}}$, and $\phi \stackrel{\text{def}}{=}1$.
>
> The code evaluates each form at one outcome value, and compares the result with R’s built-in [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf).
>
> Show R code
>
> ``` downlit
> mu <- 3
> theta_pois <- log(mu)
> y_pois <- 2
> pois_exp_form <- exp(
>   y_pois * theta_pois - exp(theta_pois) - lgamma(y_pois + 1)
> )
> pois_check <- isTRUE(all.equal(pois_exp_form, dpois(y_pois, mu)))
>
> pi_bern <- 0.25
> theta_bern <- qlogis(pi_bern)
> y_bern <- 1
> bern_exp_form <- exp(y_bern * theta_bern - log1p(exp(theta_bern)))
> bern_check <- isTRUE(all.equal(bern_exp_form, dbinom(y_bern, 1, pi_bern)))
> ```
>
> - For the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with $\mu=$ 3, the [natural parameter](#def-natural-parameter) is $\theta= {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}} =$ 1.0986, and the exponential-family form gives $\mathbb{f}\mathopen{}\left(2\right)\mathclose{} =$ 0.224, which matches `dpois(2, 3)`: TRUE.
>
> - For the [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) with $\pi=$ 0.25, the natural parameter is $\theta= {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} =$ -1.0986, and the exponential-family form gives $\mathbb{f}\mathopen{}\left(1\right)\mathclose{} =$ 0.25, which matches `dbinom(1, 1, 0.25)`: TRUE.

> **NOTE:**
>
> **Example 1.2 (The Gaussian distribution in exponential dispersion form)**
>
> For a [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y\sim {\operatorname{N}\mathopen{}\left(\mu, \sigma^2\right)\mathclose{}}$:
>
> $$\begin{aligned}
> &\mathbb{f}\mathopen{}\left(y; \mu, \sigma^2\right)\mathclose{}
> \\
> &= \frac{1}{\sqrt{2\pi\sigma^2}} {\operatorname{exp}\mathopen{}\left\{-\frac{(y- \mu)^2}{2\sigma^2}\right\}\mathclose{}}
> \\ &\quad \text{(Gaussian density)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{-\frac{(y- \mu)^2}{2\sigma^2} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(write the constant as the exponential of its log)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{-\frac{y^2 - 2y\mu+ \mu^2}{2\sigma^2} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(expand the square)}
> \\ &= {\operatorname{exp}\mathopen{}\left\{\frac{y\mu- \mu^2/2}{\sigma^2} - \frac{y^2}{2\sigma^2} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\sigma^2\right\}\mathclose{}}\right\}\mathclose{}}
> \\ &\quad \text{(distribute the division over the sum, and simplify each term)}
> \end{aligned}
> \tag{1.4}$$
>
> Matching this last line to [Definition 1.1](#def-exponential-dispersion-family) gives $\theta\stackrel{\text{def}}{=}\mu$, $b(\theta) \stackrel{\text{def}}{=}\theta^2/2$, $\phi \stackrel{\text{def}}{=}\sigma^2$, and $c(y, \phi) \stackrel{\text{def}}{=}-\frac{y^2}{2\phi} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{2\pi\phi\right\}\mathclose{}}$.
>
> For instance, take a mean of 2, a [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of 4, and the outcome $y= 3$. The first term of the exponent is
>
> $$\begin{aligned}
> \frac{y\theta- b(\theta)}{\phi}
> &= \frac{3 \cdot 2 - 2^2/2}{4}
> && \text{(substitute } y= 3,\ \theta= 2,\ \phi = 4\text{)}
> \\ &= \frac{6 - 2}{4}
> && \text{(multiply and square)}
> \\ &= 1
> && \text{(subtract and divide)}
> \end{aligned}
> \tag{1.5}$$
>
> and the second term is $c(3, 4) = -\frac{9}{8} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{8\pi\right\}\mathclose{}}$, so the exponent is $-\frac{1}{8} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{8\pi\right\}\mathclose{}}$. The Gaussian density’s own exponent is also $-\frac{(3 - 2)^2}{8} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{8\pi\right\}\mathclose{}} = -\frac{1}{8} - \frac{1}{2}{\operatorname{log}\mathopen{}\left\{8\pi\right\}\mathclose{}}$, and both forms give $\mathbb{f}\mathopen{}\left(3\right)\mathclose{} \approx 0.1760$.

> **NOTE:**
>
> **Theorem 1.1 (Mean and variance in an exponential dispersion family)** Let $Y$ have the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) $\mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}$ of [Definition 1.1](#def-exponential-dispersion-family), and suppose that the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) of $Y$ does not depend on $\theta$ and that $b$ is twice differentiable. Then the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y$ is the first [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of $b$, and the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of $Y$ is the [dispersion parameter](#def-dispersion-parameter) times the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of $b$:
>
> $$\begin{aligned}
> {\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} &= b'(\theta)
> \\
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} &= \phi\, b''(\theta)
> \end{aligned}
> \tag{1.6}$$
>
> [\[1, Ch. 3\]](#ref-dobson4e), [\[2, Ch. 5\]](#ref-dunn2018generalized).

> **NOTE:**
>
> *Proof*. We write the proof with [integrals](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral). For a [probability mass function](https://morrison-lab.github.io/pds/random-variables.html#def-pmf), replace each integral with a [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation). Because the [support](https://morrison-lab.github.io/mds/indicator-functions.html#def-support) does not depend on $\theta$, we can differentiate under the integral sign.
>
> The [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) of the [density function](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) with respect to $\theta$ is
>
> $$\begin{aligned}
> \frac{\partial}{\partial \theta} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}
> &= \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}
> \frac{\partial}{\partial \theta}\mathopen{}\left[\frac{y\theta- b(\theta)}{\phi} + c(y, \phi)\right]\mathclose{}
> \\ &\quad \text{(chain rule for the exponential)}
> \\ &= \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{} \frac{y- b'(\theta)}{\phi}
> \\ &\quad \text{(differentiate term by term)}
> \end{aligned}
> \tag{1.7}$$
>
> Every density function [integrates](https://morrison-lab.github.io/mds/calculus-integration.html#def-riemann-integral) to 1, for every value of $\theta$, so differentiating that identity once gives the mean:
>
> $$\begin{aligned}
> 0 &= \frac{\partial}{\partial \theta} \int_{y\in \mathcal{R}(Y)} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}\, dy
> && \text{(derivative of the constant 1)}
> \\ &= \int_{y\in \mathcal{R}(Y)} \frac{\partial}{\partial \theta} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}\, dy
> && \text{(differentiate under the integral)}
> \\ &= \int_{y\in \mathcal{R}(Y)} \frac{y- b'(\theta)}{\phi} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}\, dy
> && \text{(derivative of the density function)}
> \\ &= \frac{{\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} - b'(\theta)}{\phi}
> && \text{(definition of expectation)}
> \end{aligned}
> \tag{1.8}$$
>
> The last step also uses the fact that the density function integrates to 1. Multiply both sides by $\phi > 0$ and rearrange:
>
> $${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = b'(\theta)
> \tag{1.9}$$
>
> Differentiating the same identity a second time gives the variance:
>
> $$\begin{aligned}
> 0 &= \frac{\partial}{\partial \theta} \int_{y\in \mathcal{R}(Y)} \frac{y- b'(\theta)}{\phi} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}\, dy
> \\ &\quad \text{(derivative of 0)}
> \\ &= \int_{y\in \mathcal{R}(Y)} \mathopen{}\left[-\frac{b''(\theta)}{\phi} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}
> + \frac{y- b'(\theta)}{\phi} \frac{\partial}{\partial \theta} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}\right]\mathclose{}\, dy
> \\ &\quad \text{(product rule)}
> \\ &= \int_{y\in \mathcal{R}(Y)} \mathopen{}\left[-\frac{b''(\theta)}{\phi}
> + \frac{{\mathopen{}\left(y - b'(\theta)\right)\mathclose{}}^2}{\phi^2}\right]\mathclose{} \mathbb{f}\mathopen{}\left(y; \theta, \phi\right)\mathclose{}\, dy
> \\ &\quad \text{(derivative of } \mathbb{f}\text{)}
> \\ &= -\frac{b''(\theta)}{\phi} + \frac{{\mathbb{E}\mathopen{}\left[{\mathopen{}\left(Y - b'(\theta)\right)\mathclose{}}^2\right]\mathclose{}}}{\phi^2}
> \\ &\quad \text{(def. of expectation)}
> \\ &= -\frac{b''(\theta)}{\phi} + \frac{{\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}}{\phi^2}
> \\ &\quad \text{(def. of variance)}
> \end{aligned}
> \tag{1.10}$$
>
> The last step holds because $b'(\theta)$ is the mean of $Y$. Multiply both sides by $\phi^2$ and rearrange:
>
> $${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} = \phi\, b''(\theta)
> \tag{1.11}$$

> **NOTE:**
>
> **Example 1.3 (Means and variances of the Gaussian, Poisson, and Bernoulli distributions)**
>
> We apply [Theorem 1.1](#thm-edf-mean-variance) to the [distributions](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) in [Example 1.1](#exm-edf-poisson-bernoulli) and [Example 1.2](#exm-edf-gaussian).
>
> For the [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), $b(\theta) = \theta^2/2$ and $\phi = \sigma^2$, so:
>
> $$\begin{aligned}
> b'(\theta) &= \theta
> && \text{(power rule)}
> \\ b''(\theta) &= 1
> && \text{(power rule)}
> \end{aligned}
> \tag{1.12}$$
>
> With $\mu= 2$ and $\sigma^2= 4$, the [natural parameter](#def-natural-parameter) is $\theta= 2$. Then the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is $b'(2) = 2$ and the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is $4 \cdot 1 = 4$.
>
> For the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), $b(\theta) = {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}$ and $\phi = 1$, so:
>
> $$\begin{aligned}
> b'(\theta) &= {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}
> && \text{(derivative of the exponential)}
> \\ b''(\theta) &= {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}
> && \text{(derivative of the exponential)}
> \end{aligned}
> \tag{1.13}$$
>
> With $\mu= 3$, the natural parameter is $\theta= {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}$. Then the mean is ${\operatorname{exp}\mathopen{}\left\{{\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}}\right\}\mathclose{}} = 3$ and the variance is $1 \cdot 3 = 3$.
>
> For the [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli), $b(\theta) = {\operatorname{log}\mathopen{}\left\{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}\right\}\mathclose{}}$ and $\phi = 1$, so:
>
> $$\begin{aligned}
> b'(\theta)
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}
> && \text{(chain rule for the logarithm)}
> \\ &= {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}}
> && \text{(first expression for expit)}
> \end{aligned}
> \tag{1.14}$$
>
> The [quotient rule](https://morrison-lab.github.io/mds/calculus-derivatives.html#thm-quotient-rule) then gives the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative):
>
> $$\begin{aligned}
> b''(\theta)
> &= \frac{{\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}} \mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{} - {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}} {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}{{\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{}}^{2}}
> && \text{(quotient rule)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}} + {\operatorname{exp}\mathopen{}\left\{2\theta\right\}\mathclose{}} - {\operatorname{exp}\mathopen{}\left\{2\theta\right\}\mathclose{}}}{{\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{}}^{2}}
> && \text{(distribute)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}{{\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{}}^{2}}
> && \text{(} {\operatorname{exp}\mathopen{}\left\{2\theta\right\}\mathclose{}} - {\operatorname{exp}\mathopen{}\left\{2\theta\right\}\mathclose{}} = 0 \text{)}
> \\ &= \frac{{\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}} \cdot \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}
> && \text{(split into two fractions)}
> \\ &= {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}} \cdot \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}
> && \text{(expression for expit)}
> \\ &= {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}} \mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(complement of expit)}
> \end{aligned}
> \tag{1.15}$$
>
> The last step holds because $1 - {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}} = \frac{1}{1 + {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}}$.
>
> With $\pi= 0.25$, the natural parameter is $\theta= {\operatorname{logit}\mathopen{}\left\{0.25\right\}\mathclose{}}$, so ${\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}} = 0.25$. Then the mean is 0.25 and the variance is $0.25 \cdot 0.75 = 0.1875$.
>
> Each result matches the familiar mean and variance of that distribution.

> **NOTE:**
>
> **Definition 1.4 (Variance function)** Let a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) in the [exponential dispersion family](#def-exponential-dispersion-family) have [natural parameter](#def-natural-parameter) $\theta$ and [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu= b'(\theta)$. The **variance function** of the family is the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) of $b$, written as a function of the mean $\mu$ [\[2, p. 216\]](#ref-dunn2018generalized), [\[4\]](#ref-wikipedia_variance_function). It is [denoted](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) $V$:
>
> $$V(\mu) \stackrel{\text{def}}{=}b''(\theta)
> \tag{1.16}$$

> **NOTE:**
>
> **Example 1.4 (Variance functions of three families)** [Example 1.3](#exm-edf-mean-variance) gives $b''(\theta)$ for three families. Rewriting each one in terms of the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu= b'(\theta)$ gives the family’s [variance function](#def-variance-function), as in [Table 1.1](#tbl-variance-function).
>
> > **NOTE:**
> >
> > | Family | $b''(\theta)$ | $V(\mu)$ | $\mu$ | Value of $V(\mu)$ |
> > |:---|:---|:---|---:|---:|
> > | [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal) | $1$ | $1$ | 2 | 1 |
> > | [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) | ${\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}$ | $\mu$ | 3 | 3 |
> > | Poisson | ${\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}$ | $\mu$ | 10 | 10 |
> > | [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) | ${\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}} {\mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{}}$ | $\mu(1 - \mu)$ | 0.25 | 0.1875 |
> > | Bernoulli | ${\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}} {\mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}}\right)\mathclose{}}$ | $\mu(1 - \mu)$ | 0.5 | 0.25 |
> >
> > Table 1.1: [Variance functions](#def-variance-function) of three families, each with its value at one or two [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation).
>
> [Figure 1.1](#fig-variance-functions) draws all three. The Gaussian variance function is constant, so the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) does not depend on the mean. The Poisson variance function grows with the mean. The [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) variance function is largest when the mean is one half, and it shrinks toward zero as the mean approaches zero or one.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > library(ggplot2)
> > grid_length <- 201
> > variance_functions <- dplyr::bind_rows(
> >   Gaussian = tibble::tibble(
> >     mu = seq(-3, 3, length.out = grid_length),
> >     v = 1
> >   ),
> >   Poisson = tibble::tibble(
> >     mu = seq(0, 10, length.out = grid_length),
> >     v = mu
> >   ),
> >   Bernoulli = tibble::tibble(
> >     mu = seq(0, 1, length.out = grid_length),
> >     v = mu * (1 - mu)
> >   ),
> >   .id = "family"
> > ) |>
> >   dplyr::mutate(family = forcats::fct_inorder(family))
> >
> > x_label <- expression("Mean " * mu)
> > y_label <- expression("Variance function " * V(mu))
> >
> > variance_functions |>
> >   ggplot(aes(x = mu, y = v)) +
> >   geom_line() +
> >   facet_wrap(vars(family), scales = "free") +
> >   expand_limits(y = 0) +
> >   labs(x = x_label, y = y_label)
> > ```
> >
> > [![Three panels, one per family, each with the variance function on the vertical axis and the mean on the horizontal axis. The Gaussian panel is a flat line at 1 for means from -3 to 3. The Poisson panel is a straight line from (0, 0) to (10, 10). The Bernoulli panel is an arch over means from 0 to 1, with its peak of 0.25 at a mean of 0.5.](canonical-links_files/figure-html/variance-functions-plot-1.png)](canonical-links_files/figure-html/variance-functions-plot-1.png "Figure 1.1: Variance functions of the Gaussian, Poisson, and Bernoulli families. Each panel has its own axes.")
> >
> > Figure 1.1: [Variance functions](#def-variance-function) of the [Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-normal), [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson), and [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) families. Each panel has its own axes.

> **NOTE:**
>
> **Proposition 1.1 (The variance is the dispersion parameter times the variance function)** If the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of $Y$ satisfies the conditions of [Theorem 1.1](#thm-edf-mean-variance), then its [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) ${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}$ is the [dispersion parameter](#def-dispersion-parameter) $\phi$ times the [variance function](#def-variance-function) $V$ at the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ [\[2, p. 216\]](#ref-dunn2018generalized):
>
> $${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} = \phi \, V(\mu)
> \tag{1.17}$$

> **NOTE:**
>
> *Proof*. Start from the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) in [Theorem 1.1](#thm-edf-mean-variance), then apply [Definition 1.4](#def-variance-function):
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}
> &= \phi \, b''(\theta)
> && \text{(variance in the family)}
> \\
> &= \phi \, V(\mu)
> && \text{(definition of the variance function)}
> \end{aligned}
> \tag{1.18}$$

> **NOTE:**
>
> **Example 1.5 (Variance of a gamma outcome with mean 3)**
>
> Let $Y$ have a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu= 3$ and shape 2. Its [dispersion parameter](#def-dispersion-parameter) is one divided by its shape, $\phi = 1/2$. The [variance function](#def-variance-function) of the [gamma](https://morrison-lab.github.io/pds/distributions.html#def-gamma) family is $V(\mu) = \mu^2$ [\[2, p. 221\]](#ref-dunn2018generalized). According to [Proposition 1.1](#prp-edf-variance-function), the [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) is:
>
> $$\begin{aligned}
> {\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}
> &= \phi \, V(\mu)
> && \text{(dispersion times variance function)}
> \\
> &= \frac{1}{2} \cdot 3^2
> && \text{(substitute)}
> \\
> &= 4.5
> && \text{(multiply)}
> \end{aligned}
> \tag{1.19}$$
>
> A gamma variance is also the squared mean divided by the shape. That [expression](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-expression) gives the same value, $3^2/2 = 4.5$.

# 2 Canonical links

> **NOTE:**
>
> **Definition 2.1 (Canonical link)**
>
> In an exponential dispersion family ([Definition 1.1](#def-exponential-dispersion-family)), the **[canonical link](https://morrison-lab.github.io/sds/exponential-families.html#def-canonical-link)** is the [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) $g(\cdot)$ that sets the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) equal to the [natural parameter](#def-natural-parameter) [\[1, Ch. 3\]](#ref-dobson4e), [\[2, Ch. 5\]](#ref-dunn2018generalized), [\[5\]](#ref-wiktionary_canonical), [\[6\]](#ref-wiktionary_link):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} \stackrel{\text{def}}{=}\theta \tag{2.1}$$

> **NOTE:**
>
> **Theorem 2.1 (The canonical link is the inverse of the first derivative of** $b$) Suppose that an [exponential dispersion family](#def-exponential-dispersion-family) satisfies the conditions of [Theorem 1.1](#thm-edf-mean-variance), and that the [second derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-second-derivative) $b''(\theta)$ is positive for every $\theta$. Then the [canonical link](#def-canonical-link) is the [inverse](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) of the first [derivative of](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $b$:
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = {\mathopen{}\left(b'\right)\mathclose{}}^{-1}\mathopen{}\left(\mu\right)\mathclose{}
> \tag{2.2}$$

> **NOTE:**
>
> *Proof*. Because $b''(\theta) > 0$ for every $\theta$, the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $b'$ is strictly increasing, so it has an [inverse](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) ${\mathopen{}\left(b'\right)\mathclose{}}^{-1}$ on its range. Start from the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in [Theorem 1.1](#thm-edf-mean-variance):
>
> $$\begin{aligned}
> \mu&= b'(\theta)
> && \text{(mean of an exponential dispersion family)}
> \\ {\mathopen{}\left(b'\right)\mathclose{}}^{-1}\mathopen{}\left(\mu\right)\mathclose{} &= \theta
> && \text{(apply } {\mathopen{}\left(b'\right)\mathclose{}}^{-1} \text{ to both sides)}
> \\ &= {g\mathopen{}\left(\mu\right)\mathclose{}}
> && \text{(definition of the canonical link)}
> \end{aligned}
> \tag{2.3}$$

> **NOTE:**
>
> **Example 2.1 (Canonical links of the Gaussian, Poisson, and Bernoulli distributions)**
>
> We apply [Theorem 2.1](#thm-canonical-link-inverse), using the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) $b'(\theta)$ from [Example 1.3](#exm-edf-mean-variance). In each family we solve $\mu= b'(\theta)$ for $\theta$.
>
> For the [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal), [Equation 1.12](#eq-edf-gaussian-derivs) says that $\mu= \theta$, so the [canonical link](#def-canonical-link) is the [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = \mu
> \tag{2.4}$$
>
> For the [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson), [Equation 1.13](#eq-edf-poisson-derivs) says that $\mu= {\operatorname{exp}\mathopen{}\left\{\theta\right\}\mathclose{}}$. Taking the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of both sides shows that the canonical link is the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}
> \tag{2.5}$$
>
> At $\mu= 3$, ${g\mathopen{}\left(3\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{3\right\}\mathclose{}} \approx 1.0986$.
>
> For the [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli), [Equation 1.14](#eq-edf-bernoulli-derivs) says that $\mu= {\operatorname{expit}\mathopen{}\left\{\theta\right\}\mathclose{}}$. [Example 16 in Exponential Families (Statistics for Data Science)](https://morrison-lab.github.io/sds/exponential-families.html#exm-canonical-links) solves this equation one step at a time:
>
> $$\theta= {\operatorname{log}\mathopen{}\left\{\frac{\mu}{1 - \mu}\right\}\mathclose{}}
> \tag{2.6}$$
>
> So the canonical link is the [logit link](../chapters/binary-outcome-associations.llms.md#def-logit-fn):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = {\operatorname{logit}\mathopen{}\left\{\mu\right\}\mathclose{}}
> \tag{2.7}$$
>
> At $\mu= 0.25$ the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) are $0.25 / 0.75 = 1/3$, so ${g\mathopen{}\left(0.25\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{1/3\right\}\mathclose{}} \approx -1.0986$.

> **NOTE:**
>
> **Example 2.2 (The probit link is not canonical (counterexample))**
>
> The probit [link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is the [inverse](https://morrison-lab.github.io/mcs/chapters/functions.html#def-inverse-function) of the [standard Gaussian](https://morrison-lab.github.io/pds/random-variables.html#def-std-normal) [cumulative distribution function](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) $\Phi$:
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = {\mathopen{}\left(\Phi\right)\mathclose{}}^{-1}\mathopen{}\left(\mu\right)\mathclose{}
> \tag{2.8}$$
>
> This link is valid for a [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome), because it is strictly increasing for means between 0 and 1. It is not the [canonical link](#def-canonical-link), because it does not give the [natural parameter](#def-natural-parameter):
>
> Show R code
>
> ``` downlit
> mu <- 0.25
> probit_value <- qnorm(mu)
> natural_parameter <- qlogis(mu)
> tibble::tibble(mu, probit_value, natural_parameter)
> ```
>
> At $\mu=$ 0.25, the probit link gives -0.6745, and the natural parameter ${\operatorname{logit}\mathopen{}\left\{\mu\right\}\mathclose{}}$ from [Example 2.1](#exm-canonical-links-by-family) is -1.0986.

> **NOTE:**
>
> *Remark 2.1* (The second derivative of $b$ is positive whenever the variance is). The condition $b''(\theta) > 0$ in [Theorem 2.1](#thm-canonical-link-inverse) holds for any [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) whose [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\phi\, b''(\theta)$ is positive, that is, any distribution that is not concentrated at a single value.

# 3 The score function under a canonical link

> **NOTE:**
>
> **Theorem 3.1 (Score function of a GLM with a canonical link)** Consider a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) for [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt) [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y_1, \ldots, Y_{n}$ with [covariate vectors](https://morrison-lab.github.io/sds/correlation-regression.html#def-slr-covariate-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_1, \ldots, \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{n}$, whose outcome distribution is an exponential dispersion family ([Definition 1.1](#def-exponential-dispersion-family)) satisfying the conditions of [Theorem 1.1](#thm-edf-mean-variance), with [natural parameters](#def-natural-parameter) $\theta_i$ and a common [dispersion parameter](#def-dispersion-parameter) $\phi$, and whose link is the canonical link ([Definition 2.1](#def-canonical-link)). Let $\mu_i \stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[Y_i | \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right]\mathclose{}}$. Then the [score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) for the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of the $p^{*}$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) is
>
> $$\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> = \frac{1}{\phi} \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{p^{*}\times 1} \underbrace{(y_{i}- \mu_i)}_{1 \times 1}
> \tag{3.1}$$
>
> [\[1, Ch. 4\]](#ref-dobson4e), [\[2, Ch. 6\]](#ref-dunn2018generalized).

> **NOTE:**
>
> *Proof*. With the [canonical link](#def-canonical-link), the [natural parameter](#def-natural-parameter) of observation $i$ is its [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor):
>
> $$\begin{aligned}
> \theta_i &= {g\mathopen{}\left(\mu_i\right)\mathclose{}}
> && \text{(definition of the canonical link)}
> \\ &= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i)
> && \text{(definition of the link function)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
> && \text{(definition of the linear predictor)}
> \end{aligned}
> \tag{3.2}$$
>
> Let $\ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})$ be the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of observation $i$, which is the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [density](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) in [Equation 1.1](#eq-edf-density):
>
> $$\begin{aligned}
> \ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mathbb{f}\mathopen{}\left(y_{i}; \theta_i, \phi\right)\mathclose{}\right\}\mathclose{}}
> \\ &= \frac{y_{i}\theta_i - b(\theta_i)}{\phi} + c(y_{i}, \phi)
> && \text{(logarithm of an exponential)}
> \end{aligned}
> \tag{3.3}$$
>
> [Theorem 1.1](#thm-edf-mean-variance) shows that the mean $\mu_i$ is $b'(\theta_i)$.
>
> With respect to $\theta_i$, the [derivative](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative) is:
>
> $$\begin{aligned}
> \frac{\partial \ell_i}{\partial \theta_i}
> &= \frac{y_{i}- b'(\theta_i)}{\phi}
> && \text{(differentiate term by term)}
> \\ &= \frac{y_{i}- \mu_i}{\phi}
> && \text{(the mean is } b'(\theta_i)\text{)}
> \end{aligned}
> \tag{3.4}$$
>
> The [derivative of](https://morrison-lab.github.io/vcods/vector-calculus-gradients.html#def-vector-derivative) the natural parameter $\theta_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ with respect to $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ is the [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{p^{*}\times 1}$ ([derivative of a linear combination](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-deriv-lincom)). So, by the [chain rule](https://morrison-lab.github.io/vcods/vector-calculus-derivative-rules.html#thm-chain-vec):
>
> $$\begin{aligned}
> \underbrace{\frac{\partial \ell_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{p^{*}\times 1}
> &= \underbrace{\frac{\partial \theta_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}_{p^{*}\times 1} \underbrace{\frac{\partial \ell_i}{\partial \theta_i}}_{1 \times 1}
> && \text{(chain rule)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \frac{y_{i}- \mu_i}{\phi}
> && \text{(substitute both derivatives)}
> \end{aligned}
> \tag{3.5}$$
>
> The outcomes are [independent](https://morrison-lab.github.io/pds/independence.html#def-indpt), so the log-likelihood is the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) over the observations:
>
> $$\ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) = \sum_{i=1}^n\ell_i(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> \tag{3.6}$$
>
> Its derivative is the score:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
> &= \sum_{i=1}^n\frac{\partial \ell_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> && \text{(derivative of a sum)}
> \\ &= \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \frac{y_{i}- \mu_i}{\phi}
> && \text{(substitute each term)}
> \\ &= \frac{1}{\phi} \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i (y_{i}- \mu_i)
> && \text{(factor out } 1/\phi\text{)}
> \end{aligned}
> \tag{3.7}$$

> **NOTE:**
>
> **Example 3.1 (Score of a logistic model)** [Logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) uses the [canonical link](#def-canonical-link) for a [Bernoulli](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) ([Example 2.1](#exm-canonical-links-by-family)), with $\phi = 1$, so [Equation 3.1](#eq-canonical-score) applies. Take three hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i = {(1, x_{i})}^{\top}$, and evaluate the [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(0, 1)}^{\top}$. There the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of $Y_i$ is $\mu_i = {\operatorname{expit}\mathopen{}\left\{x_{i}\right\}\mathclose{}}$. [Table 3.1](#tbl-canonical-score) lists the numbers, and [Figure 3.1](#fig-canonical-score) draws them.
>
> > **NOTE:**
> >
> > | $i$ | $x_{i}$ | $y_{i}$ | $\mu_i$ | $y_{i}- \mu_i$ |
> > |:---:|:-------:|:-------:|:-------:|:--------------:|
> > |  1  |    0    |    0    | 0.5000  |    -0.5000     |
> > |  2  |    1    |    1    | 0.7311  |     0.2689     |
> > |  3  |    2    |    1    | 0.8808  |     0.1192     |
> >
> > Table 3.1: Three hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with their [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in a [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(0, 1)}^{\top}$.
>
> > **NOTE:**
> >
> > Show R code
> >
> > ``` downlit
> > score_example <- tibble::tribble(
> >   ~x, ~y,
> >   0, 0,
> >   1, 1,
> >   2, 1
> > ) |>
> >   dplyr::mutate(mean = plogis(x))
> > ggplot2::ggplot(score_example) +
> >   ggplot2::aes(x = x, y = y) +
> >   ggplot2::geom_function(fun = plogis) +
> >   ggplot2::geom_segment(
> >     ggplot2::aes(xend = x, yend = mean),
> >     linetype = "dashed"
> >   ) +
> >   ggplot2::geom_point(size = 3) +
> >   ggplot2::xlim(-1, 3) +
> >   ggplot2::labs(x = "Covariate x", y = "Outcome y, or its mean")
> > ```
> >
> > [![Three dots and an S-shaped curve that rises from left to right. The first dot is half a unit below the curve. The other two dots are above the curve, and the last one is closest to it.](canonical-links_files/figure-html/canonical-score-plot-1.png)](canonical-links_files/figure-html/canonical-score-plot-1.png "Figure 3.1: The three hypothetical observations (dots) and the mean of a logistic model with \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(0, 1)}^{\top} (curve).  Each dashed line is one y_{i}- \mu_i.")
> >
> > Figure 3.1: The three hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) (dots) and the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) of a [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) with $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(0, 1)}^{\top}$ (curve). Each dashed line is one $y_{i}- \mu_i$.
>
> The terms $y_{i}- \mu_i$ are summed twice: once unweighted, and once weighted by $x_{i}$:
>
> $$\begin{aligned}
> \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}\mathopen{}\left({(0, 1)}^{\top}\right)\mathclose{}
> &= \sum_{i=1}^{3} \begin{pmatrix} 1 \\ x_{i}\end{pmatrix} (y_{i}- \mu_i)
> \\ &\quad \text{(canonical-link score)}
> \\ &= \begin{pmatrix} -0.5000 + 0.2689 + 0.1192 \\ 0 \cdot (-0.5000) + 1 \cdot 0.2689 + 2 \cdot 0.1192 \end{pmatrix}
> \\ &\quad \text{(substitute)}
> \\ &= \begin{pmatrix} -0.5000 + 0.2689 + 0.1192 \\ 0 + 0.2689 + 0.2384 \end{pmatrix}
> \\ &\quad \text{(multiply)}
> \\ &= \begin{pmatrix} -0.1119 \\ 0.5073 \end{pmatrix}
> \\ &\quad \text{(add)}
> \end{aligned}
> \tag{3.8}$$
>
> The second entry is positive, so a slightly larger $\beta_1$ would give a larger [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik).

The [logistic regression chapter](../chapters/fitting-logistic-regression-models.llms.md) derives this score directly from the Bernoulli likelihood, and the [Poisson score exercise](../chapters/count-regression.llms.md#exr-prac-glm-score) gives the same form for the log link.

> **NOTE:**
>
> **Example 3.2 (Score of a Poisson model with the identity link (counterexample))**
>
> With a non-canonical [link](../chapters/Intro-to-GLMs.llms.md#def-link-function), [Equation 3.1](#eq-canonical-score) need not hold. Take a [Poisson](https://morrison-lab.github.io/pds/distributions.html#def-poisson) [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) with the [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function), so $\mu_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. The [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of a single [observation](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) is $\ell_i = y_{i}{\operatorname{log}\mathopen{}\left\{\mu_i\right\}\mathclose{}} - \mu_i - {\operatorname{log}\mathopen{}\left\{{{y_{i}}!}\right\}\mathclose{}}$, so:
>
> $$\begin{aligned}
> \frac{\partial \ell_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}
> &= \frac{\partial \mu_i}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}} \cdot \frac{\partial \ell_i}{\partial \mu_i}
> && \text{(chain rule)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \mathopen{}\left(\frac{y_{i}}{\mu_i} - 1\right)\mathclose{}
> && \text{(differentiate each factor)}
> \\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \frac{y_{i}- \mu_i}{\mu_i}
> && \text{(common denominator)}
> \end{aligned}
> \tag{3.9}$$
>
> Each $y_{i}- \mu_i$ is divided by $\mu_i$. [Table 3.2](#tbl-noncanonical-score) has two hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation) and their [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(1, 1)}^{\top}$.
>
> > **NOTE:**
> >
> > | $i$ | ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$ | $y_{i}$ | $\mu_i$ | $y_{i}- \mu_i$ |
> > |:--:|:--:|:--:|:--:|:--:|
> > | 1 | $(1, 0)$ | 2 | 1 | 1 |
> > | 2 | $(1, 1)$ | 1 | 2 | -1 |
> >
> > Table 3.2: Two hypothetical [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation), with their [means](https://morrison-lab.github.io/pds/expectation.html#def-expectation) in a [Poisson model](../chapters/count-regression.llms.md#def-poisson-reg) with the [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function) whose [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) are both one.
>
> The correct [score](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score) is ${(1, 0)}^{\top} \cdot \frac{1}{1} + {(1, 1)}^{\top} \cdot \frac{-1}{2} = {(0.5, -0.5)}^{\top}$, whereas [Equation 3.1](#eq-canonical-score) would give ${(1, 0)}^{\top} \cdot 1 + {(1, 1)}^{\top} \cdot (-1) = {(0, -1)}^{\top}$.

# 4 Residuals under a canonical link

> **NOTE:**
>
> **Corollary 4.1 (With a canonical link and an intercept term, the residuals add up to zero)** Fit a [GLM](../chapters/Intro-to-GLMs.llms.md#def-glm) that satisfies the conditions of [Theorem 3.1](#thm-canonical-score), and suppose that the [maximum likelihood estimate](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ solves the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation). Let $\hat{\mu}_i$ be the [fitted mean](../chapters/Linear-models-overview.llms.md#def-fitted-value) of $Y_i$, and let $x_{ij}$ be entry $j$ of $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i$. Then every [covariate](../chapters/Intro-to-GLMs.llms.md#def-predictors) is [orthogonal](https://morrison-lab.github.io/lads/linear-algebra-orthogonality.html#def-orthogonal-vectors) to the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) $y_i - \hat{\mu}_i$:
>
> $$\sum_{i=1}^nx_{ij} (y_i - \hat{\mu}_i) = 0
> \tag{4.1}$$
>
> If the model also has an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), then the residuals add up to zero: the [sum](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) of the [outcomes](../chapters/Intro-to-GLMs.llms.md#def-outcome) equals the sum of the fitted means.
>
> $$\sum_{i=1}^ny_i = \sum_{i=1}^n\hat{\mu}_i
> \tag{4.2}$$

> **NOTE:**
>
> *Proof*. Set the score in [Equation 3.1](#eq-canonical-score) to zero at $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$:
>
> $$\begin{aligned}
> \frac{1}{\phi} \sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{p^{*}\times 1} \underbrace{(y_i - \hat{\mu}_i)}_{1 \times 1}
> &= \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}}_{p^{*}\times 1}
> && \text{(score equation)}
> \\ \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i (y_i - \hat{\mu}_i)
> &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{0}}\vphantom{0}}
> && \text{(multiply by } \phi\text{)}
> \end{aligned}
> \tag{4.3}$$
>
> Entry $j$ of [Equation 4.3](#eq-canonical-score-zero) is [Equation 4.1](#eq-canonical-resid-orthogonal). An [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) has $x_{i0} = 1$ for every $i$, so entry $j = 0$ gives:
>
> $$\begin{aligned}
> \sum_{i=1}^n1 \cdot (y_i - \hat{\mu}_i) &= 0
> && \text{(substitute } x_{i0} = 1\text{)}
> \\ \sum_{i=1}^n(y_i - \hat{\mu}_i) &= 0
> && \text{(multiply by 1)}
> \\ \sum_{i=1}^ny_i - \sum_{i=1}^n\hat{\mu}_i &= 0
> && \text{(split the sum)}
> \\ \sum_{i=1}^ny_i &= \sum_{i=1}^n\hat{\mu}_i
> && \text{(add } \textstyle\sum_{i=1}^n\hat{\mu}_i\text{)}
> \end{aligned}
> \tag{4.4}$$

> **NOTE:**
>
> **Example 4.1 (Expected and observed deaths in the logistic beetle model)**
>
> The [logistic model](../chapters/logistic-regression.llms.md#def-logistic-regression) for the [beetles](../chapters/Intro-to-GLMs.llms.md#fig-beetles4b) has an [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). The [logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn) is the [canonical link](#def-canonical-link) for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) ([Example 2.1](#exm-canonical-links-by-family)). We refit the model to the individual beetles, so that each [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) is for one beetle:
>
> Show R code
>
> ``` downlit
> beetles_logit <- glm(outcome ~ dose, family = binomial, data = beetles_long)
> c(
>   observed = sum(beetles_long$outcome),
>   fitted = sum(fitted(beetles_logit))
> )
> #> observed   fitted 
> #>      291      291
> ```
>
> The model expects 291 deaths, the same as the number of beetles that died.

> **NOTE:**
>
> **Example 4.2 (With another link, the residuals need not add up to zero (counterexample))**
>
> The probit [link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is not canonical for a [binary outcome](https://morrison-lab.github.io/sds/data.html#def-binary-var) ([Example 2.1](#exm-canonical-links-by-family)), so [Corollary 4.1](#cor-canonical-resid-sum) does not apply to a probit model:
>
> Show R code
>
> ``` downlit
> beetles_probit <- update(beetles_logit, family = binomial(link = "probit"))
> c(
>   observed = sum(beetles_long$outcome),
>   fitted = sum(fitted(beetles_probit))
> )
> #> observed   fitted 
> #>  291.000  293.204
> ```
>
> The model expects 293.2 deaths, but 291 beetles died.

> **NOTE:**
>
> *Remark 4.1* (The same result in later chapters). Two later chapters prove this result for one kind of model each: [linear regression](../chapters/linear-model-diagnostics.llms.md#thm-ols-resid-orthogonal) and [Poisson regression](../chapters/count-regression.llms.md#thm-pois-fitted-totals). Each of them also has an example in which the model has no [intercept term](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) and the [residuals](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) do not add up to zero.

# Exercises

> **NOTE:**
>
> **Exercise 4.1 (Canonical link of the Poisson distribution)** (adapted from Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 3, and Dunn and Smyth [\[2\]](#ref-dunn2018generalized), Chapter 5)
>
> The [canonical link](#def-canonical-link) of a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) in the [exponential dispersion family](#def-exponential-dispersion-family) is the [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) $g$ for which ${g\mathopen{}\left(\mu\right)\mathclose{}} = \theta$, where $\theta$ is the [natural parameter](#def-natural-parameter) (see [Canonical links](#sec-canonical-link)).
>
> Let the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ have a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$, $Y\sim \operatorname{Pois}(\mu)$.
>
> Find the canonical link.

> **NOTE:**
>
> *Solution 4.1*. In the [exponential dispersion form of the Poisson distribution](#eq-edf-poisson-form), the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y$ is multiplied by ${\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}$. That factor is the [natural parameter](#def-natural-parameter), so the [canonical link](#def-canonical-link) is the [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}
> \tag{4.5}$$

> **NOTE:**
>
> **Exercise 4.2 (Variance function of the Poisson distribution)** (adapted from Dobson and Barnett [\[1\]](#ref-dobson4e), Chapter 3, and Dunn and Smyth [\[2\]](#ref-dunn2018generalized), Chapter 5)
>
> The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) in the [exponential dispersion family](#def-exponential-dispersion-family) has the form ${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} = \phi\, V(\mu)$. In this product, $V$ is the [variance function](#def-variance-function) and $\phi$ is the [dispersion parameter](#def-dispersion-parameter).
>
> Consider $Y\sim \operatorname{Pois}(\mu)$.
>
> Find the variance function.

> **NOTE:**
>
> *Solution 4.2* (The Poisson variance function is the mean). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [Poisson distribution](https://morrison-lab.github.io/pds/distributions.html#def-poisson) equals its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$, and its [dispersion parameter](#def-dispersion-parameter) is $\phi = 1$. The variance is $\phi$ times the variance function. So dividing the variance by $\phi$ gives the [variance function](#def-variance-function):
>
> $$\begin{aligned}
> V(\mu)
> &= \frac{{\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}}{\phi}
> && \text{(divide by } \phi \text{)}
> \\
> &= \frac{\mu}{1}
> && \text{(substitute)}
> \\
> &= \mu
> && \text{(divide by 1)}
> \end{aligned}
> \tag{4.6}$$
>
> A [sample](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-sample) of [counts](https://morrison-lab.github.io/sds/data.html#def-count) shows [overdispersion](../chapters/overdispersion-excess-zeros.llms.md#def-overdispersion) when its variance exceeds its mean by more than chance explains.

> **NOTE:**
>
> **Exercise 4.3 (Canonical link of the Bernoulli distribution)** Let the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ have a [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) with [event probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$, $Y\sim \operatorname{Bernoulli}(\pi)$.
>
> Find the [canonical link](#def-canonical-link), as in [Exercise 4.1](#exr-prac-canonical-link).

> **NOTE:**
>
> *Solution 4.3*. In the [exponential dispersion form of the Bernoulli distribution](#eq-edf-bernoulli-form), the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y$ is multiplied by the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of $\pi/ (1 - \pi)$. That logarithm is the [natural parameter](#def-natural-parameter), so the [canonical link](#def-canonical-link) is the [logit link](../chapters/Intro-to-GLMs.llms.md#def-link-function):
>
> $${g\mathopen{}\left(\pi\right)\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}}
> \tag{4.7}$$

> **NOTE:**
>
> **Exercise 4.4 (Variance function of the Bernoulli distribution)** Consider $Y\sim \operatorname{Bernoulli}(\pi)$.
>
> Find the [variance function](#def-variance-function), as in [Exercise 4.2](#exr-prac-variance-function-poisson).

> **NOTE:**
>
> *Solution 4.4* (The Bernoulli variance function is largest at one half). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [Bernoulli distribution](https://morrison-lab.github.io/pds/random-variables.html#def-bernoulli) is $\pi\cdot \mathopen{}\left(1 - \pi\right)\mathclose{}$, its [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) is $\pi$, and its [dispersion parameter](#def-dispersion-parameter) is $\phi = 1$. The variance is $\phi$ times the variance function. So dividing the variance by $\phi$ gives the [variance function](#def-variance-function):
>
> $$\begin{aligned}
> V(\pi)
> &= \frac{{\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}}{\phi}
> && \text{(divide by } \phi \text{)}
> \\
> &= \frac{\pi\cdot \mathopen{}\left(1 - \pi\right)\mathclose{}}{1} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(substitute)}
> \\
> &= \pi\cdot \mathopen{}\left(1 - \pi\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
> && \text{(divide by 1)}
> \end{aligned}
> \tag{4.8}$$
>
> The variance is largest at $\pi= 0.5$.

> **NOTE:**
>
> **Exercise 4.5 (Canonical link of the Gaussian distribution)** Let the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ have a [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ and [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) $\sigma^2$, $Y\sim {\operatorname{N}\mathopen{}\left(\mu, \sigma^2\right)\mathclose{}}$.
>
> Find the [canonical link](#def-canonical-link), as in [Exercise 4.1](#exr-prac-canonical-link).

> **NOTE:**
>
> *Solution 4.5*. In the last line of the [exponential dispersion form of the Gaussian distribution](#eq-edf-gaussian-form), the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y$ is multiplied by $\mu$, and the product is divided by $\sigma^2$. That divisor is the [dispersion parameter](#def-dispersion-parameter), and the [natural parameter](#def-natural-parameter) is the mean itself. The [canonical link](#def-canonical-link) is therefore the [identity link](../chapters/Intro-to-GLMs.llms.md#def-link-function):
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = \mu
> \tag{4.9}$$

> **NOTE:**
>
> **Exercise 4.6 (Variance function of the Gaussian distribution)** Consider $Y\sim {\operatorname{N}\mathopen{}\left(\mu, \sigma^2\right)\mathclose{}}$.
>
> Find the [variance function](#def-variance-function), as in [Exercise 4.2](#exr-prac-variance-function-poisson).

> **NOTE:**
>
> *Solution 4.6* (The Gaussian variance function is constant). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of this [Gaussian distribution](https://morrison-lab.github.io/pds/random-variables.html#def-normal) is $\sigma^2$, and its [dispersion parameter](#def-dispersion-parameter) is $\phi = \sigma^2$. The variance is $\phi$ times the variance function. So dividing the variance by $\phi$ gives the [variance function](#def-variance-function):
>
> $$\begin{aligned}
> V(\mu)
> &= \frac{{\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}}{\phi}
> && \text{(divide by } \phi \text{)}
> \\
> &= \frac{\sigma^2}{\sigma^2}
> && \text{(substitute)}
> \\
> &= 1
> && \text{(divide)}
> \end{aligned}
> \tag{4.10}$$
>
> The variance does not depend on the [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$.

> **NOTE:**
>
> **Exercise 4.7 (Canonical link of the gamma distribution)** Let the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $Y$ have a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) with [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) $\mu$ and shape $1/\phi$. Its [rate](https://morrison-lab.github.io/pds/distributions.html#def-event-rate) is then its shape divided by its mean, $1/(\phi\mu)$.
>
> Find the [canonical link](#def-canonical-link), as in [Exercise 4.1](#exr-prac-canonical-link).

> **NOTE:**
>
> *Solution 4.7*. We rewrite the [logarithm](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-natural-log) of the [gamma density](https://morrison-lab.github.io/pds/distributions.html#def-gamma) in the [exponential dispersion form](#def-exponential-dispersion-family). Let $\Gamma$ [denote](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) the [gamma function](https://morrison-lab.github.io/mds/calculus-improper-integrals.html#def-gamma-function). When $y> 0$:
>
> $$\begin{aligned}
> &{\operatorname{log}\mathopen{}\left\{\mathbb{f}\mathopen{}\left(y; \mu, \phi\right)\mathclose{}\right\}\mathclose{}}
> \\ &= \frac{1}{\phi}{\operatorname{log}\mathopen{}\left\{\frac{1}{\phi\mu}\right\}\mathclose{}} - {\operatorname{log}\mathopen{}\left\{\Gamma\mathopen{}\left(\frac{1}{\phi}\right)\mathclose{}\right\}\mathclose{}} + \mathopen{}\left(\frac{1}{\phi} - 1\right)\mathclose{}{\operatorname{log}\mathopen{}\left\{y\right\}\mathclose{}} - \frac{y}{\phi\mu}
> \\ &\quad \text{(logarithm of the gamma density)}
> \\ &= -\frac{{\operatorname{log}\mathopen{}\left\{\phi\right\}\mathclose{}}}{\phi} - \frac{{\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}}{\phi} - {\operatorname{log}\mathopen{}\left\{\Gamma\mathopen{}\left(\frac{1}{\phi}\right)\mathclose{}\right\}\mathclose{}} + \mathopen{}\left(\frac{1}{\phi} - 1\right)\mathclose{}{\operatorname{log}\mathopen{}\left\{y\right\}\mathclose{}} - \frac{y}{\phi\mu}
> \\ &\quad \text{(logarithm of a reciprocal and of a product)}
> \\ &= \frac{{{\color{red}{y\mathopen{}\left(-1/\mu\right)\mathclose{}}}} - {\operatorname{log}\mathopen{}\left\{\mu\right\}\mathclose{}}}{\phi} + {{\color{teal}{\mathopen{}\left(\frac{1}{\phi} - 1\right)\mathclose{}{\operatorname{log}\mathopen{}\left\{y\right\}\mathclose{}} - \frac{{\operatorname{log}\mathopen{}\left\{\phi\right\}\mathclose{}}}{\phi} - {\operatorname{log}\mathopen{}\left\{\Gamma\mathopen{}\left(\frac{1}{\phi}\right)\mathclose{}\right\}\mathclose{}}}}}
> \\ &\quad \text{(collect the terms that contain } \mu\text{ over } \phi \text{)}
> \end{aligned}
> \tag{4.11}$$
>
> The terms in teal do not contain $\mu$. They are the term $c(y, \phi)$ of the [general form](#eq-edf-density). The [natural parameter](#def-natural-parameter) is the factor $-1/\mu$ that multiplies the [outcome](../chapters/Intro-to-GLMs.llms.md#def-outcome) $y$. The [canonical link](#def-canonical-link) is therefore:
>
> $${g\mathopen{}\left(\mu\right)\mathclose{}} = -\frac{1}{\mu}
> \tag{4.12}$$
>
> The minus sign is often dropped, which changes only the sign of each [coefficient](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor). R’s [`Gamma()`](https://rdrr.io/r/stats/family.html) family uses $1/\mu$ as its default [link function](../chapters/Intro-to-GLMs.llms.md#def-link-function) and calls it `"inverse"`. Either way, the [linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) can produce a negative $\mu$.
>
> The [log link](../chapters/Intro-to-GLMs.llms.md#def-link-function) is often used for [gamma regression](../chapters/parametric-survival-models.llms.md#def-gamma-regression) in practice instead, because it ensures a positive [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) and gives interpretable multiplicative effects.

> **NOTE:**
>
> **Exercise 4.8 (Variance function of the gamma distribution)** Consider $Y\sim \text{Gamma}(\mu, \phi)$ with mean $\mu$ and shape $1/\phi$.
>
> Find the [variance function](#def-variance-function), as in [Exercise 4.2](#exr-prac-variance-function-poisson).

> **NOTE:**
>
> *Solution 4.8* (The gamma variance function is the squared mean). The [variance](https://morrison-lab.github.io/pds/variance-covariance.html#def-variance) of a [gamma distribution](https://morrison-lab.github.io/pds/distributions.html#def-gamma) is its squared [mean](https://morrison-lab.github.io/pds/expectation.html#def-expectation) divided by its shape. The shape is $1/\phi$, so here ${\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} = \phi\mu^2$. The [dispersion parameter](#def-dispersion-parameter) is $\phi$. The variance is $\phi$ times the variance function. So dividing the variance by $\phi$ gives the [variance function](#def-variance-function):
>
> $$\begin{aligned}
> V(\mu)
> &= \frac{{\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}}}{\phi}
> && \text{(divide by } \phi \text{)}
> \\
> &= \frac{\phi\mu^2}{\phi}
> && \text{(substitute)}
> \\
> &= \mu^2
> && \text{(divide)}
> \end{aligned}
> \tag{4.13}$$
>
> The coefficient of variation ${\operatorname{SD}\mathopen{}\left(Y\right)\mathclose{}}/{\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = \sqrt{\phi}$ does not depend on the mean.

# References

\[1\]

A. J. Dobson and A. G. Barnett, *An introduction to generalized linear models*, 4th ed. CRC press, 2018. Available: <https://doi.org/10.1201/9781315182780>

\[2\]

P. K. Dunn and G. K. Smyth, *Generalized linear models with examples in R*, vol. 53. Springer, 2018. Available: <https://link.springer.com/book/10.1007/978-1-4419-0118-7>

\[3\]

Wikipedia contributors, “Natural parameter — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Natural_parameter>

\[4\]

Wikipedia contributors, “Variance function — Wikipedia, the free encyclopedia.” 2026. Available: <https://en.wikipedia.org/wiki/Variance_function>

\[5\]

Wiktionary contributors, “Canonical — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/canonical>

\[6\]

Wiktionary contributors, “Link — Wiktionary, the free dictionary.” 2026. Available: <https://en.wiktionary.org/wiki/link>

Back to top
