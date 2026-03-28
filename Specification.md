# Inflation & Compounding Calculator — Specification

## Purpose

A desktop application built with Godot 4 that helps users model the real and nominal growth of money over time across multiple concurrent investment strategies. Each strategy is independently configurable with its own return rate, inflation rate, time horizon, and monthly contributions. A shared chart and summary bar display aggregate results.

---

## Core Concepts

### Nominal Value
The raw end value of the money body without any inflation correction.

### Real Value
The end value expressed in today's purchasing power — deflated month-by-month by the applicable inflation rate.

### Body of Money (Principal)
The starting amount of money in a given scenario.

### Scenario
A single investment strategy with its own inputs, flags, and independently calculated results.

---

## Input Fields (per Scenario)

| Field | Type | Default | Description |
|---|---|---|---|
| **Scenario Name** | Text | "Scenario N" | User-defined label for this strategy |
| **Starting Principal** | Number ≥ 0 | 0 | Initial amount of money |
| **Annual Return Rate (%)** | Number ≥ 0 | 0 | Yearly percentage gain; active only when *Apply Compounding* is enabled |
| **Annual Inflation Rate (%)** | Number ≥ 0 | 0 | Yearly percentage of purchasing-power erosion; active only when *Apply Inflation* is enabled |
| **Duration — Years** | Integer ≥ 0 | 0 | Number of full years to simulate |
| **Duration — Months** | Integer 0–11 | 0 | Additional months on top of years |
| **Monthly Contribution** | Number (any) | 0 | Flat amount added to the body at the start of each month (can be negative to simulate withdrawals) |
| **Apply Compounding** | Boolean flag | OFF | Enables monthly compounding of the Annual Return Rate |
| **Apply Inflation** | Boolean flag | OFF | Enables monthly inflation deflation of the Real Value |

All fields accept zero or empty values. The simulation still runs and produces meaningful output (e.g. a scenario with only a principal and no rates simply returns the same principal plus all contributions).

---

## Calculation Logic

All calculations are performed **month-by-month** for the full duration (`years × 12 + months` total steps). No annual-only shortcuts are used — rates are converted to monthly equivalents before the loop begins.

### Rate Conversion

```
monthly_return_rate    = (1 + annual_return / 100)^(1/12) − 1
monthly_inflation_rate = (1 + annual_inflation / 100)^(1/12) − 1
```

### Monthly Simulation Loop

```
Initialize:
    nominal_body     = starting_principal
    real_body        = starting_principal
    total_contributed = starting_principal

For each month i in [1 .. total_months]:
    1. Add monthly contribution (beginning-of-month):
           nominal_body      += monthly_contribution
           real_body         += monthly_contribution
           total_contributed += monthly_contribution

    2. Apply compounding (if Apply Compounding is ON):
           nominal_body *= (1 + monthly_return_rate)
           real_body    *= (1 + monthly_return_rate)

    3. Deflate by inflation (if Apply Inflation is ON) — affects Real only:
           real_body /= (1 + monthly_inflation_rate)

    4. Record nominal_body and real_body for chart series at month i
```

### Computed Outputs (per Scenario)

| Output | Formula |
|---|---|
| **Nominal End Value** | `nominal_body` after all months |
| **Real End Value** | `real_body` after all months |
| **Total Contributed** | `starting_principal + monthly_contribution × total_months` |
| **Net Gain** | `nominal_end − total_contributed` |
| **Monthly Series** | Array of `(nominal, real)` pairs for each month, used by chart |

---

## Multi-Scenario Layout

- All scenarios are displayed simultaneously in a **vertically scrollable list** of cards.
- Each card has a distinct accent color on its left border for visual differentiation.
- Scenarios can be added via the **"+ Add Scenario"** button and removed individually via their **"×"** button.
- There is no fixed limit on the number of scenarios.

---

## Growth Chart

- A **fixed-height line chart** is always visible below the scenario list and above the Total Summary Bar.
- Each scenario contributes **one line** to the chart, using its accent color.
- A toggle button switches the chart between **Nominal** and **Real** value series.
- The X-axis represents time in months, labelled at year boundaries (Y0, Y1, …).
- The Y-axis displays the body of money, labelled with abbreviated numbers (K, M).
- A legend maps each line to its scenario name.

---

## Total Summary Bar

- Pinned to the **bottom** of the application window; does not scroll.
- Displays the **sum** across all active scenarios of:
  - Nominal End Value
  - Real End Value
  - Total Contributed

---

## CSV Export

- The **"⬇ Export CSV"** button copies a CSV to the clipboard.
- Format: `Scenario, Month, Nominal Value, Real Value`
- One row per scenario per month (including month 0 = starting state).
- A success notification ("CSV copied to clipboard!") is briefly shown.

---

## UI / Visual Design

- **Theme**: Dark mode — deep navy/charcoal backgrounds, subtle panel borders, teal accent totals bar.
- **Scenario colors**: Cycled from a palette of 8 distinct colors (blue, mint, amber, coral, violet, cyan, pink, lime).
- **Disabled inputs**: Return Rate and Inflation Rate inputs are visually dimmed (40% opacity) when their respective flags are OFF.
- **Real-time updates**: All results and the chart update immediately on every input change — no "Calculate" button.
- **Responsive**: Horizontal scroll is disabled; the UI adapts to window width.

---

## Flag Interaction Rules

| Flag | Effect when OFF | Effect when ON |
|---|---|---|
| **Apply Compounding** | Annual Return Rate input is dimmed and ignored | Return Rate applied monthly to both Nominal and Real bodies |
| **Apply Inflation** | Inflation Rate input is dimmed and ignored; Real = Nominal | Inflation Rate applied monthly, deflating Real body only |
