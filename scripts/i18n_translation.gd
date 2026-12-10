extends Translation
## Godot 번역 틀. 글자를 받으면 scripts/i18n.gd 의 번역표로 바꿔요. 못 바꾸면 빈 값(= 원문 그대로).

const I18n := preload("res://scripts/i18n.gd")


func _get_message(src_message: StringName, _context: StringName) -> StringName:
	var s := String(src_message)
	if not I18n.has_hangul(s):
		return &""
	var r := I18n.to_en(s)
	return StringName(r) if r != s else &""
