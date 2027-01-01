# Exam Formula Sheet

Code

Published

Last modified: 2027-01-01: 16:09:28 (UTC)

# 1 Epi 202: Probability

$$\begin{aligned}
{\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}\cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\right)\mathclose{}}
&= {\operatorname{Var}\mathopen{}\left(\sum_{i=1}^na_i X_i\right)\mathclose{}}
\\ &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}^{\top} {\operatorname{Var}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}\right)\mathclose{}} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{a}}\vphantom{a}}
\\ &= \sum_{i=1}^n\sum_{j=1}^n a_i a_j {\operatorname{Cov}\mathopen{}\left(X_i,X_j\right)\mathclose{}}
\end{aligned}$$

$${\mathbb{E}\mathopen{}\left[Y\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}\right]\mathclose{}}$$

$${\mathbb{E}\mathopen{}\left[Y \mid Z\right]\mathclose{}} = {\mathbb{E}\mathopen{}\left[{\mathbb{E}\mathopen{}\left[Y \mid X,Z\right]\mathclose{}} \mid Z\right]\mathclose{}}$$

$$\begin{aligned}
{\operatorname{Var}\mathopen{}\left(Y\right)\mathclose{}} &= {\mathbb{E}\mathopen{}\left[{{\operatorname{Var}\mathopen{}\left(Y \mid X\right)\mathclose{}}}\right]\mathclose{}} \\
&\quad + {\operatorname{Var}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}\right)\mathclose{}}
\end{aligned}
\tag{1.1}$$

$$\begin{aligned}
&{\operatorname{Cov}\mathopen{}\left(Y,Z\right)\mathclose{}} \\
&\quad = {\mathbb{E}\mathopen{}\left[{{\operatorname{Cov}\mathopen{}\left(Y, Z \mid X\right)\mathclose{}}}\right]\mathclose{}} \\
&\quad + {\operatorname{Cov}\mathopen{}\left({{\mathbb{E}\mathopen{}\left[Y \mid X\right]\mathclose{}}}, {{\mathbb{E}\mathopen{}\left[Z \mid X\right]\mathclose{}}}\right)\mathclose{}}
\end{aligned}
\tag{1.2}$$

# 2 Epi 203: Statistical inference

$$\mathcal{L}(\theta) \stackrel{\text{def}}{=}\mathbb{p}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}| \Theta = \theta)$$

$$\ell\stackrel{\text{def}}{=}{\operatorname{log}\mathopen{}\left\{\mathcal{L}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}|\theta)\right\}\mathclose{}}$$

$$\ell'\stackrel{\text{def}}{=}\frac{\partial}{\partial \theta} \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}|\theta)$$

$$\ell''\stackrel{\text{def}}{=}\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\frac{\partial}{\partial \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}^{\top}} \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}| \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}})$$

$$\ell_{ij}''=
\frac{\partial}{\partial \theta_i}\frac{\partial}{\partial \theta_j} \ell(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}| \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}})$$

$$I\stackrel{\text{def}}{=}-\ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}})$$ $$\mathcal{I}\stackrel{\text{def}}{=}{\mathbb{E}\mathopen{}\left[I(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}|\theta)\right]\mathclose{}}$$

$$\hat\theta_{ML}\ \dot \sim\ {\operatorname{N}\mathopen{}\left(\theta,{\mathopen{}\left[\mathcal{I}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}})\right]\mathclose{}}^{-1}\right)\mathclose{}}$$

For one [parameter](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) $\theta_k$:

$$\text{CI}_{1-\alpha}(\theta_k)
=
\mathopen{}\left[
\hat{\theta}_k
\pm
z_{1 - \frac{\alpha}{2}}
{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\theta}_k\right)\mathclose{}}
\right]\mathclose{}
\tag{2.1}$$

$$Z_k
\stackrel{\text{def}}{=}
\frac{\hat{\theta}_k-\theta_{k,0}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\theta}_k\right)\mathclose{}}}
\tag{2.2}$$

Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $H_0:\theta_k=\theta_{k,0}$:

$$Z_k \ \dot{\sim} \ {\operatorname{N}\mathopen{}\left(0,1\right)\mathclose{}}
\tag{2.3}$$

Let $z_k$ be the [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of $Z_k$, and let $Z \sim {\operatorname{N}\mathopen{}\left(0,1\right)\mathclose{}}$. The two-sided [p-value](https://morrison-lab.github.io/sds/inference.html#def-p-value) is:

$$\begin{aligned}
p\text{-value}
&\stackrel{\text{def}}{=}{\Pr\mathopen{}\left(\mathopen{}\left|Z\right|\mathclose{} \ge \mathopen{}\left|z_k\right|\mathclose{}\right)\mathclose{}} % <!-- check-informal-definitions: allow: this recalls the p-value, which sds defines -->
\\
&= 2 \, {\Pr\mathopen{}\left(Z \ge \mathopen{}\left|z_k\right|\mathclose{}\right)\mathclose{}}
\\ &\quad \text{(the distribution is symmetric around 0)}
\\
&= 2\mathopen{}\left(1-\Phi\mathopen{}\left(\mathopen{}\left|z_k\right|\mathclose{}\right)\mathclose{}\right)\mathclose{}
\\ &\quad \text{(complement of an event)}
\end{aligned}
\tag{2.4}$$

# 3 Sta 108: Linear regression

$$t_k
\stackrel{\text{def}}{=}
\frac{\hat{\beta}_k - \beta_{k,0}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}}
\tag{3.1}$$

Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) $H_0:\beta_k=\beta_{k,0}$:

$$t_k \ \dot{\sim} \ t_{n-p}
\tag{3.2}$$

Let $t_k^{\text{obs}}$ be the [observed value](https://morrison-lab.github.io/pds/random-variables.html#def-realization) of $t_k$.

The $1-\alpha$ [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for $\beta_k$ is:

$$\hat{\beta}_k
\pm
t_{n-p}\mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{}
{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}
\tag{3.3}$$

Let $T_{n-p} \sim t_{n-p}$.

$$\begin{aligned}
p\text{-value}
&=
2 {\Pr\mathopen{}\left(T_{n-p} \ge \mathopen{}\left|t_k^{\text{obs}}\right|\mathclose{}\right)\mathclose{}}
\\
&=
2 \mathopen{}\left(1 - F_{t_{n-p}}\mathopen{}\left(\mathopen{}\left|t_k^{\text{obs}}\right|\mathclose{}\right)\mathclose{}\right)\mathclose{}
\end{aligned}
\tag{3.4}$$

The $1-\alpha$ confidence interval for $\mu\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}$ is:

$$\begin{aligned}
&\hat{\mu}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{} \\
&\pm t_{n-p}\mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{} {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\mu}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}\right)\mathclose{}}
\end{aligned}
\tag{3.5}$$

$Y^*$ [denotes](https://morrison-lab.github.io/mcs/chapters/expressions-algorithms.html#def-denotes) a [new observation](https://morrison-lab.github.io/sds/model-validation.html#def-new-observation) (not in the training data), with corresponding covariate pattern $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. Let $\hat{Y}^* \stackrel{\text{def}}{=}\hat{\mu}\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}$.

The $1-\alpha$ [prediction interval](https://morrison-lab.github.io/sds/prediction-intervals.html#def-prediction-interval) for $Y^*$ given $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ is:

$$\begin{aligned}
&\hat{Y}^* \\
&\pm t_{n-p}\mathopen{}\left(1 - \frac{\alpha}{2}\right)\mathclose{} {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^*-\hat{Y}^*\right)\mathclose{}}
\end{aligned}
\tag{3.6}$$

$$\begin{aligned}
&{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(Y^*-\hat{Y}^*\right)\mathclose{}} \\
&= \hat{\sigma}\sqrt{1 + {(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}}
\end{aligned}
\tag{3.7}$$

$$\begin{aligned}
&{\operatorname{Var}\mathopen{}\left(Y^* - \hat{Y}^*\right)\mathclose{}} \\
&= \sigma^2+ \sigma^2\cdot{(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}^{\top} {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1} \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}
\end{aligned}
\tag{3.8}$$

Let $\hat{\Sigma} \stackrel{\text{def}}{=}\mathop{\widehat{\operatorname{Cov}}}\nolimits\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right)\mathclose{}$ be the [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [covariance matrix](https://morrison-lab.github.io/pds/covariance-matrix.html#def-cov-vec-x) of the [coefficient estimates](https://morrison-lab.github.io/sds/estimation.html#def-estimate), which equals $\hat{\sigma}^2 {\mathopen{}\left({\mathbf{X}}^{\top} \mathbf{X}\right)\mathclose{}}^{-1}$.

$${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\hat{\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
\tag{3.9}$$

Let $\Delta\mu\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{} = \mu\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} - \mu\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}$, and let $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$. Then:

$${\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\mu}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}\right)\mathclose{}} = {\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}
\tag{3.10}$$

# 4 Epi 204: Generalized linear models

Generalized linear models have three components:

1.  The **[outcome distribution](../chapters/Intro-to-GLMs.llms.md#def-outcome-distribution)** family, [conditional on](https://morrison-lab.github.io/pds/joint-conditional.html#def-cond-distribution) the [covariates](../chapters/Intro-to-GLMs.llms.md#def-predictors): ${{\mathbb{p}\mathopen{}\left(y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}}$, with mean $\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) \stackrel{\text{def}}{=}{{\mathbb{E}\mathopen{}\left[Y \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right]\mathclose{}}}$

2.  The **[link function](../chapters/Intro-to-GLMs.llms.md#def-link-function)**: ${g\mathopen{}\left(\mu(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} = \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})$

3.  The **[linear component](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor)**: $\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$

The [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) comparing [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ and $\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}$ in a [logistic regression model](../chapters/logistic-regression.llms.md#def-logistic-regression) is:

$${\text{ϙ}_{\omega}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}
\tag{4.1}$$

## 4.1 Estimates of odds ratios from 2x2 contingency tables

Let $a$ and $b$ be the [counts](https://morrison-lab.github.io/sds/data.html#def-count) of [exposed](https://morrison-lab.github.io/pds/distributions.html#def-exposure) people with and without the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), and let $c$ and $d$ be the same counts for unexposed people. The [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is:

$$\hat{\text{ϙ}}_{\omega}= \frac{ad}{bc}
\tag{4.2}$$

## Summary of logistic regression definitions and results

## Odds and log-odds

These association-measure results are covered in [Measures of Association for Binary Outcomes](../chapters/binary-outcome-associations.llms.md).

**[Odds](../chapters/binary-outcome-associations.llms.md#def-odds)** $$\omega= \frac{{\Pr\mathopen{}\left(A\right)\mathclose{}}}{{\Pr\mathopen{}\left(\neg A\right)\mathclose{}}} \tag{4.3}$$

**[Conditional odds](../chapters/binary-outcome-associations.llms.md#def-c-odds)** $$\omega(A \mid B) = \frac{{{\Pr\mathopen{}\left(A \mid B\right)\mathclose{}}}}{{{\Pr\mathopen{}\left(\neg A \mid B\right)\mathclose{}}}} \tag{4.4}$$

**[Odds function](../chapters/binary-outcome-associations.llms.md#def-odds-fn)** $${\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} = \frac{\pi}{1-\pi} \tag{4.5}$$

[Odds from the probability](../chapters/binary-outcome-associations.llms.md#thm-prob-to-odds), and [from the odds function](../chapters/binary-outcome-associations.llms.md#cor-oddsf-to-odds) $$\begin{aligned}
\omega&= \frac{\pi}{1-\pi} \\
&= {\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}
\end{aligned}
\tag{4.6}$$

[Simplified odds expressions](../chapters/binary-outcome-associations.llms.md#thm-odds-simplified) $$\begin{aligned}
{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}} &= \frac{1}{{\pi^{-1}}-1} \\
&= {\mathopen{}\left({\pi^{-1}}-1\right)\mathclose{}}^{-1}
\end{aligned}
\tag{4.7}$$

[Odds of a non-event](../chapters/binary-outcome-associations.llms.md#cor-odds-neg) $$\begin{aligned}
\omega(\neg A) &= \frac{1-\pi}{\pi} \\
&= {\pi^{-1}}-1
\end{aligned}
\tag{4.8}$$

**[Odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR)** $$\text{ϙ}(\omega_1, \omega_2) = \frac{\omega_1}{\omega_2} \tag{4.9}$$

[Odds ratio as a ratio of ratios of probabilities](../chapters/binary-outcome-associations.llms.md#thm-or-ratio-ratio) $$\text{ϙ}(\omega_1, \omega_2)
= \frac{\mathopen{}\left(\frac{\pi_1}{1-\pi_1}\right)\mathclose{}}{\mathopen{}\left(\frac{\pi_2}{1-\pi_2}\right)\mathclose{}} \tag{4.10}$$

[Odds ratios are reversible](../chapters/binary-outcome-associations.llms.md#thm-or-swap) $$\text{ϙ}_{\omega}(A \mid B) = \text{ϙ}_{\omega}(B \mid A) \tag{4.11}$$

[Reversing a conditional odds ratio](../chapters/binary-outcome-associations.llms.md#thm-conditional-OR-swap) $$\text{ϙ}_{\omega}(A \mid B, C) = \text{ϙ}_{\omega}(B \mid A, C) \tag{4.12}$$

## Inverse-odds and probability recovery

[Probability from the odds](../chapters/binary-outcome-associations.llms.md#thm-odds-to-prob) $$\pi= \frac{\omega}{1+\omega} \tag{4.13}$$

**[Inverse-odds function](../chapters/binary-outcome-associations.llms.md#def-inv-odds)** $${\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} = \frac{\omega}{1 + \omega} \tag{4.14}$$

[Inverse-odds recovers probability](../chapters/binary-outcome-associations.llms.md#cor-invodds-pi) $$\pi= {\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} \tag{4.15}$$

[Simplified inverse-odds](../chapters/binary-outcome-associations.llms.md#lem-invodds-simplified) $$\begin{aligned}
{\operatorname{invodds}\mathopen{}\left\{\omega\right\}\mathclose{}} &= \frac{1}{1+{\omega^{-1}}} \\
&= {\mathopen{}\left(1+{\omega^{-1}}\right)\mathclose{}}^{-1}
\end{aligned}
\tag{4.16}$$

[Probability of a non-event from the odds](../chapters/binary-outcome-associations.llms.md#lem-one-minus-odds-inv) $$1 - \pi= \frac{1}{1+\omega} \tag{4.17}$$

[One plus the odds](../chapters/binary-outcome-associations.llms.md#cor-inverse-odds-nonevent) $$1+\omega= \frac{1}{1-\pi} \tag{4.18}$$

## Log-odds (logit) and expit

**[Log-odds](../chapters/binary-outcome-associations.llms.md#def-logodds)** $$\eta= {\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}} \tag{4.19}$$

[Log-odds from the probability](../chapters/binary-outcome-associations.llms.md#thm-logodds-pi) $$\eta= {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}} \tag{4.20}$$

**[Logit function](../chapters/binary-outcome-associations.llms.md#def-logit-fn)** $${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{{\operatorname{odds}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}} \tag{4.21}$$

[Logit function, expanded](../chapters/binary-outcome-associations.llms.md#thm-logit-function) $${\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} = {\operatorname{log}\mathopen{}\left\{\frac{\pi}{1-\pi}\right\}\mathclose{}} \tag{4.22}$$

[Log-odds as the logit of the probability](../chapters/binary-outcome-associations.llms.md#cor-logodds-logit) $$\eta= {\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}} \tag{4.23}$$

[Odds from the log-odds](../chapters/binary-outcome-associations.llms.md#lem-odds-from-logodds) $$\omega= {\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}} \tag{4.24}$$

[Probability from the log-odds](../chapters/binary-outcome-associations.llms.md#thm-prob-from-logodds) $$\pi= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} \tag{4.25}$$

**[Expit / inverse-logit function](../chapters/binary-outcome-associations.llms.md#def-expit)** $${\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} = {\operatorname{invodds}\mathopen{}\left\{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}} \tag{4.26}$$

[Expit, expanded](../chapters/binary-outcome-associations.llms.md#thm-expit-expressions) $$\begin{aligned}
{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} &= \frac{{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}}{1+{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}} \\
&= {\mathopen{}\left(1 + {\operatorname{exp}\mathopen{}\left\{-\eta\right\}\mathclose{}}\right)\mathclose{}}^{-1}
\end{aligned}
\tag{4.27}$$

[Probability as the expit of the log-odds](../chapters/binary-outcome-associations.llms.md#thm-expit-prob-logodds) $$\pi= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \tag{4.28}$$

[Logit and expit are inverses](../chapters/binary-outcome-associations.llms.md#thm-logit-expit) $$\begin{aligned}
{\operatorname{logit}\mathopen{}\left\{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right\}\mathclose{}} &= \eta\\
{\operatorname{expit}\mathopen{}\left\{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}\right\}\mathclose{}} &= \pi
\end{aligned}
\tag{4.29}$$

> **NOTE:**
>
> $$\underbrace{\pi}_{{\Pr\mathopen{}\left(Y=1\right)\mathclose{}}}
> \overbrace{
> \underbrace{
> \underset{
> \xleftarrow[\frac{\omega}{1+\omega}]{}
> }
> {
> \xrightarrow{\frac{\pi}{1-\pi}}
> }
> \underbrace{\omega}_{{\operatorname{odds}\mathopen{}\left\{Y=1\right\}\mathclose{}}}
> \underset{
> \xleftarrow[{\operatorname{exp}\mathopen{}\left\{\eta\right\}\mathclose{}}]{}
> }
> {
> \xrightarrow{{\operatorname{log}\mathopen{}\left\{\omega\right\}\mathclose{}}}
> }
> }_{{\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}}
> }^{{\operatorname{logit}\mathopen{}\left\{\pi\right\}\mathclose{}}}
> \underbrace{\eta}_{{\eta\mathopen{}\left(Y=1\right)\mathclose{}}}$$
>
> Figure 4.1: Diagram of [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression) link and inverse [link functions](../chapters/Intro-to-GLMs.llms.md#sec-why-link)

## Rare events

[Odds minus probability](../chapters/binary-outcome-associations.llms.md#thm-odds-minus-probs), for the [odds](../chapters/binary-outcome-associations.llms.md#def-odds) $\omega$ that correspond to the [probability](https://morrison-lab.github.io/pds/probability-basics.html#def-probability) $\pi$ $$\omega- \pi= \frac{\pi^2}{1-\pi} \tag{4.30}$$

[Odds ratio as the risk ratio times a correction factor](../chapters/binary-outcome-associations.llms.md#thm-rare-disease-or-rr) $$\text{ϙ}(\omega_1, \omega_2)
= {\text{ϙ}\mathopen{}\left(\pi_1, \pi_2\right)\mathclose{}} \cdot \frac{1-\pi_2}{1-\pi_1} \tag{4.31}$$

When $\pi_1$ and $\pi_2$ are both small, the correction factor is close to 1, so the [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR) is close to the [risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR).

## Derivatives

$$\begin{array}{r|ccccc}
& \pi& \omega& \eta& \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}& \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\\
\hline
\pi
  & 1
  & {\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}
  & \dfrac{{\mathopen{}\left(1+\omega\right)\mathclose{}}^{2}}{\omega}
  & \text{undef}
  & \text{undef} \\[10pt]
\omega
  & {\mathopen{}\left(1-\pi\right)\mathclose{}}^{2}
  & 1
  & \dfrac{1}{\omega}
  & \text{undef}
  & \text{undef} \\[10pt]
\eta
  & \pi(1-\pi)
  & \omega
  & 1
  & \text{undef}
  & \text{undef} \\[10pt]
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\pi(1-\pi)}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\omega}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}_{p \times 1}
  & \underbrace{\mathbb{I}}_{p \times p}
  & \mathbf{0}_{p \times p} \\[10pt]
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\pi(1-\pi)}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\omega}_{p \times 1}
  & \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{p \times 1}
  & \mathbf{0}_{p \times p}
  & \underbrace{\mathbb{I}}_{p \times p} \\
\end{array}$$

Column labels indicate the numerators of the [derivatives](https://morrison-lab.github.io/mds/calculus-derivatives.html#def-derivative); row labels indicate the denominators (dimensions and details in [tbl](../chapters/logistic-regression.llms.md#tbl-logistic-deriv-matrix)).

[Derivative of expit](../chapters/logistic-regression.llms.md#cor-deriv-expit) $$\begin{aligned}
&{\operatorname{expit}'\mathopen{}\left\{\eta\right\}\mathclose{}}
\\ &= {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}} \cdot\mathopen{}\left(1 - {\operatorname{expit}\mathopen{}\left\{\eta\right\}\mathclose{}}\right)\mathclose{} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
\end{aligned}
\tag{4.32}$$

## Logistic regression model

**[Logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression)** $$\begin{aligned}
&Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i \ \sim_{\perp\!\!\!\perp}\ \operatorname{Bernoulli}({\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i\right)\mathclose{}})
\\ &{\operatorname{logit}\mathopen{}\left\{{\pi\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}\right\}\mathclose{}} = {\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}
\end{aligned}
\tag{4.33}$$

## Odds ratios in logistic regression

[Odds ratio from two log-odds](../chapters/logistic-regression.llms.md#lem-logistic-OR) $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} \tag{4.34}$$

**[Difference in log-odds](../chapters/logistic-regression.llms.md#def-difflogodds)** $$\Delta\eta= \eta(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}) - \eta(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \tag{4.35}$$

[Odds ratio in terms of](../chapters/logistic-regression.llms.md#cor-logistic-OR) $\Delta\eta$ $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\Delta\eta\right\}\mathclose{}} \tag{4.36}$$

$\Delta\eta$ from the covariate patterns $$\Delta\eta= \mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{4.37}$$

**[Difference in covariate patterns](../chapters/logistic-regression.llms.md#def-diff-covs)** $$\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}} \tag{4.38}$$

$\Delta\eta$ from $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ $$\Delta\eta= \Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} \tag{4.39}$$

[Odds ratio in terms of](../chapters/logistic-regression.llms.md#thm-logistic-OR) $\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}$ $$\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) = {\operatorname{exp}\mathopen{}\left\{\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}} \tag{4.40}$$

[Log of the odds ratio](../chapters/logistic-regression.llms.md#cor-log-or) $${\operatorname{log}\mathopen{}\left\{\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}},\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})\right\}\mathclose{}} = \Delta\eta \tag{4.41}$$

## Odds ratios in study designs

**[Disease odds ratio](../chapters/binary-outcome-associations.llms.md#def-disease-OR)**

$$\text{ϙ}_{\omega}(D \mid E) = \frac{\omega(D \mid E)}{\omega(D \mid\neg E)} \tag{4.42}$$

**[Exposure odds ratio](../chapters/binary-outcome-associations.llms.md#def-exposure-OR)**

$$\text{ϙ}_{\omega}(E \mid D) = \frac{\omega(E \mid D)}{\omega(E \mid\neg D)} \tag{4.43}$$

**Case-control studies** ([section](../chapters/binary-outcome-associations.llms.md#sec-CC-studies)): outcome-stratified sampling breaks estimation of [risks](../chapters/binary-outcome-associations.llms.md#def-risk-epi), [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR), and the components of the disease odds ratio ([def](../chapters/binary-outcome-associations.llms.md#def-disease-OR)), but the exposure odds ratio ([def](../chapters/binary-outcome-associations.llms.md#def-exposure-OR)) is estimable, and it equals the disease odds ratio by reversibility ([thm](../chapters/binary-outcome-associations.llms.md#thm-or-swap)).

$2 \times 2$ table shortcut ([table](../chapters/binary-outcome-associations.llms.md#tbl-2x2-generic); cell counts $a, b$ = exposed events and non-events, $c, d$ = unexposed events and non-events):

$$\begin{aligned}
\hat{\omega}(\text{event} \mid\text{exposed}) &= \frac{a}{b} \\
\hat{\omega}(\text{event} \mid\text{unexposed}) &= \frac{c}{d} \\
\hat{\text{ϙ}}_{\omega}(\text{exposed}, \text{unexposed}) &= \frac{ad}{bc}
\end{aligned}
\tag{4.44}$$

## Log-likelihood and score function

Throughout this summary:

- $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}= {(\beta_0, \beta_1, \ldots, \beta_p)}^{\top}$ is the $(p+1) \times 1$ [coefficient vector](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor), including the [intercept term](https://morrison-lab.github.io/mds/algebra-polynomials.html#def-intercept-term)
- $\mathbf{X}$ is the $n\times (p+1)$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix), whose $i^{th}$ [row](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-matrix-row) is ${\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top}$
- $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}$ is the $n\times 1$ [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) of the [errors](https://morrison-lab.github.io/pds/variance-covariance.html#def-deviation-pop-mean) $\varepsilon_i \stackrel{\text{def}}{=}{\mathopen{}\left(y_i - \pi_i\right)\mathclose{}}$

[Log-likelihood component of one observation](../chapters/fitting-logistic-regression-models.llms.md#lem-logistic-loglik-component)

$$\ell_i(\pi_i) = y_i \eta_i - {\operatorname{log}\mathopen{}\left\{1 + \omega_i\right\}\mathclose{}} \tag{4.45}$$

[Score function as a sum over observations](../chapters/fitting-logistic-regression-models.llms.md#lem-score-logistic), and [the score component of one observation](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-comp)

$$\begin{aligned}
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
\\
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell_i'}}\vphantom{\ell_i'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}) &= \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
\end{aligned}
\tag{4.46}$$

**[Score function](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score)** ([thm](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-score-fn))

$$\begin{aligned}
\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
&= \sum_{i=1}^n\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i \varepsilon_i
\\
&= \underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\varepsilon}}\vphantom{\varepsilon}}}_{n\times 1}
\end{aligned}
\tag{4.47}$$

## Maximum likelihood estimation

**Estimating equation** ([eq](#eq-score-logistic))

The [MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ solves the [score equation](https://morrison-lab.github.io/sds/intro-MLEs.html#def-score-equation):

$$\sum_{i=1}^n\underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}_{(p+1) \times 1} \underbrace{{\mathopen{}\left(y_i - {\operatorname{expit}\mathopen{}\left\{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i}^{\top} \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}\right)\mathclose{}}}_{1 \times 1}
= \mathbf{0}_{(p+1) \times 1}
\tag{4.48}$$

This estimating equation has no closed-form solution in general, so software computes $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ by numerical iteration.

**[Hessian](https://morrison-lab.github.io/sds/intro-MLEs.html#def-hessian)** ([thm](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-hess), [eq](#eq-logistic-hess))

$$\begin{aligned}
\ell''(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}})
&= -\underbrace{{\mathbf{X}}^{\top}}_{(p+1) \times n} \underbrace{\mathbf{D}}_{n\times n} \underbrace{\mathbf{X}}_{n\times (p+1)}
\\
\mathbf{D}
&= {\operatorname{diag}\mathopen{}\left({{\operatorname{Var}\mathopen{}\left(Y_i \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{X}}\vphantom{X}}_i = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_i\right)\mathclose{}}}\right)\mathclose{}}
\\
&= {\operatorname{diag}\mathopen{}\left(\pi_i \cdot \mathopen{}\left(1 - \pi_i\right)\mathclose{}\right)\mathclose{}} % <!-- check-macro-expansions: allow: one minus a value, not a deviation -->
\end{aligned}
\tag{4.49}$$

**[Concavity](../chapters/fitting-logistic-regression-models.llms.md#thm-logistic-loglik-concave)**: the Hessian is negative semi-definite for every $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ (negative definite when $\mathbf{X}$ has full column rank), so the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) is [concave](https://morrison-lab.github.io/mds/algebra-convexity.html#def-strictly-convex) and every solution of the score equation is a [global maximum](../chapters/fitting-logistic-regression-models.llms.md#cor-logistic-score-global-max). When $\mathbf{X}$ has full column rank, there is [at most one](../chapters/fitting-logistic-regression-models.llms.md#cor-logistic-mle-unique) solution.

**Newton-Raphson update** ([Newton-Raphson method](https://morrison-lab.github.io/sds/mle-data-examples.html#sec-newton-raphson))

$$\underbrace{{\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*}_{(p+1) \times 1}
\leftarrow \underbrace{{\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*}_{(p+1) \times 1}
- \underbrace{{\mathopen{}\left(\ell''({\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*)\right)\mathclose{}}^{-1}}_{(p+1) \times (p+1)} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\ell'}}\vphantom{\ell'}}({\widehat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}}^*)}_{(p+1) \times 1}
\tag{4.50}$$

**One-sample MLE for odds** ([thm](../chapters/binary-outcome-associations.llms.md#thm-est-odds)) $$\hat{\omega}= \frac{s}{n- s} \tag{4.51}$$

## Wald tests and confidence intervals for coefficients

**Wald test statistic** for $H_0: \beta_k = \beta_{k,0}$ ([CLT for MLEs](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-dist-mle)) $$z_k = \frac{\hat{\beta}_k - \beta_{k,0}}{{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}} \tag{4.52}$$

$$z_k \ \dot{\sim} \ N(0,1) \text{ under } H_0 \tag{4.53}$$

**95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for** $\beta_k$ $$\hat{\beta}_k \pm 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}} \tag{4.54}$$

**95% confidence interval for** $\text{e}^{\beta_k}$ ([MLE](https://morrison-lab.github.io/sds/intro-MLEs.html#def-mle) invariance) $$\text{e}^{\hat{\beta}_k \pm 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\hat{\beta}_k\right)\mathclose{}}} \tag{4.55}$$

For $k \neq 0$, $e^{\beta_k}$ is an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR); for $k = 0$, $e^{\beta_0}$ is the baseline [odds](../chapters/binary-outcome-associations.llms.md#def-odds).

## Inference for log-odds and odds ratios

[Estimated standard error of the log-odds](../chapters/fitting-logistic-regression-models.llms.md#thm-est-se-logodds)

$$\begin{aligned}
{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}
&= \underbrace{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top}}_{1 \times (p+1)} \underbrace{\hat{\Sigma}}_{(p+1) \times (p+1)} \underbrace{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}_{(p+1) \times 1}
\\
{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\eta}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right)\mathclose{}}
&= \sqrt{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}^{\top} \hat{\Sigma} \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}}
\end{aligned}
\tag{4.56}$$

[Estimated standard error of a difference in log-odds](../chapters/fitting-logistic-regression-models.llms.md#thm-est-se-diff-logodds)

$$\begin{aligned}
{\mathop{\widehat{\operatorname{Var}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
&= \underbrace{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top}}_{1 \times (p+1)} \underbrace{\hat{\Sigma}}_{(p+1) \times (p+1)} \underbrace{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}_{(p+1) \times 1}
\\
{\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
&= \sqrt{{\mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}^{\top} \hat{\Sigma} \mathopen{}\left(\Delta\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}
\end{aligned}
\tag{4.57}$$

**95% [confidence interval](https://morrison-lab.github.io/sds/inference.html#def-confidence-interval) for an [odds ratio](../chapters/binary-outcome-associations.llms.md#def-OR)** ([eq](#eq-ci-OR-exp); details in [sec](../chapters/fitting-logistic-regression-models.llms.md#sec-or-inference))

[Exponentiate](https://morrison-lab.github.io/mds/algebra-exponentials.html#def-exponential-function) the [endpoints](https://morrison-lab.github.io/mcs/chapters/subsets.html#def-interval) $L$ and $U$ of the confidence interval for $\Delta\eta$:

$$\begin{aligned}
L&= \widehat{\Delta\eta}- 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
\\
U&= \widehat{\Delta\eta}+ 1.96 \cdot {\mathop{\widehat{\operatorname{SE}}}\nolimits\mathopen{}\left(\widehat{\Delta\eta}\right)\mathclose{}}
\\
\text{ϙ}_{\omega}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}, \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) &\in \mathopen{}\left[{\operatorname{exp}\mathopen{}\left\{L\right\}\mathclose{}}, {\operatorname{exp}\mathopen{}\left\{U\right\}\mathclose{}}\right]\mathclose{}
\end{aligned}
\tag{4.58}$$

## Model fit and comparison

The [goodness of fit](../chapters/multiple-logistic-regression.llms.md#sec-gof) section has the details. The symbols are:

- $q$ is the number of distinct [covariate patterns](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern).
- $p$ is the number of $\beta$ [coefficients](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor).
- $\ell_{\mathrm{sat}}$ is the [log-likelihood](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik) of the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model).

**Deviance test** ([def](../chapters/multiple-logistic-regression.llms.md#def-deviance-test))

$$D = 2{\mathopen{}\left(\ell_{\mathrm{sat}} - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})\right)\mathclose{}} \ \dot{\sim} \ \chi^2(q - p) \tag{4.59}$$

**Hosmer-Lemeshow test** ([def](../chapters/multiple-logistic-regression.llms.md#def-hosmer-lemeshow); $g$ groups by predicted probability) $$X^2 = \sum_{c=1}^{g} \mathopen{}\left[\frac{(s_c - \hat{s}_c)^2}{\hat{s}_c} + \frac{\mathopen{}\left[(n_c - s_c) - (n_c - \hat{s}_c)\right]\mathclose{}^2}{n_c - \hat{s}_c}\right]\mathclose{} \ \dot{\sim} \ \chi^2(g-2) \tag{4.60}$$

**[Pearson chi-squared goodness-of-fit test](../chapters/multiple-logistic-regression.llms.md#def-pearson-chisq-logistic)**

$$X^2 = \sum_{k=1}^{q} {\mathopen{}\left(X_k\right)\mathclose{}}^{2} \ \dot{\sim} \ \chi^2(q - p) \tag{4.61}$$

**AIC and BIC** \[lower is better\] ([AIC](https://morrison-lab.github.io/sds/model-validation.html#def-aic) [\[1\]](#ref-akaike1974new); [BIC](https://morrison-lab.github.io/sds/model-validation.html#def-bic) [\[2\]](#ref-schwarz1978estimating)), for a model with $p^{*}$ [estimated](https://morrison-lab.github.io/sds/estimation.html#def-estimate) [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) (in [logistic regression](../chapters/logistic-regression.llms.md#def-logistic-regression), $p^{*}= p$)

$$\operatorname{AIC}\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + 2 p^{*}% <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
\tag{4.62}$$

$$\operatorname{BIC}\stackrel{\text{def}}{=}-2 {\ell\mathopen{}\left(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\theta}}\vphantom{\theta}}}\right)\mathclose{}} + p^{*}{\operatorname{log}\mathopen{}\left\{n\right\}\mathclose{}} % <!-- check-informal-definitions: allow: this recalls the linked definition on sds -->
\tag{4.63}$$

**Likelihood ratio test** ([def](../chapters/multiple-logistic-regression.llms.md#def-lrt); for a [nested model](https://morrison-lab.github.io/sds/r-squared-nested-models.html#def-nested-regression-models) with $p_0$ [parameters](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-population-parameter) and a larger one with $p_1$ — here $\ell_1$ and $\ell_0$ are the two fitted models’ [log-likelihoods](https://morrison-lab.github.io/sds/intro-MLEs.html#def-loglik), not the [saturated model](../chapters/linear-models-fit-and-selection.llms.md#def-saturated-model)’s)

$$\Lambda= 2{\mathopen{}\left(\ell_1(\hat{\theta}_1) - \ell_0(\hat{\theta}_0)\right)\mathclose{}} \tag{4.64}$$

Under the [null hypothesis](https://morrison-lab.github.io/sds/inference.html#def-null-hypothesis) that the smaller model is correct,

$$\Lambda\ \dot{\sim} \ \chi^2(p_1 - p_0) \tag{4.65}$$

by [Wilks’ theorem](https://morrison-lab.github.io/sds/intro-MLEs.html#thm-wilks).

## Residual-based diagnostics

We compute one [residual](../chapters/linear-model-diagnostics.llms.md#def-resid-fitted) for each [covariate pattern](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-covariate-pattern) $k$ in the grouped [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set). The [leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm) of pattern $k$ is $h_{k}$.

**[Response residual](../chapters/multiple-logistic-regression.llms.md#def-response-residual-logistic)**

$$\hat{\varepsilon}_k = {\bar{y}}_k - \hat{\pi}_k \tag{4.66}$$

**[Pearson residual](../chapters/multiple-logistic-regression.llms.md#def-pearson-residual)**

$$X_k = \frac{{\bar{y}}_k - \hat{\pi}_k}{{\mathop{\widehat{\operatorname{se}}}\nolimits\mathopen{}\left({\bar{y}}_k\right)\mathclose{}}} \tag{4.67}$$

**[Standardized Pearson residual](../chapters/multiple-logistic-regression.llms.md#def-standardized-pearson-residual)**

$$r_{P_k} = \frac{X_k}{\sqrt{1 - h_{k}}} \tag{4.68}$$

**[Deviance residual](../chapters/multiple-logistic-regression.llms.md#def-deviance-residual-logistic)**

$$d_k = \operatorname{sign}(y_k - n_k \hat{\pi}_k)
\sqrt{2 \mathopen{}\left[\ell_{\mathrm{sat}}(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k) - \ell(\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}; \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k)\right]\mathclose{}}
\tag{4.69}$$

**[Standardized deviance residual](../chapters/multiple-logistic-regression.llms.md#def-standardized-deviance-residual)**

$$r_{D_k} = \frac{d_k}{\sqrt{1 - h_{k}}} \tag{4.70}$$

**[Cook’s distance](../chapters/multiple-logistic-regression.llms.md#def-cooks-distance-glm)**

$$D_k = \frac{{\mathopen{}\left(r_{P_k}\right)\mathclose{}}^{2}}{p} \cdot \frac{h_{k}}{1 - h_{k}} \tag{4.71}$$

**[Leverage](../chapters/multiple-logistic-regression.llms.md#def-leverage-glm)**: $h_{k}$ is the $k$-th [diagonal entry](https://morrison-lab.github.io/lads/linear-algebra-matrices.html#def-diagonal-entry) of the [weighted hat matrix](../chapters/multiple-logistic-regression.llms.md#def-weighted-hat-matrix-glm):

$$\mathbf{H}
=
\underbrace{\mathbf{W}^{1/2}}_{q \times q}
\underbrace{\mathbf{X}}_{q \times p}
{\mathopen{}\left(\underbrace{{\mathbf{X}}^{\top} \mathbf{W} \mathbf{X}}_{p \times p}\right)\mathclose{}}^{-1}
\underbrace{{{\mathbf{X}}^{\top}}}_{p \times q} % <!-- check-macro-expansions: allow: this transpose is one factor of the hat matrix, not an inner product -->
\underbrace{\mathbf{W}^{1/2}}_{q \times q}
\tag{4.72}$$

Here $\mathbf{X}$ is the $q \times p$ [design matrix](https://morrison-lab.github.io/sds/correlation-regression.html#def-design-matrix) of the covariate patterns, and:

$$\underbrace{\mathbf{W}}_{q \times q} = {\operatorname{diag}\mathopen{}\left(n_k \hat{\pi}_k {\mathopen{}\left(1 - \hat{\pi}_k\right)\mathclose{}}\right)\mathclose{}} \tag{4.73}$$

## Comparing probabilities

**[Risk difference](../chapters/binary-outcome-associations.llms.md#def-RD)** $${\operatorname{RD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} = \pi_1 - \pi_2 \tag{4.74}$$

**[Risk ratio](../chapters/binary-outcome-associations.llms.md#def-RR)** $${\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} = \frac{\pi_1}{\pi_2} \tag{4.75}$$

**[Relative risk difference](../chapters/binary-outcome-associations.llms.md#def-RRD)** $${\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} = \frac{{\operatorname{RD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}}}{\pi_2} \tag{4.76}$$

[Relative risk difference from the risk ratio](../chapters/binary-outcome-associations.llms.md#thm-rrd-vs-rr) $${\operatorname{RRD}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} = {\text{ϙ}\mathopen{}\left(\pi_1,\pi_2\right)\mathclose{}} - 1 \tag{4.77}$$

## Marginal risks from logistic regression

**[Conditional risk](../chapters/odds-ratio-alternatives.llms.md#def-cond-predicted-risk)**

$${\pi\mathopen{}\left(a, z\right)\mathclose{}} = {{\Pr\mathopen{}\left(Y= 1 \mid A= a, Z = z\right)\mathclose{}}}
\tag{4.78}$$

**[Conditional risk difference](../chapters/odds-ratio-alternatives.llms.md#def-cond-rd)** and **[conditional risk ratio](../chapters/odds-ratio-alternatives.llms.md#def-cond-rrr)**

$$\begin{aligned}
\operatorname{RD}\mathopen{}\left(z\right)\mathclose{} &= {\pi\mathopen{}\left(1, z\right)\mathclose{}} - {\pi\mathopen{}\left(0, z\right)\mathclose{}}
\\
\operatorname{RR}\mathopen{}\left(z\right)\mathclose{} &= \frac{{\pi\mathopen{}\left(1, z\right)\mathclose{}}}{{\pi\mathopen{}\left(0, z\right)\mathclose{}}}
\end{aligned}
\tag{4.79}$$

**[Observed marginal risk](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-risk)** (the second form is [Theorem: The observed marginal risk is a conditional expectation](../chapters/odds-ratio-alternatives.llms.md#thm-observed-marginal-risk))

$$\begin{aligned}
{\pi\mathopen{}\left(a\right)\mathclose{}}
&= {{\Pr\mathopen{}\left(Y= 1 \mid A= a\right)\mathclose{}}}
\\
&= {{\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}} \mid A= a\right]\mathclose{}}}
\end{aligned}
\tag{4.80}$$

**[Potential mean](../chapters/odds-ratio-alternatives.llms.md#def-potential-mean)**

$$\mu_{a} = {\mathbb{E}\mathopen{}\left[Y^{a}\right]\mathclose{}}
\tag{4.81}$$

**[Causal marginal risk](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-risk)** (the second form is [Theorem: The causal marginal risk is an expectation over the whole population](../chapters/odds-ratio-alternatives.llms.md#thm-causal-marginal-risk))

$$\begin{aligned}
\pi_{a}
&= {\Pr\mathopen{}\left(Y^{a} = 1\right)\mathclose{}}
\\
&= {\mathbb{E}\mathopen{}\left[{\pi\mathopen{}\left(a, Z\right)\mathclose{}}\right]\mathclose{}}
\end{aligned}
\tag{4.82}$$

**No confounding: observed = causal** ([cor](../chapters/odds-ratio-alternatives.llms.md#cor-observed-equals-causal); the two [estimands](https://morrison-lab.github.io/sds/estimation.html#def-estimand) are contrasted in [rem](../chapters/odds-ratio-alternatives.llms.md#rem-observed-vs-causal-marginal-risk))

$$\mathopen{}\left(Z \perp\!\!\!\perp A\right)\mathclose{} \implies \mathopen{}\left({\pi\mathopen{}\left(a\right)\mathclose{}} = \pi_{a}\right)\mathclose{}
\tag{4.83}$$

**[G-computation](../chapters/odds-ratio-alternatives.llms.md#def-g-computation)** [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) ([consistent](https://morrison-lab.github.io/sds/estimator-properties.html#def-consistent) for $\pi_{a}$ by [Theorem: G-computation is consistent for the causal marginal risk](../chapters/odds-ratio-alternatives.llms.md#thm-g-computation-consistency))

$$\begin{aligned}
\hat{\pi}_{a} &= \frac{1}{n} \sum_{i=1}^n\hat{\pi}_{a, i}
\\
\hat{\pi}_{a, i} &= {\hat{\pi}\mathopen{}\left(a, z_i\right)\mathclose{}}
\end{aligned}
\tag{4.84}$$

**[Predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-predictive-margins)** over a set $S$ of [observations](https://morrison-lab.github.io/sds/exploratory-descriptive.html#def-observation)

$${\widehat{\operatorname{PM}}\mathopen{}\left(a\mid S\right)\mathclose{}} = \frac{1}{\mathopen{}\left|S\right|\mathclose{}}\sum_{i\in S} \hat{\pi}_{a, i}
\tag{4.85}$$

**[Full-sample predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-full-sample-predictive-margin)** (consistent for $\pi_{a}$ by [Corollary: Full-sample predictive margin estimates the causal marginal risk](../chapters/odds-ratio-alternatives.llms.md#cor-full-sample-pm))

$$\begin{aligned}
{\widehat{\operatorname{PM}}\mathopen{}\left(a\right)\mathclose{}}
&= \frac{1}{n} \sum_{i=1}^n\hat{\pi}_{a, i}
\\
&= \hat{\pi}_{a}
\end{aligned}
\tag{4.86}$$

**[Exposed-subgroup predictive margin](../chapters/odds-ratio-alternatives.llms.md#def-subgroup-predictive-margin)** (consistent for ${\pi\mathopen{}\left(a\right)\mathclose{}}$ by [Theorem: Exposed-subgroup predictive margin estimates the observed marginal risk](../chapters/odds-ratio-alternatives.llms.md#thm-subgroup-pm); exactly ${{\bar{Y}}_{a}}$ by [Lemma: The exposed-subgroup predictive margin is the observed proportion of events](../chapters/odds-ratio-alternatives.llms.md#lem-subgroup-pm-proportion))

$$\begin{aligned}
\hat{\pi}_{a}(a)
&= \frac{1}{{n_{a}}} \sum_{i : A_i = a} \hat{\pi}_{a, i}
\\
&= {{\bar{Y}}_{a}}
\end{aligned}
\tag{4.87}$$

**[Observed marginal risk difference](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-rd)** and **[observed marginal risk ratio](../chapters/odds-ratio-alternatives.llms.md#def-observed-marginal-rr)**

$$\begin{aligned}
\operatorname{OMRD}&= {\pi\mathopen{}\left(1\right)\mathclose{}} - {\pi\mathopen{}\left(0\right)\mathclose{}}
\\
\operatorname{OMRR}&= \frac{{\pi\mathopen{}\left(1\right)\mathclose{}}}{{\pi\mathopen{}\left(0\right)\mathclose{}}}
\end{aligned}
\tag{4.88}$$

**[Causal marginal risk difference](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-rd)** and **[causal marginal risk ratio](../chapters/odds-ratio-alternatives.llms.md#def-causal-marginal-rr)**

$$\begin{aligned}
\operatorname{CMRD}&= \pi_{1} - \pi_{0}
\\
\operatorname{CMRR}&= \frac{\pi_{1}}{\pi_{0}}
\end{aligned}
\tag{4.89}$$

**Bootstrap SE and CI for marginal contrasts** ([def](../chapters/odds-ratio-alternatives.llms.md#def-bootstrap-marginal-rd); see [Bootstrap Confidence Intervals](https://morrison-lab.github.io/sds/bootstrap.html#sec-bootstrap-ci) and [exm](../chapters/odds-ratio-alternatives.llms.md#exm-wcgs-marginal-rd)): resample the data with replacement $B$ times; refit the logistic model and recompute the marginal contrast on each resample; the bootstrap SE is the [standard deviation](https://morrison-lab.github.io/pds/variance-covariance.html#def-sd) of the $B$ estimates, and a 95% percentile CI uses their 2.5th and 97.5th percentiles.

**Collapsibility** ([def](../chapters/odds-ratio-alternatives.llms.md#def-collapsibility)): an [estimand](https://morrison-lab.github.io/sds/estimation.html#def-estimand) $\theta$ is [collapsible](../chapters/odds-ratio-alternatives.llms.md#def-collapsibility) over $Z$ if $$\theta= {\mathbb{E}\mathopen{}\left[\theta(Z)\right]\mathclose{}}
\tag{4.90}$$

[Risk differences](../chapters/binary-outcome-associations.llms.md#def-RD) are collapsible; [risk ratios](../chapters/binary-outcome-associations.llms.md#def-RR) and [odds ratios](../chapters/binary-outcome-associations.llms.md#def-OR) are not collapsible in general ([thm](../chapters/odds-ratio-alternatives.llms.md#thm-collapsibility); counterexample in [exm](../chapters/odds-ratio-alternatives.llms.md#exm-collapsibility)).

## 4.2 Survival analysis

### 4.2.1 Probability distribution functions

[Table 4.1](#tbl-surv-dist-fns) lists the [functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) and their symbols.

> **NOTE:**
>
> | Name | Symbols | Definition |
> |:---|----|----|
> | [Probability density function (PDF)](https://morrison-lab.github.io/pds/random-variables.html#def-pdf) | $\mathbb{f}(t), {\mathbb{p}\mathopen{}\left(t\right)\mathclose{}}$ | ${\mathbb{p}\mathopen{}\left(T = t\right)\mathclose{}}$ |
> | [Cumulative distribution function (CDF)](https://morrison-lab.github.io/pds/cumulative-distributions.html#def-cdf) | $\mathbb{F}(t), \mathbb{P}(t)$ | ${\Pr\mathopen{}\left(T \le t\right)\mathclose{}}$ |
> | [Survival function](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) | $\mathbb{S}(t), \bar{\mathbb{F}}(t)$ | ${\Pr\mathopen{}\left(T > t\right)\mathclose{}}$ |
> | [Hazard function](../chapters/intro-to-survival-analysis.llms.md#def-hazard) | ${\mathbb{h}}(t), \lambda(t)$ | ${{\mathbb{p}\mathopen{}\left(T = t \mid T \ge t\right)\mathclose{}}}$ |
> | [Cumulative hazard function](../chapters/intro-to-survival-analysis.llms.md#def-cuhaz) | ${\mathbb{H}}(t), \Lambda(t)$ | $\int_{u=-\infty}^t {\mathbb{h}}(u)du$ |
> | [Log-hazard function](../chapters/proportional-hazards-models.llms.md#def-loghaz) | $\eta(t)$ | ${\operatorname{log}\mathopen{}\left\{{\mathbb{h}}(t)\right\}\mathclose{}}$ |
>
> Table 4.1: [Functions](https://morrison-lab.github.io/mcs/chapters/functions.html#def-function) that describe the [distribution](https://morrison-lab.github.io/pds/random-variables.html#def-distribution) of a [survival time](../chapters/intro-to-survival-analysis.llms.md#def-surv-fn) $T$.

### 4.2.2 Diagram of survival distribution function relationships

$$\mathbb{f}(t)
\xleftarrow[\mathbb{S}(t){\mathbb{h}}(t)]{-S'(t)}
\mathbb{S}(t)
\xleftarrow[]{{\operatorname{exp}\mathopen{}\left\{-{\mathbb{H}}(t)\right\}\mathclose{}}}
{\mathbb{H}}(t)
\xleftarrow[]{\int_{u=0}^t {\mathbb{h}}(u)du}
{\mathbb{h}}(t)
\xleftarrow[]{{\operatorname{exp}\mathopen{}\left\{\eta(t)\right\}\mathclose{}}}
\eta(t)$$

$$\mathbb{f}(t)
\xrightarrow[\int_{u=t}^\infty \mathbb{f}(u)du]{\mathbb{f}(t)/{\mathbb{h}}(t)}
\mathbb{S}(t)
\xrightarrow[-\log{\mathbb{S}(t)}]{}
{\mathbb{H}}(t)
\xrightarrow[{\mathbb{H}}'(t)]{}
{\mathbb{h}}(t)
\xrightarrow[{\operatorname{log}\mathopen{}\left\{{\mathbb{h}}(t)\right\}\mathclose{}}]{}
\eta(t)$$

### 4.2.3 Survival likelihood contributions, assuming non-informative censoring

$$\begin{aligned}
\mathcal{L}_T(y, d)
&= \mathbb{f}_T(y)^d \cdot\mathbb{S}_T(y)^{1-d}
\\
&= \mathbb{S}_T(y) \cdot{\mathbb{h}}_T(y)^d
\end{aligned}
\tag{4.91}$$

### 4.2.4 Nonparametric time-to-event distribution estimators

$$\hat{{\mathbb{h}}}_i = \frac{d_i}{r_i} \tag{4.92}$$

$$\begin{aligned}
\hat{\kappa}_i
&= 1 - \hat{{\mathbb{h}}}_i
&& \text{(one minus the estimated hazard)}
\\ &= 1 - \frac{d_i}{r_i} % <!-- check-macro-expansions: allow: one minus a probability, not a deviation -->
&& \text{(substitute the estimated hazard)}
\\ &= \frac{r_i - d_i}{r_i}
&& \text{(use the common denominator } r_i \text{)}
\end{aligned}
\tag{4.93}$$

$${\mathop{\hat{\mathbb{S}}}\nolimits_{\text{KM}}\mathopen{}\left(t\right)\mathclose{}} = \prod_{t_i \le t} \hat{\kappa}_i \tag{4.94}$$

$$\hat{{\mathbb{H}}}_{NA}(t) \stackrel{\text{def}}{=}\sum_{{\mathopen{}\left\{i:\ t_i \le t\right\}\mathclose{}}}\hat{{\mathbb{h}}}_i \tag{4.95}$$

### 4.2.5 Proportional hazards model structure

[Table 4.2](#tbl-ph-model-formulas) lists the parts of the model.

> **NOTE:**
>
> | Formula | Description |
> |:---|:---|
> | ${{\mathbb{h}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{h}}_0}\mathopen{}\left(t\right)\mathclose{}}\cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ | [Proportional hazards assumption](../chapters/proportional-hazards-models.llms.md#def-pha) |
> | ${{\mathbb{H}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}\cdot{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}}$ | [Cumulative hazard factorization](../chapters/proportional-hazards-models.llms.md#thm-ph-cuhaz) |
> | ${\eta\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {{\eta_0}\mathopen{}\left(t\right)\mathclose{}} + \Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}$ | [Log-hazard decomposition](../chapters/proportional-hazards-models.llms.md#thm-loghaz-decomp) |
> | $\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} = \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ | [Linear predictor](../chapters/Intro-to-GLMs.llms.md#def-linear-predictor) |
> | $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}} = \beta_1 x_1 + \cdots + \beta_p x_p$ | The same [dot product](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-dot-product), written out |
> | ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{}\right\}\mathclose{}}$ | [Hazard multiplier](../chapters/proportional-hazards-models.llms.md#def-risk-score) |
> | $\text{ϙ}_{{\mathbb{h}}}(t| \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}) \stackrel{\text{def}}{=}\frac{{\mathbb{h}}(t|\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}})}{{\mathbb{h}}(t|\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}})}$ | [Hazard ratio definition](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) |
> | ${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\Delta\eta\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}\right)\mathclose{} - \Delta\eta\mathopen{}\left(\mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}\right\}\mathclose{}}$ | [Hazard ratio](../chapters/intro-to-survival-analysis.llms.md#def-hazard-ratio) from two linear predictors |
> | ${\text{ϙ}_{{\mathbb{h}}}\mathopen{}\left(t \mid\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}: \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}- \mathord{{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}^*}}\right)\mathclose{} \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$ | [Hazard ratio formula](../chapters/proportional-hazards-models.llms.md#thm-hazard-ratio-ph) |
>
> Table 4.2: Formulas of the [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model).

### 4.2.6 Proportional hazards model partial likelihood formula:

> **NOTE:**
>
> **Definition 4.1 (Partial likelihood contribution)**
>
> Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) holds, and that its [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) is $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$. Suppose also that no two subjects in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set) have the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) at the same time. Let $t_1, \dots, t_K$ be the times of the events, in increasing order. For each time $t_i$:
>
> - $(i)$ is the subject who has the event at $t_i$;
> - ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$ is the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $t_i$;
> - ${\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k \cdot \mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right\}\mathclose{}}$ is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) of subject $k$.
>
> The **partial likelihood contribution** of time $t_i$ is the risk score of the subject who has the event then, divided by the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) risk score of the risk set [\[3, p. 257\]](#ref-klein2003survival):
>
> $$\mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \stackrel{\text{def}}{=}
> \frac{{{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_{(i)}\right)\mathclose{}}}}}}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\theta_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}} % <!-- check-index-parens: allow: (i) marks the subject who fails at t_i, as in def-ph-partial-lik-contribution -->
> \tag{4.96}$$

> **NOTE:**
>
> **Definition 4.2 (Partial likelihood, Cox partial likelihood)**
>
> Suppose that a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model) with [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ holds, and that $K$ subjects have the [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event), all at different times. The **partial likelihood**, also called the **Cox partial likelihood**, is the product of the [partial likelihood contributions](#def-ph-partial-lik-contribution) $\mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}$ of the $K$ times [\[3, p. 253\]](#ref-klein2003survival):
>
> $$\mathcal{L}^*\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{} \stackrel{\text{def}}{=}\prod_{i=1}^{K} \mathcal{L}^*_i\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}\right)\mathclose{}
> \tag{4.97}$$

### 4.2.7 Proportional hazards model baseline cumulative hazard estimator:

> **NOTE:**
>
> **Definition 4.3 (Breslow estimator of the baseline cumulative hazard, Breslow’s estimator)**
>
> Let $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$ be the [estimate](https://morrison-lab.github.io/sds/estimation.html#def-estimate) of the [coefficient](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-linear-combination) [vector](https://morrison-lab.github.io/lads/linear-algebra-vectors.html#def-column-vector) $\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}$ of a [proportional hazards model](../chapters/proportional-hazards-models.llms.md#def-ph-model). For each distinct [event](https://morrison-lab.github.io/pds/probability-basics.html#def-event) time $t_i$ in the [data](https://morrison-lab.github.io/sds/model-validation.html#def-data-set):
>
> - $d_i$ is the [number of events](https://morrison-lab.github.io/sds/data.html#def-count) at $t_i$;
> - ${\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}$ is the [risk set](../chapters/nonparametric-survival-analysis.llms.md#def-risk-set) at $t_i$, the subjects still [under observation](../chapters/nonparametric-survival-analysis.llms.md#def-delayed-entry-risk-set) just before $t_i$;
> - ${\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}} = {\operatorname{exp}\mathopen{}\left\{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k \cdot \hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}\right\}\mathclose{}}$ is the [risk score](../chapters/proportional-hazards-models.llms.md#def-risk-score) of subject $k$ at $\hat{\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{\beta}}\vphantom{\beta}}}$.
>
> The **Breslow estimator**, also called **Breslow’s estimator**, is the [estimator](https://morrison-lab.github.io/sds/estimation.html#def-estimator) of the [baseline cumulative hazard](../chapters/proportional-hazards-models.llms.md#def-base-cuhaz) ${{{\mathbb{H}}_0}\mathopen{}\left(t\right)\mathclose{}}$ that adds up, over the event times up to and including $t$, the number of events divided by the [total](https://morrison-lab.github.io/mds/algebra-sums.html#def-summation) risk score of the risk set [\[3, p. 283\]](#ref-klein2003survival):
>
> $${{\color{teal}{{{\hat{{\mathbb{H}}}_0}\mathopen{}\left(t\right)\mathclose{}}}}} \stackrel{\text{def}}{=}
> \sum_{t_i \le t} \frac{d_i}{\sum_{k \in {\mathcal{R}\mathopen{}\left(t_i\right)\mathclose{}}} {{\color{red}{{\hat{\theta}_{{\mathbb{h}}}\mathopen{}\left(\mathord{\smash[b]{\underset{\raise.3ex\hbox{$\scriptstyle\sim$}}{x}}\vphantom{x}}_k\right)\mathclose{}}}}}}
> \tag{4.98}$$

Back to top

## References

\[1\]

H. Akaike, “A new look at the statistical model identification,” *IEEE Transactions on Automatic Control*, vol. 19, no. 6, pp. 716–723, 1974, Available: <https://doi.org/10.1109/TAC.1974.1100705>

\[2\]

G. Schwarz, “Estimating the dimension of a model,” *The Annals of Statistics*, vol. 6, no. 2, pp. 461–464, 1978, Available: <https://doi.org/10.1214/aos/1176344136>

\[3\]

J. P. Klein and M. L. Moeschberger, *Survival analysis: Techniques for censored and truncated data*, vol. 1230. Springer, 2003. Available: <https://link.springer.com/book/10.1007/b97377>
