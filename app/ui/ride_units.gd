class_name RideUnits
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


## How fast the road climbs.
static func ascent_rate(imperial: bool) -> String:
	return word("ft/h") if imperial else word("m/h")
