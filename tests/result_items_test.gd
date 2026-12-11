extends SceneTree
## 결과 창 아이템 칸 목록 확인: godot --headless --path . -s tests/result_items_test.gd

const RI := preload("res://scenes/survivor/result_items.gd")
var fails := 0


func ok(c: bool, m: String) -> void:
	if not c:
		fails += 1
		print("실패: ", m)


func _initialize() -> void:
	var l: Array = RI.entries(["split:0", "split:2", "split:0", "split:1!"], ["hat_beanie", "hat_beanie", "hat_h_kid"], {"bread": 2, "heal": 1, "atkbean": 1, "rocket": 3}, {"split:2": true}, {"hat_h_kid": true})
	ok(l.size() == 5, "칸 수 %d (룬 3 + 옷 2, 일반 아이템은 안 나옴)" % l.size())
	var by := {}
	for e in l:
		by[e.id] = e
	ok(by["split:0"].count == 2, "같은 룬은 개수로 합쳐요")
	ok(by["split:2"].new and not by["split:0"].new, "NEW 표시")
	ok(by["split:1!"].hard, "어려움 룬 표시")
	ok(by["hat_beanie"].count == 2, "같은 옷 개수")
	ok(by["hat_h_kid"].hard and by["hat_h_kid"].new, "어려움 옷")
	ok(not by.has("rocket") and not by.has("atkbean") and not by.has("defbean") and not by.has("bread") and not by.has("heal"), "일반 아이템은 목록에 안 나와요")
	ok(RI.make([]) == null, "비면 칸 없음")
	var c = RI.make(l)
	ok(c != null, "칸 만들기")
	if c:
		c.queue_free()
	print("모든 확인 통과" if fails == 0 else "실패 %d" % fails)
	quit(fails)
