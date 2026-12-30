class_name Units
extends RefCounted
## The figures of the ride in the rider's language and unit system (R23, раздел В): «км/ч, км, м,
## Вт, уд/мин, об/мин, ккал», with a comma between the digits where the language writes one.
## Every panel of the ride asks these words, so the unit of a metric lives in one place: the
## words themselves are in the app's translations, and the ones built at run time are listed in
## `app/translations/extra-msgids.txt` for the extractor.

## The languages that write a comma between the digits: the app's language decides, not the
## machine's locale, so a suite run in English keeps its dots.
const COMMA_LOCALES: Array[String] = ["ru", "uk", "be"]


## A number as the rider's language writes it: "12.4" in English, "12,4" in Russian.
static func number(value: float, decimals: int) -> String:
	var text: String = "%.*f" % [decimals, value]
	var locale: String = TranslationServer.get_locale().get_slice("-", 0)
	return text.replace(".", ",") if locale in COMMA_LOCALES else text


## The unit of a metric of the catalogue, in the rider's language: "W" → «Вт», "rpm" → «об/мин».
static func word(unit: String) -> String:
	return TranslationServer.translate(unit)


## Speed (раздел В: «км/ч»).
static func speed(imperial: bool) -> String:
	return word("mph") if imperial else word("km/h")


## A distance along the road (раздел В: «км»).
static func distance(imperial: bool) -> String:
	return word("mi") if imperial else word("km")


## A height (раздел В: «м»).
static func elevation(imperial: bool) -> String:
	return word("ft") if imperial else word("m")


## A mass (раздел В: «кг»; pounds for a rider who rides miles).
static func mass(imperial: bool) -> String:
	return word("lb") if imperial else word("kg")


## A climb as the route's page names it: "Cat 4 · 2.1 km at 7.1 %" ("Кат. 4 · 2,1 км с уклоном
## 7,1 %"): its category, length and average gradient, in the rider's units and numbers.
static func climb_line(category: String, length_m: float, grade: float, imperial: bool) -> String:
	return (
		TranslationServer.translate("%s · %s %s at %s %%")
		% [
			word(category),
			number(length_m / 1609.344 if imperial else length_m / 1000.0, 1),
			distance(imperial),
			number(grade, 1),
		]
	)


## How fast the road climbs.
static func ascent_rate(imperial: bool) -> String:
	return word("ft/h") if imperial else word("m/h")


## The word for a count of rides alone: «заезд», «заезда» or «заездов»; "ride" or "rides".
static func rides_word(count: int) -> String:
	var locale: String = TranslationServer.get_locale().get_slice("-", 0)
	if locale == "ru":
		return _ru_count(count, "заезд", "заезда", "заездов")
	return "ride" if count == 1 else "rides"


## The count of rides with its word: «1 заезд», «2 заезда», «5 заездов»; "1 ride", "2 rides"
## (MENYU.md, этап 1, п. 8). Russian knows three forms: one (ends in 1, not 11), few (2–4, not
## 12–14) and many (the rest).
static func rides(count: int) -> String:
	var locale: String = TranslationServer.get_locale().get_slice("-", 0)
	if locale == "ru":
		return "%d %s" % [count, _ru_count(count, "заезд", "заезда", "заездов")]
	return "%d %s" % [count, "ride" if count == 1 else "rides"]


static func _ru_count(count: int, one: String, few: String, many: String) -> String:
	var tens: int = count % 100
	var units: int = count % 10
	if units == 1 and tens != 11:
		return one
	if units >= 2 and units <= 4 and (tens < 12 or tens > 14):
		return few
	return many
