extends Node

## Formatter — AutoLoad singleton.
## Number-formatting helpers used across all UI nodes.


## Short form: 1,234,567 → "1.23M", 9,500 → "9.50K"
func format_number(value: float) -> String:
	var sign_str := "-" if value < 0.0 else ""
	var abs_val := absf(value)
	if abs_val >= 1_000_000.0:
		return sign_str + "%.2fM" % (abs_val / 1_000_000.0)
	elif abs_val >= 1_000.0:
		return sign_str + "%.2fK" % (abs_val / 1_000.0)
	else:
		return sign_str + "%.2f" % abs_val


## Full form with thousand-separator commas: 1234567.89 → "1,234,567.89"
func format_full(value: float) -> String:
	var negative := value < 0.0
	var abs_val := absf(value)
	var int_part := int(abs_val)
	var dec_part := roundi((abs_val - float(int_part)) * 100.0)

	# Handle rounding overflow (e.g. 0.999 → .100)
	if dec_part >= 100:
		int_part += 1
		dec_part = 0

	var int_str := str(int_part)
	var result := ""
	var count := 0
	for i in range(int_str.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = int_str[i] + result
		count += 1

	result += ".%02d" % dec_part
	if negative:
		result = "-" + result
	return result
