extends Node

## Calculator — AutoLoad singleton.
## Pure computation; no UI dependencies.

const SCENARIO_COLORS: Array[Color] = [
	Color(0.29, 0.71, 0.96),  # sky blue
	Color(0.29, 0.95, 0.65),  # mint
	Color(0.98, 0.75, 0.28),  # amber
	Color(0.95, 0.42, 0.42),  # coral
	Color(0.75, 0.42, 0.95),  # violet
	Color(0.42, 0.95, 0.88),  # cyan
	Color(0.95, 0.42, 0.75),  # pink
	Color(0.75, 0.95, 0.42),  # lime
]


## Run a month-by-month simulation and return a result dictionary.
## All params are optional; missing/zero values produce valid output.
func calculate(params: Dictionary) -> Dictionary:
	var principal: float = float(params.get("principal", 0.0))
	var annual_return: float = float(params.get("annual_return", 0.0))
	var annual_inflation: float = float(params.get("annual_inflation", 0.0))
	var years: int = int(params.get("years", 0))
	var months: int = int(params.get("months", 0))
	var monthly_contribution: float = float(params.get("monthly_contribution", 0.0))
	var apply_compounding: bool = bool(params.get("apply_compounding", false))
	var apply_inflation: bool = bool(params.get("apply_inflation", false))

	var total_months: int = years * 12 + months

	# Convert annual rates to monthly equivalents
	var monthly_return_rate: float = 0.0
	if apply_compounding and annual_return != 0.0:
		monthly_return_rate = pow(1.0 + annual_return / 100.0, 1.0 / 12.0) - 1.0

	var monthly_inflation_rate: float = 0.0
	if apply_inflation and annual_inflation != 0.0:
		monthly_inflation_rate = pow(1.0 + annual_inflation / 100.0, 1.0 / 12.0) - 1.0

	var nominal_body: float = principal
	var real_body: float = principal
	var total_contributed: float = principal

	# Month-0 snapshot
	var nominal_series: Array[float] = [nominal_body]
	var real_series: Array[float] = [real_body]

	for _m in range(total_months):
		# 1. Beginning-of-month contribution
		nominal_body += monthly_contribution
		real_body += monthly_contribution
		total_contributed += monthly_contribution

		# 2. Apply compounding (nominal + real both grow)
		if apply_compounding:
			nominal_body *= (1.0 + monthly_return_rate)
			real_body *= (1.0 + monthly_return_rate)

		# 3. Deflate real body by inflation
		if apply_inflation:
			real_body /= (1.0 + monthly_inflation_rate)

		nominal_series.append(nominal_body)
		real_series.append(real_body)

	return {
		"nominal_end": nominal_body,
		"real_end": real_body,
		"total_contributed": total_contributed,
		"net_gain": nominal_body - total_contributed,
		"months_simulated": total_months,
		"nominal_series": nominal_series,
		"real_series": real_series,
	}


func get_scenario_color(index: int) -> Color:
	return SCENARIO_COLORS[index % SCENARIO_COLORS.size()]
