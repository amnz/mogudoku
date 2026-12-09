class_name CellState
extends RefCounted

enum Type {
	EMPTY = 0,
	CROSS = 1,
	MOLE = 2,
	WRONG_CROSS = 3,
}

const EMPTY := Type.EMPTY
const CROSS := Type.CROSS
const MOLE := Type.MOLE
const WRONG_CROSS := Type.WRONG_CROSS


static func cases() -> Array[Type]:
	return [EMPTY, CROSS, MOLE, WRONG_CROSS]


static func from(value: int) -> Type:
	assert(Type.values().has(value), "Invalid CellState value: %s" % [value])
	return value as Type


static func try_from(value: int):
	return value as Type if Type.values().has(value) else null
