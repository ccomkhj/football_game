class_name Weather
## Time of day and weather for a match. Only changes how it looks.
const KINDS: Array[String] = ["afternoon", "dusk", "night", "rain", "snow"]

const LOOK := {
	"afternoon": {"top": "2f6cb8", "low": "b9d0e2", "land": "5f6f4c", "lit": "ffffff", "dark": "94a3b8", "cover": 0.46, "glow": 1.0, "stars": 0.0,
		"sun": "fff1da", "sun_power": 1.55, "sun_angle": Vector3(-46, 38, 0), "ambient": 0.75, "fog": "c4d3df", "fog_density": 0.0004, "lamps": 0.0, "wet": 0.0, "snow": 0.0, "exposure": 0.92},
	"dusk": {"top": "2c4a86", "low": "e8b48a", "land": "55604a", "lit": "ffd0a4", "dark": "7d5f7c", "cover": 0.52, "glow": 1.5, "stars": 0.05,
		"sun": "ffcf9e", "sun_power": 1.75, "sun_angle": Vector3(-17, 48, 0), "ambient": 0.65, "fog": "bfb0b4", "fog_density": 0.00045, "lamps": 0.35, "wet": 0.0, "snow": 0.0, "exposure": 0.95},
	"night": {"top": "050a1c", "low": "15223f", "land": "080c12", "lit": "26304a", "dark": "0c1222", "cover": 0.40, "glow": 0.15, "stars": 1.0,
		"sun": "8fa8e0", "sun_power": 0.10, "sun_angle": Vector3(-50, -40, 0), "ambient": 1.3, "fog": "2a3a5c", "fog_density": 0.0012, "lamps": 1.0, "wet": 0.12, "snow": 0.0, "exposure": 1.0},
	"rain": {"top": "39465a", "low": "7b8795", "land": "39423c", "lit": "8b95a3", "dark": "454f5e", "cover": 0.85, "glow": 0.0, "stars": 0.0,
		"sun": "b9c6d8", "sun_power": 0.35, "sun_angle": Vector3(-60, 20, 0), "ambient": 0.75, "fog": "66727f", "fog_density": 0.0005, "lamps": 0.75, "wet": 1.0, "snow": 0.0, "exposure": 0.98},
	"snow": {"top": "6d7f97", "low": "b8c3d0", "land": "9aa4ad", "lit": "d5dce4", "dark": "8b97a6", "cover": 0.85, "glow": 0.0, "stars": 0.0,
		"sun": "d5e0f0", "sun_power": 0.45, "sun_angle": Vector3(-50, 30, 0), "ambient": 0.75, "fog": "a4b0be", "fog_density": 0.0005, "lamps": 0.6, "wet": 0.3, "snow": 0.42, "exposure": 0.9},
}

## The same fixture always gets the same weather. Winter rounds can bring snow.
## A ground without working lamps plays before dark.
static func pick(key: String, round_no: int, lamps := true) -> String:
	if key.ends_with("/1/0"):
		return "afternoon" ## the first day is a bright one
	var roll := absi(hash("weather/" + key)) % 100
	if round_no in [6, 7, 8] and roll < 30:
		return "snow"
	if roll < 30: return "afternoon"
	if roll < 52: return "dusk"
	if roll < 80: return "night" if lamps else "dusk"
	return "rain"

static func title(kind: String) -> String:
	return {"afternoon": "Clear afternoon", "dusk": "Golden hour", "night": "Under the lights", "rain": "Driving rain", "snow": "Snow on the pitch"}[kind]
