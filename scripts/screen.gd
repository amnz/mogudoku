class_name Screen
extends RefCounted

enum Type {
	SPLASH = 0,
	TITLE = 1,
	STAGES = 2,
	DAILY_CALENDAR = 3,
	GAME = 4,
	MEDALS = 5,
}

const SPLASH := Type.SPLASH
const TITLE := Type.TITLE
const STAGES := Type.STAGES
const DAILY_CALENDAR := Type.DAILY_CALENDAR
const GAME := Type.GAME
const MEDALS := Type.MEDALS


static func cases() -> Array[Type]:
	return [SPLASH, TITLE, STAGES, DAILY_CALENDAR, GAME, MEDALS]


static func from(value: int) -> Type:
	assert(Type.values().has(value), "Invalid Screen value: %s" % [value])
	return value as Type


static func try_from(value: int):
	return value as Type if Type.values().has(value) else null
