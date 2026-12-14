# PS2: What Is the Probability of Beating a Benchmark?

*CHEME 5660 · Cornell University · Fall 2026 · Advanced track · Julia*

If I buy Apple (AAPL) shares at the end of 2025, what is the probability that selling them 21, 63 or 126 trading days later beats a 5% risk-free benchmark? This problem set answers that question with two price models fitted to 2025 data (a binomial lattice and geometric Brownian motion), then checks the forecasts against what actually happened in 2026.

## What I implemented (`src/Advanced.jl`)

| Function | What it does |
|:--|:--|
| `estimate_lattice` | Estimates the up/down factors `u`, `d` and the up-move probability `p` from daily price changes |
| `build_lattice` | Builds the recombining binomial price tree |
| `lattice_probability` | Probability that the terminal price beats the benchmark under the lattice |
| `estimate_gbm` | Estimates the GBM drift `μ` and volatility `σ` |
| `gbm_probability` | Closed-form probability of beating the benchmark under GBM |
| `observed_outcome` | Scaled NPV of the trade actually realized in 2026 |

## Key results

Fitted on 249 daily AAPL changes in 2025: `p` = 0.550, `μ_g` = 10.97%/yr, `σ` = 26.40%/√yr.

| Holding period | Lattice P(beat) | GBM P(beat) | Observed scaled NPV | Beat? |
|:--:|--:|--:|--:|:--:|
| 21 days | 51.2% | 52.6% | −2.5% | No |
| 63 days | 61.7% | 54.5% | −7.6% | No |
| 126 days | 62.9% | 56.4% | +11.8% | Yes |

- **Why the models disagree.** The lattice allows only one up size and one down size, which compresses the spread of daily moves (implied volatility about 17% against 26% for GBM). That puts more probability above the benchmark.
- **Median vs mean.** With `μ` = 8% and `σ` = 30%, the probability of beating 5% over 63 days is below 50% (49.0%), yet the expected scaled NPV is positive (+0.75%). The gap `σ²/2` comes from the right skew of the lognormal distribution. A positive expected value driven by a few large gains is not, on its own, a good reason to trade.

The full analysis is in [`responses/Advanced.md`](responses/Advanced.md).

## Repository layout

```
src/Advanced.jl          my implementation
responses/Advanced.md    full written analysis (3 questions)
results/                 benchmark comparison, terminal nodes, advanced results
data/                    AAPL daily prices, 2025 and 2026
ASSIGNMENT.md            original assignment statement
```

## Run it

Requires Julia 1.12.

```bash
julia --project=. --startup-file=no -e 'using Pkg; Pkg.instantiate()'
julia --project=. --startup-file=no check_submission.jl
```

All 27 public tests pass.

## Credits

Assignment, data, support code, tests and the `VLQuantitativeFinancePackage` are by Prof. Jeffrey Varner (Varner Lab, Cornell), released under the MIT license (see `LICENSE`). My contribution is the implementation in `src/Advanced.jl` and the analysis in `responses/Advanced.md`.
