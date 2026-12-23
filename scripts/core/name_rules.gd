extends RefCounted
## 주인공 이름 규칙 (characters.json name_rules)
## 화면과 독립된 순수 함수라 콘솔 테스트로 검증한다.


## 앞뒤 공백 제거 (trim_outer_whitespace)
static func normalize(rules: Dictionary, raw: String) -> String:
	if rules.get("trim_outer_whitespace", true):
		return raw.strip_edges()
	return raw


## 오류 메시지를 반환한다. 통과하면 "".
static func validate(rules: Dictionary, raw: String) -> String:
	var msgs: Dictionary = rules.get("error_messages_ko", {})
	var name := normalize(rules, raw)
	if name.is_empty():
		return String(msgs.get("required", "이름을 입력해 주세요."))
	# GDScript String 길이는 유니코드 코드 포인트 기준
	var n := name.length()
	if n < int(rules.get("min_length", 1)):
		return String(msgs.get("too_short", "이름이 너무 짧아요."))
	if n > int(rules.get("max_length", 12)):
		return String(msgs.get("too_long", "이름이 너무 길어요."))
	if not _pattern_ok(rules, name):
		return String(msgs.get("invalid_characters", "사용할 수 없는 문자가 있어요."))
	return ""


static func _pattern_ok(rules: Dictionary, name: String) -> bool:
	var pattern := String(rules.get("allowed_pattern", ""))
	if pattern != "":
		var re := RegEx.new()
		if re.compile(pattern) == OK:
			return re.search(name) != null
		push_warning("이름 규칙 정규식 컴파일 실패 — 기본 규칙으로 검사")
	return _fallback_ok(name)


## 정규식을 쓸 수 없을 때: 한글·영문·숫자와 단일 내부 공백만 허용
static func _fallback_ok(name: String) -> bool:
	var prev_space := true
	for i in name.length():
		var c := name.unicode_at(i)
		if c == 32:
			if prev_space:
				return false
			prev_space = true
			continue
		prev_space = false
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) \
				or (c >= 0xAC00 and c <= 0xD7A3) or (c >= 0x3131 and c <= 0x318E) or (c >= 0xC0 and c <= 0x24F)
		if not ok:
			return false
	return not prev_space
