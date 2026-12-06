class_name UiPalette

const RANK_COLORS := [
	Color(0.75, 0.8, 0.85),
	Color(0.55, 0.8, 1.0),
	Color(0.45, 0.95, 0.6),
	Color(1.0, 0.88, 0.3),
	Color(1.0, 0.6, 0.2),
	Color(1.0, 0.35, 0.3),
	Color(1.0, 0.3, 0.75),
]
const GOLD := Color(1.0, 0.86, 0.45)


static func rank_color(rank: int) -> Color:
	return RANK_COLORS[clampi(rank, 0, RANK_COLORS.size() - 1)]

