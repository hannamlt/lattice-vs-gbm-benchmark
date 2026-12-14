# PS2 Advanced: Complete the four shared functions and the two GBM functions.
# Keep the function names, arguments, return types, and docstrings.
# The checker supplies valid inputs. You do not need to add input checks.
# Save your code, then run from the PS2 folder:
# julia --project=. --startup-file=no check_submission.jl
# This command runs the tests, calls your functions with the supplied data,
# and prints the financial report. No separate report call is needed.

"""
    estimate_lattice(prices::Vector{Float64}, dt::Float64) -> NamedTuple

Estimate the two daily price factors and the probability of an up move.

### Arguments

- `prices`: Daily prices in USD/share, ordered from oldest to newest. The
  supplied prices are positive and include both increases and decreases.
- `dt`: Time between observations in trading years; daily data use `1/252`.

### Returns

A named tuple `(u=u, d=d, p=p)` with three unitless entries:

- `u`: Average price factor on days when the price rises.
- `d`: Average price factor on days when the price falls.
- `p`: Fraction of daily price changes that are positive.

A price factor is the new price divided by the previous price.

### Method

Store the result of `log_growth_matrix(prices; Δt=dt, risk_free_rate=0.0)`
in `growth`. Then call
`(RealWorldBinomialProbabilityMeasure())(growth; Δt=dt)` to get `(u, d, p)`.

The growth rates are expressed per trading year. Apply the benchmark only
when computing NPV.

Include zero changes in the total number of changes used to compute `p`.
Exclude zero changes when computing `u` and `d`.
"""
function estimate_lattice(prices::Vector{Float64}, dt::Float64)::NamedTuple
    # Daily log growth rates, expressed per trading year (one fewer than the prices)
    growth = log_growth_matrix(prices; Δt=dt, risk_free_rate=0.0);

    # Real-world measure: mean up factor, mean down factor, fraction of up moves
    (u, d, p) = (RealWorldBinomialProbabilityMeasure())(growth; Δt=dt);

    return (u=u, d=d, p=p);
end

"""
    build_lattice(parameters::NamedTuple, initial_price::Float64, days::Int)
        -> MyBinomialEquityPriceTree

Build a lattice of prices and probabilities from the purchase day through the sale day.

### Arguments

- `parameters`: The unitless entries `u`, `d`, and `p` from `estimate_lattice`.
- `initial_price`: Purchase price in USD/share.
- `days`: Positive whole number of trading days from purchase to sale.

### Returns

A `MyBinomialEquityPriceTree` with one step per trading day. Day 0 has one
purchase node; day `days` has `days + 1` possible sale prices. Each node stores
a `price` in USD/share and the total `probability` of all paths reaching it.

### Method

Set `model = build(MyBinomialEquityPriceTree, parameters)`, then call
`populate(model; Sₒ=initial_price, h=days)`. Return the completed model.
The keyword `Sₒ` ends with a subscript letter o; copy it if needed.

Read node numbers from `model.levels[day]` and each node's values from
`model.data[node_number]`.
"""
function build_lattice(parameters::NamedTuple, initial_price::Float64,
    days::Int)::MyBinomialEquityPriceTree
    # Create the lattice model from the fitted factors and up-move probability
    model = build(MyBinomialEquityPriceTree, parameters);

    # Fill in node prices and path probabilities from day 0 through the sale day
    model = populate(model; Sₒ=initial_price, h=days);

    return model;
end

"""
    lattice_probability(model::MyBinomialEquityPriceTree, days::Int,
        benchmark::Float64, dt::Float64) -> Float64

Calculate the probability of beating the benchmark on the scheduled sale day.

### Arguments

- `model`: A lattice containing the prices and probabilities through day `days`.
- `days`: Positive whole number of trading days from purchase to sale.
- `benchmark`: Continuously compounded rate; `0.05` means 5% per trading year.
- `dt`: Length of one trading day, measured in trading years.

### Returns

The sum of the probabilities of sale-day nodes with scaled NPV strictly
above zero. Return `0.0` if no sale-day price beats the benchmark. A price
that exactly matches the benchmark does not count as success.

### Method

Read the purchase price from the single node listed in `model.levels[0]` and
store it in `initial_price`. Set `T = days * dt`. For each node number in
`model.levels[days]`, read `node = model.data[node_number]` and compute
`rho = (node.price / initial_price) * exp(-benchmark * T) - 1`.
Add `node.probability` only when `rho > 0`.

### Notes

The package rounds prices and probabilities to ten significant digits.
Use these stored values without rounding them again. The checks allow small
rounding errors in probability sums. Only the scheduled sale-day price counts.
"""
function lattice_probability(model::MyBinomialEquityPriceTree, days::Int,
    benchmark::Float64, dt::Float64)::Float64
    # Purchase price from the single day-0 node; holding time in trading years
    initial_price = model.data[only(model.levels[0])].price;
    T = days * dt;

    # Add the probabilities of sale-day nodes that strictly beat the benchmark
    probability = 0.0;
    for node_number in model.levels[days]
        node = model.data[node_number];
        rho = (node.price / initial_price) * exp(-benchmark * T) - 1; # scaled NPV
        if rho > 0 # equality with the benchmark is not success
            probability += node.probability;
        end
    end

    return probability;
end

"""
    observed_outcome(initial_price::Float64, observed::NamedTuple, days::Int,
        benchmark::Float64, dt::Float64) -> NamedTuple

Calculate the outcome of buying at the purchase price and selling after the
specified number of trading days.

### Arguments

- `initial_price`: Positive purchase price in USD/share, supplied separately
  from the later sale observations.
- `observed`: The named tuple returned by `load_prices` for the comparison
  file. Its `dates` and `prices` vectors are ordered from oldest to newest.
  Position 1 is the first trading day after purchase; day 0 is not in this file.
- `days`: Positive whole number of trading days from purchase to sale. The
  comparison file contains at least this many observations.
- `benchmark`: Continuously compounded rate per trading year.
- `dt`: Length of one trading day, measured in trading years.

### Returns

A named tuple with these five entries:

- `sale_date`: The observed sale date, as a `Date`.
- `sale_price`: The observed sale price, in USD/share.
- `benchmark_price`: The sale price needed to match the benchmark, in USD/share.
- `scaled_npv`: The discounted sale proceeds minus the purchase cost, divided
  by the purchase cost. Return a decimal fraction; `0.01` means 1%.
- `beats_benchmark`: A Boolean that is `true` only when `scaled_npv > 0`.
  Equality with the benchmark does not count as success.

### Method

Select observation `days` from the comparison file. Count price observations,
not calendar days. Convert the holding period to trading years using
`T = days * dt`. The benchmark price is `initial_price * exp(benchmark * T)`.
Calculate the scaled NPV using the same discounting rule as in the lattice:
`(sale_price / initial_price) * exp(-benchmark * T) - 1`.

Use unrounded values for the calculations and the success comparison.
"""
function observed_outcome(initial_price::Float64, observed::NamedTuple, days::Int,
    benchmark::Float64, dt::Float64)::NamedTuple
    # Observation number `days` is the sale day (position 1 = first day after purchase)
    sale_date = observed.dates[days];
    sale_price = observed.prices[days];

    # Holding time in trading years, benchmark price, and scaled NPV
    T = days * dt;
    benchmark_price = initial_price * exp(benchmark * T);
    scaled_npv = (sale_price / initial_price) * exp(-benchmark * T) - 1;

    return (sale_date=sale_date, sale_price=sale_price, benchmark_price=benchmark_price,
        scaled_npv=scaled_npv, beats_benchmark=(scaled_npv > 0));
end

"""
    estimate_gbm(prices::Vector{Float64}, dt::Float64) -> NamedTuple

Estimate the mean growth rate, volatility parameter, and price drift for the GBM model.

### Arguments

- `prices`: At least three positive prices in USD/share, ordered from oldest to newest.
- `dt`: Time between observations in trading years.

Use the same price history and time step as in the lattice model.

### Returns

A named tuple `(mu_g=mu_g, sigma=sigma, mu=mu)` with three entries:

- `mu_g`: Mean growth rate, in 1/year.
- `sigma`: Volatility parameter, in 1/sqrt(year); it controls how widely prices vary.
- `mu`: Price drift, in 1/year; it sets the rate at which the average price grows.

In these units, a year means a trading year.

### Method

Use the method from L4b. Store the result of
`log_growth_matrix(prices; Δt=dt, risk_free_rate=0.0)` in `growth`.
These are daily growth rates expressed per trading year. Then calculate:

- `mu_g = mean(growth)`.
- `sigma = std(growth) * sqrt(dt)`.
- `mu = mu_g + sigma^2 / 2`.

Use `std(growth)` with its default settings. It uses one less than the number
of growth rates in the denominator. The probability calculation uses `mu_g`;
the expected NPV calculation uses `mu`.
"""
function estimate_gbm(prices::Vector{Float64}, dt::Float64)::NamedTuple
    # Daily log growth rates, expressed per trading year
    growth = log_growth_matrix(prices; Δt=dt, risk_free_rate=0.0);

    # Mean growth rate, annualized volatility, and price drift (L4b)
    mu_g = mean(growth);
    sigma = std(growth) * sqrt(dt); # std of annualized rates times sqrt(dt) gives 1/sqrt(year)
    mu = mu_g + sigma^2 / 2;

    return (mu_g=mu_g, sigma=sigma, mu=mu);
end

"""
    gbm_probability(parameters::NamedTuple, days::Int,
        benchmark::Float64, dt::Float64) -> Float64

Calculate the GBM probability of beating the benchmark on the sale day.

### Arguments

- `parameters`: A named tuple with the mean growth rate `mu_g` in 1/year
  and the volatility parameter `sigma` in 1/sqrt(year). Here, a year means a
  trading year. The volatility parameter must be zero or positive. The `mu`
  entry is not used.
- `days`: Positive whole number of trading days from purchase to sale.
- `benchmark`: Continuously compounded rate; `0.05` means 5% per trading year.
- `dt`: Length of one trading day, measured in trading years.

### Returns

The probability that the scaled NPV is strictly above zero, expressed as a
value from 0 to 1. A value of zero for the scaled NPV does not count as success.

### Method

For `parameters.sigma > 0`, set `T = days * dt` and compute
`z = (benchmark - parameters.mu_g) * sqrt(T) / parameters.sigma`.
Return `ccdf(Normal(), z)`, the standard normal probability above `z`.

For `parameters.sigma == 0`, return `1.0` if `parameters.mu_g > benchmark`
and `0.0` otherwise, including when the mean growth rate equals the
benchmark rate. No price simulation is needed.
"""
function gbm_probability(parameters::NamedTuple, days::Int,
    benchmark::Float64, dt::Float64)::Float64
    # Zero volatility: the outcome is deterministic, and equality is not success
    if parameters.sigma == 0
        return parameters.mu_g > benchmark ? 1.0 : 0.0;
    end

    # ln(S_T/S_0) ~ Normal(mu_g*T, sigma^2*T); success when it exceeds benchmark*T
    T = days * dt;
    z = (benchmark - parameters.mu_g) * sqrt(T) / parameters.sigma;

    return ccdf(Normal(), z); # standard normal probability above z
end
