extends RefCounted
## 로컬 저장: 임시 파일에 쓴 뒤 교체하고, 직전 정상 저장본을 .bak으로 보관한다.

const DIR := "user://"


static func save_game(data: Dictionary, slot: String = "save") -> bool:
	var tmp := slot + ".tmp"
	var main := slot + ".json"
	var bak := slot + ".bak"
	var f := FileAccess.open(DIR + tmp, FileAccess.WRITE)
	if f == null:
		push_error("저장 실패(임시 파일 열기): %s" % FileAccess.get_open_error())
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var dir := DirAccess.open(DIR)
	if dir == null:
		return false
	if dir.file_exists(main):
		if dir.file_exists(bak):
			dir.remove(bak)
		dir.rename(main, bak)
	var err := dir.rename(tmp, main)
	if err != OK:
		push_error("저장 실패(교체): %s" % error_string(err))
		return false
	return true


## 저장본을 읽는다. 본 파일이 손상되면 백업을 시도한다. 없으면 빈 Dictionary.
static func load_game(slot: String = "save") -> Dictionary:
	for name in [slot + ".json", slot + ".bak"]:
		var path: String = DIR + name
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and parsed.has("save_version"):
			return parsed
		push_warning("저장 파일 손상, 다음 후보 시도: %s" % path)
	return {}


static func delete_game(slot: String = "save") -> void:
	var dir := DirAccess.open(DIR)
	if dir == null:
		return
	for name in [slot + ".json", slot + ".bak", slot + ".tmp"]:
		if dir.file_exists(name):
			dir.remove(name)
