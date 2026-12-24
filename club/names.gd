class_name Names
## Invented people and towns. No real players or clubs.
const FIRST: Array[String] = ["Jun", "Leo", "Mateo", "Tomas", "Emil", "Noah", "Kofi", "Idris", "Sami", "Luca", "Hugo", "Oskar", "Minho", "Taeyang", "Rafa", "Yann", "Dario", "Finn", "Malik", "Ivo", "Seojun", "Anton", "Bram", "Cillian", "Davi", "Elias", "Jonas", "Kai", "Nico", "Pavel"]
const LAST: Array[String] = ["Han", "Vidal", "Okoro", "Lindqvist", "Marek", "Rossi", "Baek", "Adeyemi", "Keller", "Duarte", "Novak", "Seo", "Moreau", "Haddad", "Brandt", "Silva", "Kovac", "Ryu", "Mensah", "Larsen", "Costa", "Petrov", "Yoon", "Walsh", "Ferreira", "Aydin", "Jansen", "Osei", "Nam", "Weiss"]
const TOWNS: Array[String] = ["Millbrook", "Saltmarsh", "Harrowgate", "Eastvale", "Port Linden", "Kingsmere", "Stonebridge", "Ashford Quay", "Redcliff", "Northwick", "Fairhaven", "Oakhurst", "Westerby", "Larkfield", "Coldwater", "Dunmore"]
const SUFFIX: Array[String] = ["FC", "Town", "Athletic", "Rovers", "United"]
const KITS: Array[String] = ["c8102e", "0b3d91", "f2b705", "1c1c1c", "f4f4f4", "6a1b9a", "00796b", "ff6f00", "5bb0e8"]

static func person(rng: RandomNumberGenerator) -> String:
	return FIRST[rng.randi() % FIRST.size()] + " " + LAST[rng.randi() % LAST.size()]
