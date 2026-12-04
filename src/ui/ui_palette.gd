class_name UiPalette
## Colours shared by several screens.

const RANK_COLORS := [
	Color(0.75, 0.8, 0.85),  # D
	Color(0.55, 0.8, 1.0),   # C
	Color(0.45, 0.95, 0.6),  # B
	Color(1.0, 0.88, 0.3),   # A
	Color(1.0, 0.6, 0.2),    # S
	Color(1.0, 0.35, 0.3),   # SS
	Color(1.0, 0.3, 0.75),   # SSS
]
const GOLD := Color(1.0, 0.86, 0.45)


static func rank_color(rank: int) -> Color:
	return RANK_COLORS[clampi(rank, 0, RANK_COLORS.size() - 1)]
