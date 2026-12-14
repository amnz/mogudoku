class_name GameMode
extends RefCounted

enum Type {
	FREE = 0,
	STAGE = 1,
	DAILY = 2,
	TUTORIAL = 3,
}

const FREE := Type.FREE
const STAGE := Type.STAGE
const DAILY := Type.DAILY
const TUTORIAL := Type.TUTORIAL


static func cases() -> Array[Type]:
	return [FREE, STAGE, DAILY, TUTORIAL]


static func from(value: int) -> Type:
	assert(Type.values().has(value), "Invalid GameMode value: %s" % [value])
	return value as Type


static func try_from(value: int):
	return value as Type if Type.values().has(value) else null
