# PS2 Advanced questions

Set [TRACK.txt](../TRACK.txt) to `advanced`. Complete the six functions in
[src/Advanced.jl](../src/Advanced.jl), returning the values specified in their
docstrings. Before reading the benchmark-comparison results, write the
prediction requested in Question 2d. Save your code, then run this command
in a terminal in the PS2 folder:

```text
julia --project=. --startup-file=no check_submission.jl
```

**The checker automatically calls your functions and prints the financial
report after the test results.** You do not need a separate report command.
Look for **PS2 financial results** in the terminal and use those values to
answer the questions below. The report includes the observed outcomes returned
by your `observed_outcome` function. If a calculation shows `UNAVAILABLE`,
finish or fix the relevant function, save your code, and rerun the command.

Explain your reasoning in your own words. In the Markdown source editor,
replace each TODO with all parts of that answer. Keep your answer between
its matching `<!-- answer-N:start -->` and `<!-- answer-N:end -->` markers;
do not change their question numbers. The markers are hidden in the rendered
preview. Complete only this track's response file. Save your answers and
rerun the checker before submitting.

Report prices in USD/share and probabilities and scaled NPVs as percentages.
Report $u$ and $d$ as unitless price factors, $\mu_g$ and $\mu$ as percentages
per trading year, and $\sigma$ as a percentage per square root of a trading
year. Four decimal places are enough.

## 1. What did the models predict, and what happened?

Use the financial report's model estimates, forecast probabilities, and
observed outcomes. The checker calls your functions with the 2025 AAPL prices
to estimate the models and the 2026 prices to calculate the observed outcomes.
Organize your answer into the following three parts.

**a. Report the model estimates.** Make a table with columns for the
parameter name, estimated value, and units. Include all six parameters:

- $u$: the daily up price factor in the lattice.
- $d$: the daily down price factor in the lattice.
- $p$: the probability of an up move in one trading day in the lattice.
- $\mu_g$: the mean growth rate in the GBM model.
- $\sigma$: the volatility parameter in the GBM model.
- $\mu$: the price drift in the GBM model.

**b. Compare the forecasts with the observed trades.** First state the
purchase price and report the sale price needed to match the benchmark for
the 63-day holding period only. Then make a second table with one row for
each holding period: 21, 63, and 126 trading days. Use these columns:

- Holding period in trading days.
- Lattice probability of beating the benchmark (%).
- GBM probability of beating the benchmark (%).
- Observed sale date in 2026.
- Observed sale price (USD/share).
- Observed scaled NPV (%).
- Did the observed trade beat the benchmark? (Yes or no.)

Each row compares two model probabilities with the same observed trade.

**c. Explain the benchmark rule and the outcomes.** In one short paragraph,
explain which sale prices count as beating the benchmark and how your code
handles a sale price that exactly matches it.

Then write one sentence for each holding period stating whether the observed
trade had the more likely outcome under each model. To identify that outcome,
compare each model's forecast probability with 50%: a value above 50% favors
beating the benchmark, a value below 50% favors not beating it, and a value
of exactly 50% favors neither outcome.

<!-- answer-1:start -->
**a. Model estimates (2025 AAPL prices, 249 daily changes, $\Delta t = 1/252$).**

| Parameter | Estimated value | Units |
|:--|--:|:--|
| $u$ (daily up price factor) | 1.0104 | unitless |
| $d$ (daily down price factor) | 0.9885 | unitless |
| $p$ (probability of an up move) | 0.5502 (55.0201%) | unitless, per trading day |
| $\mu_g$ (mean growth rate) | 10.9686 | % per trading year |
| $\sigma$ (volatility parameter) | 26.4020 | % per $\sqrt{\text{trading year}}$ |
| $\mu$ (price drift) | 14.4540 | % per trading year |

**b. Forecasts versus observed trades.** The purchase price is the
December 31, 2025 price, $S_0 = 272.2992$ USD/share. For the 63-day holding
period ($T = 63/252 = 0.25$ trading year), the sale price needed to match the
5% benchmark is $S_0 e^{0.05 \times 0.25} = 275.7243$ USD/share.

| Holding period (trading days) | Lattice P(beat) (%) | GBM P(beat) (%) | Observed sale date | Observed sale price (USD/share) | Observed scaled NPV (%) | Beat benchmark? |
|:--:|--:|--:|:--:|--:|--:|:--:|
| 21 | 51.2433 | 52.6016 | 2026-02-02 | 266.5831 | −2.5063 | No |
| 63 | 61.7141 | 54.4998 | 2026-04-02 | 254.6924 | −7.6279 | No |
| 126 | 62.9059 | 56.3502 | 2026-07-06 | 312.0838 | +11.7809 | Yes |

**c. Benchmark rule and outcomes.** A trade beats the benchmark only when its
scaled NPV, $\rho = (S_T/S_0)\,e^{-g_y T} - 1$, is strictly positive, which is
equivalent to a sale price strictly above $S_0 e^{g_y T}$. A sale price that
exactly matches the benchmark gives $\rho = 0$ and is not counted as success:
both `lattice_probability` and `observed_outcome` use the strict comparison
`rho > 0`, so a node or observed trade with $\rho = 0$ is excluded.

- 21 days: both models favored beating the benchmark (51.24% and 52.60%), but
  the trade lost 2.51% relative to it, so the observed trade had the less
  likely outcome under both models.
- 63 days: both models favored beating the benchmark (61.71% and 54.50%), but
  the trade fell 7.63% short, so it again had the less likely outcome under
  both models.
- 126 days: both models favored beating the benchmark (62.91% and 56.35%),
  and the trade beat it by 11.78%, so it had the more likely outcome under
  both models.
<!-- answer-1:end -->

## 2. Why do the models give different probabilities?

Use your results from Question 1 for parts a–c. Write one short paragraph
for each. Part d uses the report's separate benchmark comparison.

**a. Explain the difference between the models.** Why can the lattice and
the GBM model give different probabilities of beating the benchmark even
though both use the same 2025 prices? Refer to the lattice's two possible
daily growth rates, implied by the price factors $u$ and $d$, and the normal
distribution of growth rates in the GBM model.

**b. Explain what the observed outcomes tell you.** If the models give similar
probabilities, does that show that their probabilities are accurate? If a
trade fails to beat the benchmark despite a forecast probability above 50%,
does that show that the forecast probability was wrong? Explain whether
these three observed trades are enough to establish which model gives more
accurate probabilities. Account for the fact that all three holding periods
start with the same purchase and share the same price history.

**c. Explain what both models leave out.** In L3a, unusually large positive
or negative growth rates occurred more often than a normal model predicts,
and large changes tended to follow other large changes. Explain how the
models' growth-rate distributions, fixed parameters, and independent daily
changes limit their ability to reproduce these two patterns.

**d. Lower the benchmark from 5% to 1%.** Keep the purchase price, 2025
parameter estimates, and 126-day holding period fixed. Change only the
continuously compounded benchmark rate, from 0.05 to 0.01 per trading year.

1. **Predict.** Before reading the comparison results, write one or two
   sentences predicting how the sale price needed to match the benchmark
   and each model's probability of beating it will change. Explain your
   reasoning. Keep this prediction even if you later revise your explanation.
2. **Read the calculation.** Run the same checker command and find
   **Question 2: benchmark comparison (5% to 1%)**. The supplied report calls
   your existing functions with both rates. You do not need to edit a rate,
   write another function, or run a different command. Copy its two rows
   into a table with the benchmark rate (% per trading year), sale price to
   match it (USD/share), lattice probability (%), successful lattice node
   count, and GBM probability (%). For each model, subtract the 5% row's
   probability from the 1% row's probability and report the change in
   **percentage points**. For example, a change from 50% to 55% is
   +5 percentage points.
3. **Explain.** Compare the results with your prediction in one short
   paragraph. Use the reported node counts to decide whether the lower
   benchmark added any lattice sale prices to the successful set. Explain
   how the lattice's discrete sale prices and the GBM model's continuous
   sale-price distribution account for the two probability changes.
   Why are the fitted parameters unchanged? Do not divide the successful
   node count by the total: the nodes need not be equally likely.

Your prediction need not be correct for full credit. We assess your initial
reasoning and your explanation of the calculated results. If you already
saw the comparison, say so and describe what you would have expected.

<!-- answer-2:start -->
**a. Why the models differ.** Both models use the same 249 daily growth
rates, but they summarize them differently. The lattice allows only two daily
growth rates, $\ln(u)/\Delta t \approx +261.2\%$ and
$\ln(d)/\Delta t \approx -290.8\%$ per trading year, with probabilities
$p$ and $1-p$. Because $u$ and $d$ are averages of the up and down factors,
every up day and every down day has the same size, so the spread of the daily
moves is compressed: the lattice implies a log-growth drift of about 12.93%
per year and a volatility of about 17.30% per $\sqrt{\text{year}}$, compared
with $\mu_g = 10.97\%$ and $\sigma = 26.40\%$ in the GBM model. The GBM model
treats the daily growth rate as normally distributed with the sample mean and
sample standard deviation, so it keeps the full dispersion of the data. A
higher implied drift and a narrower distribution put more probability above
the benchmark threshold, which is why the lattice probabilities are higher,
especially at 63 and 126 days. The lattice sale prices are also discrete, so
its probability changes in steps when a node crosses the threshold, whereas
the GBM probability changes smoothly.

**b. What the observed outcomes tell us.** Similar probabilities from the two
models do not show that either is accurate: both are fitted to the same 2025
data and share the same assumptions (fixed parameters, independent daily
changes), so they can be wrong in the same direction. A single trade that
fails despite a probability above 50% does not show that the forecast was
wrong either; a 55% forecast implies a 45% chance of failure. Each holding
period gives only one yes/no outcome, and the three trades are not
independent: they start from the same purchase on the same day and share the
same 2026 price path (the 126-day path contains the 21- and 63-day paths).
They are effectively one realization, so they cannot establish which model
gives more accurate probabilities. That would require many independent
forecasts and outcomes, for example over many start dates or many stocks,
followed by a calibration check.

**c. What both models leave out.** In L3a, AAPL's growth rates had fat tails
(large positive or negative values occurred more often than a normal model
predicts) and volatility clustering (large changes tended to follow large
changes). The lattice has only two possible daily moves of fixed size, so it
cannot generate any extreme day at all, and the GBM model's normal
distribution assigns very small probabilities to large moves, so both
understate tail events. Both models also use parameters that are fixed for the
whole holding period and assume daily changes are independent and identically
distributed. A large move today therefore does not change the probability of
a large move tomorrow, so neither model can produce calm periods followed by
turbulent periods. As a result, both models can misstate the probability of
large losses or gains over the holding period.

**d. Lower the benchmark from 5% to 1%.**

1. **Prediction (written before running the comparison).** Lowering the
   benchmark from 5% to 1% per trading year lowers the sale price needed to
   match it, from $S_0 e^{0.05 \times 0.5}$ to $S_0 e^{0.01 \times 0.5}$
   (about 2% lower). Because the fitted 2025 parameters do not depend on the
   benchmark, both probabilities of beating it should increase. I expect the
   GBM probability to rise smoothly, while the lattice probability may rise
   only if the lower threshold falls below at least one additional sale-day
   node.

2. **Calculation (126 trading days).**

| Benchmark rate (% per trading year) | Sale price to match it (USD/share) | Lattice P(beat) (%) | Successful lattice nodes (of 127) | GBM P(beat) (%) |
|:--:|--:|--:|:--:|--:|
| 5 | 279.1925 | 62.9059 | 59 | 56.3502 |
| 1 | 273.6641 | 69.4252 | 60 | 60.5259 |

Change from 5% to 1%: lattice +6.5193 percentage points; GBM +4.1757
percentage points.

3. **Explanation.** The results agree with the prediction: the price needed
to match the benchmark fell by 5.53 USD/share and both probabilities rose.
The successful node count rose from 59 to 60, so exactly one additional
sale-day price moved above the lower threshold. Because the lattice
probability is a sum over discrete nodes, the whole increase of 6.52
percentage points comes from that single node. It lies near the middle of
the binomial distribution, where node probabilities are largest, so one node
carries a large share of probability; the nodes are not equally likely. In the
GBM model, the sale price has a continuous lognormal distribution, so the
lower threshold adds the probability mass between 273.66 and 279.19
USD/share, giving a smooth increase of 4.18 percentage points. The fitted
parameters ($u$, $d$, $p$, $\mu_g$, $\sigma$) are unchanged because they are
estimated only from the 2025 prices with `risk_free_rate=0.0`; the benchmark
enters only when the scaled NPV is computed, so it changes the threshold, not
the distribution of sale prices.
<!-- answer-2:end -->

## 3. Can expected NPV be positive with less than a 50% chance of success?

Use the section of the checker's report labeled **Advanced Question 3:
separate example with assumed parameters**. This example uses the following
inputs in place of the parameters estimated from the AAPL prices:

| Input | Value |
|:--|:--|
| Price drift, $\mu$ | 0.08 per trading year |
| Volatility parameter, $\sigma$ | 0.30 per square root of a trading year |
| Benchmark rate, $g_y$ | 0.05 per trading year |
| Holding period | 63 trading days |

The rate and volatility inputs above are decimal values. Use them as written
in your calculations, then report your results in the percentage units
specified at the top of this file.

**a. Report the three results.** First calculate the mean growth rate by hand
using $\mu_g=\mu-\sigma^2/2$ and show your substitution. Take the 63-day
probability of beating the benchmark and the 63-day expected scaled NPV from
the checker's separate example. That example calls your completed
[gbm_probability](../src/Advanced.jl) function and the supplied helper for the
expected scaled NPV. Then make a table with one row for each of these three
results and columns for the quantity, value, and units.

**b. Explain why the results can occur together.** In one short paragraph,
explain why the expected scaled NPV can be positive even though the
probability of beating the benchmark is below 50%. Explain the roles of
$\mu$ and $\mu_g$ in the two calculations and how large gains in some
outcomes can affect the average.

**c. Explain what you would use to make a decision.** Would you use the
expected scaled NPV alone to decide whether to buy? Give your reason and
name one other piece of information you would want before deciding. You
do not need to calculate that extra quantity or write additional code.

<!-- answer-3:start -->
**a. Results.** Mean growth rate:
$\mu_g = \mu - \sigma^2/2 = 0.08 - (0.30)^2/2 = 0.08 - 0.045 = 0.035$,
that is, 3.5% per trading year.

| Quantity | Value | Units |
|:--|--:|:--|
| Mean growth rate, $\mu_g$ | 3.5000 | % per trading year |
| 63-day probability of beating the 5% benchmark | 49.0027 | % |
| 63-day expected scaled NPV | 0.7528 | % |

**b. Why both can hold.** The two quantities depend on different features of
the lognormal sale-price distribution. The probability of beating the
benchmark depends on the median path: $\ln(S_T/S_0)$ is normal with mean
$\mu_g T$, and since $\mu_g = 3.5\%$ is below the 5% benchmark, the median
sale price is below the benchmark price, so the probability is slightly
below 50%. The expected scaled NPV depends on the mean sale price,
$E[S_T] = S_0 e^{\mu T}$, which grows at the drift $\mu = 8\%$, above the
benchmark, so the expected scaled NPV is positive. The gap between them,
$\sigma^2/2 = 4.5\%$, comes from the right skew of the lognormal
distribution: losses are bounded (the price cannot fall below zero) while
gains are not, so a minority of outcomes with large gains pulls the average
above the benchmark even though most outcomes fall short of it.

**c. Decision.** I would not use the expected scaled NPV alone. A positive
expected value here relies on a minority of large gains, while a slight
majority of outcomes underperform the benchmark, and a single 63-day trade
yields only one outcome, not the average. Before buying, I would want a
measure of downside risk, such as the probability of losing more than a given
fraction of the purchase price or the 5% quantile (value at risk) of the
scaled NPV, together with my own risk tolerance.
<!-- answer-3:end -->
