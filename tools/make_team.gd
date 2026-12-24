class_name MakeTeam
## Flat test teams for tools and tests.
static func even(name: String, level: float, first_id := 0) -> TeamSheet:
	var s := TeamSheet.new()
	s.name = name
	for i in 11:
		var c := PlayerCard.new()
		c.id = first_id + i
		c.name = "%s %d" % [name, i + 1]
		c.number = i + 1
		c.role = TeamSheet.FORMATION[i][0]
		for key in PlayerCard.ATTRS:
			c.attrs[key] = level
		if i > 0:
			c.attrs.keeping = 10.0
		s.cards.append(c)
	return s
