class_name BoardRow
extends PanelContainer
## One person on the board. The name is the biggest thing in it, because knowing who it is is the fun part.

const NAME_SIZE: int = 20
const SMALL_SIZE: int = 13
const QUIET := Color("8f95a6")
const MINE := Color("ffe9b0")


static func make(place: int, player: Dictionary, mine: bool) -> BoardRow:
	var row := BoardRow.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS  # so a drag on a row reaches the list and scrolls it
	row.theme_type_variation = &"MyRow" if mine else &"Row"
	var line := HBoxContainer.new()
	row.add_child(line)
	line.add_child(_label(str(place), SMALL_SIZE, QUIET, 24.0))
	var middle := VBoxContainer.new()
	middle.add_theme_constant_override("separation", -4)
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(middle)
	var color: Color = MINE if mine else Color("edE8db")
	middle.add_child(_label(player.name, NAME_SIZE, color))
	var score: int = int(player.score)
	var how: String = "%s, %s" % [Words.level(int(player.wave)), Words.clock(int(player.seconds))]
	middle.add_child(_label(how if score > 0 else "No score yet", SMALL_SIZE, QUIET))
	line.add_child(_label(Words.with_commas(score) if score > 0 else "", NAME_SIZE, color))
	return row


static func _label(words: String, font_size: int, color: Color, wide: float = 0.0) -> Label:
	var label := Label.new()
	label.text = words
	label.custom_minimum_size.x = wide
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label
