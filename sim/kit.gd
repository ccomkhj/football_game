class_name Kit
extends RefCounted
## What a team wears. Plain data, so a team sheet can carry it.
enum Pattern { PLAIN, STRIPES, HOOPS, HALVES, SASH, PINSTRIPES, SLEEVES, BAND }

var shirt := Color("c8102e")
var second := Color.WHITE
var shorts := Color.WHITE
var socks := Color("c8102e")
var pattern := Pattern.PLAIN
var sponsor := ""

static func make(shirt_color: Color, second_color: Color, kind: Pattern, sponsor_name := "") -> Kit:
	var k := Kit.new()
	k.shirt = shirt_color
	k.second = second_color
	k.pattern = kind
	k.sponsor = sponsor_name
	k.shorts = second_color if kind in [Pattern.PLAIN, Pattern.SASH, Pattern.SLEEVES, Pattern.BAND] else shirt_color
	k.socks = shirt_color
	return k

## A number colour that reads against the shirt.
func ink() -> Color:
	var busy := pattern in [Pattern.STRIPES, Pattern.HALVES, Pattern.HOOPS]
	var lum := (shirt.get_luminance() + second.get_luminance()) / 2.0 if busy else shirt.get_luminance()
	return Color("11161a") if lum > 0.42 else Color.WHITE

func for_keeper() -> Kit:
	var k := Kit.new()
	k.shirt = Color("b9d532") if shirt.g < 0.6 else Color("d2367f")
	k.second = Color("f2f2ee")
	k.shorts = Color("20242c")
	k.socks = k.shirt
	k.sponsor = sponsor
	return k

func clashes(other: Kit) -> bool:
	var a := shirt
	var b := other.shirt
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() < 0.55
