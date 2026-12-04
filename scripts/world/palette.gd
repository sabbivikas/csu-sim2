class_name Palette
## Colours for things built by rule. Where a colour was read from a photo it is in research/; everything here
## is a plain choice for buildings and surfaces nobody photographed, and DESIGN.md marks those approximate.
## Base tones follow the old game's palette (old DESIGN.md "CSU's own identity").

const CONCRETE := Color("#bdb6a8")
const PRECAST := Color("#d4cab4")
const TAN_BRICK := Color("#b88a5e")
const RED_BRICK := Color("#9c4a36")
const DARK_BRICK := Color("#7d5a48")
const CREAM := Color("#d8cfbd")
const GARAGE := Color("#a9a69e")
const ROOF := Color("#6f6d69")

const LAWN := Color("#6c9846")
const WOOD := Color("#598640")
const PITCH := Color("#76a64e")
const PAVING := Color("#cdc6b6")
const ASPHALT := Color("#4d5055")
const PARKING := Color("#5c5e62")
const GROUND := Color("#aaa596")        # unmapped urban ground: plain, no data on what it really is
const WATER := Color("#4c8cae")
const SAND := Color("#d2c296")
const LINE := Color("#e6be48")         # road centre line

const CAMPUS_WALLS := [CONCRETE, PRECAST, TAN_BRICK]
const CITY_WALLS := [TAN_BRICK, RED_BRICK, DARK_BRICK, CONCRETE, CREAM]
