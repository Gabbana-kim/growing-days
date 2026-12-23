extends RefCounted
## 프롤로그·단계별 튜토리얼 진행 (data/tutorial.json)
## 진행 상태는 VillageSim.tutorial_step / tutorial_skipped에 저장된다.
## 화면과 독립된 순수 함수라 콘솔 테스트로 검증한다.

const NARRATION := "narration"
const PROTAGONIST := "protagonist"


static func steps(data) -> Array:
	return data.tutorial.get("steps", [])


static func is_done(data, sim) -> bool:
	return sim.tutorial_skipped or sim.tutorial_step >= steps(data).size()


## 지금 보여줄 단계. 아직 조건이 안 됐거나 끝났으면 빈 사전.
static func ready_step(data, sim) -> Dictionary:
	if is_done(data, sim):
		return {}
	var s: Dictionary = steps(data)[sim.tutorial_step]
	for c in s.get("trigger", []):
		if not sim.condition_met(c):
			return {}
	return s


## 현재 단계 대사를 다 본 뒤 호출
static func complete_step(sim) -> void:
	sim.tutorial_step += 1


static func skip(sim) -> void:
	sim.tutorial_skipped = true


## 화면 상단에 띄울 다음 할 일 (직전에 본 단계의 hint)
static func current_hint(data, sim) -> String:
	if sim.tutorial_skipped or sim.tutorial_step <= 0:
		return ""
	var list := steps(data)
	if sim.tutorial_step > list.size():
		return ""
	return String(list[sim.tutorial_step - 1].get("hint", ""))


# ---------------------------------------------------------------- 대사

## [{speaker, text}] → [{name, sheet, text}] (이름·조사 치환, 초상화용 시트 경로)
static func resolve_lines(data, lines: Array, player_name: String) -> Array:
	var result: Array = []
	for l in lines:
		var id := String(l.get("speaker", NARRATION))
		result.append({
			"name": speaker_name(data, id, player_name),
			"sheet": speaker_sheet(id),
			"text": format_text(String(l.get("text", "")), player_name),
		})
	return result


static func speaker_name(data, id: String, player_name: String) -> String:
	if id == NARRATION:
		return ""
	if id == PROTAGONIST:
		return player_name
	for r in data.residents.get("residents", []):
		if String(r.get("id", "")) == id:
			return String(r.get("name", {}).get("ko", id))
	return id


## 초상화 파일이 준비되기 전까지 4방향 대기 시트의 정면 칸을 쓴다.
static func speaker_sheet(id: String) -> String:
	if id == NARRATION:
		return ""
	return "res://assets/characters/%s.png" % id


static func speakers_in(data) -> PackedStringArray:
	var ids: PackedStringArray = []
	var all: Array = data.tutorial.get("prologue", []).duplicate()
	for s in steps(data):
		all.append_array(s.get("lines", []))
	for l in all:
		var id := String(l.get("speaker", NARRATION))
		if not ids.has(id):
			ids.append(id)
	return ids


## {name}, {name:은는}, {name:이가}, {name:을를}, {name:과와}, {name:아야}, {name:이에요}
static func format_text(text: String, player_name: String) -> String:
	var re := RegEx.new()
	re.compile("\\{name(?::([^}]+))?\\}")
	var out := ""
	var last := 0
	for m in re.search_all(text):
		out += text.substr(last, m.get_start() - last)
		out += player_name + josa(player_name, m.get_string(1))
		last = m.get_end()
	out += text.substr(last)
	return out


## 받침 유무에 맞는 조사. kind는 "받침 있을 때+없을 때" 두 글자, 또는 "이에요".
static func josa(word: String, kind: String) -> String:
	if kind == "":
		return ""
	var has := _has_batchim(word)
	if kind == "이에요":
		if has == 1:
			return "이에요"
		return "예요" if has == 0 else "(이)에요"
	if kind.length() != 2:
		return kind
	if has == 1:
		return kind[0]
	if has == 0:
		return kind[1]
	return "%s(%s)" % [kind[0], kind[1]]


## 1: 받침 있음, 0: 없음, -1: 판단 불가(영문 등)
static func _has_batchim(word: String) -> int:
	if word.is_empty():
		return -1
	var c := word.unicode_at(word.length() - 1)
	if c >= 0xAC00 and c <= 0xD7A3:
		return 1 if (c - 0xAC00) % 28 != 0 else 0
	if c >= 48 and c <= 57:
		# 영 일 이 삼 사 오 육 칠 팔 구
		var digit_batchim: Array = [1, 1, 0, 1, 0, 0, 1, 1, 1, 0]
		return int(digit_batchim[c - 48])
	return -1
