class_name IntroLines

const LINES := {
	"eve": [&"narrator", &"calm"],
	"hall": [&"narrator", &"warm"],
	"midnight": [&"narrator", &"ominous"],
	"scout_cheer": [&"mouse", &"excited"],
	"king_arrive": [&"king", &"menacing"],
	"king_left": [&"king_left", &"sly"],
	"king_right": [&"king_right", &"giggly"],
	"heavy_dare": [&"heavy", &"gruff"],
	"awaken": [&"narrator", &"wonder"],
	"nut_wake": [&"nutcracker", &"surprised"],
	"nut_vow": [&"nutcracker", &"heroic"],
	"king_order": [&"king", &"furious"],
	"mice_charge": [&"mouse", &"battle_cry"],
	"guide": [&"narrator", &"encouraging"],
	"nut_go": [&"nutcracker", &"playful"],
}

const SPEAKERS := {
	&"narrator": ["", Color(0.93, 0.9, 1.0)],
	&"nutcracker": ["SPEAKER_NUTCRACKER", Color(1.0, 0.8, 0.38)],
	&"king": ["SPEAKER_KING", Color(0.72, 1.0, 0.45)],
	&"king_left": ["SPEAKER_KING_LEFT", Color(0.6, 0.9, 0.55)],
	&"king_right": ["SPEAKER_KING_RIGHT", Color(0.85, 1.0, 0.5)],
	&"mouse": ["SPEAKER_MOUSE", Color(0.82, 0.68, 1.0)],
	&"heavy": ["SPEAKER_HEAVY", Color(0.75, 0.82, 0.95)],
}


static func speaker(line: String) -> StringName:
	return LINES[line][0]


static func emotion(line: String) -> StringName:
	return LINES[line][1]


static func text_key(line: String) -> String:
	return "INTRO_" + line.to_upper()


static func speaker_name_key(speaker_id: StringName) -> String:
	return SPEAKERS[speaker_id][0]


static func speaker_color(speaker_id: StringName) -> Color:
	return SPEAKERS[speaker_id][1]

