class_name Poker
extends RefCounted
## 카드·족보 규칙 (프로토타입 evalHand / keyValue / makeUnit 그대로). 카드 = {"v": 2~14, "s": 문양}
## 검사: tools/selftest.gd


static func make_deck() -> Array:
	var d := []
	for s in Balance.SUITS:
		for v in range(2, 15):
			d.append({"v": v, "s": s})
	d.shuffle()
	return d


static func role_of(v: int) -> String:
	return "근접" if v <= Balance.MELEE_MAX else "원거리" if v <= Balance.RANGED_MAX else "마법"


static func face(v: int) -> String:
	return {14: "A", 11: "J", 12: "Q", 13: "K"}.get(v, str(v))


## [등급 0~9, 족보를 이룬 카드 인덱스]
static func eval_hand(h: Array) -> Array:
	var idx := [0, 1, 2, 3, 4]
	var by_v := {}
	for i in h.size():
		if not by_v.has(h[i].v):
			by_v[h[i].v] = []
		by_v[h[i].v].append(i)
	# 장수 많은 순, 같으면 높은 숫자 순
	var groups := []
	for v in by_v:
		groups.append({"v": v, "is": by_v[v]})
	groups.sort_custom(func(a, b): return a.is.size() > b.is.size() or (a.is.size() == b.is.size() and a.v > b.v))
	var flush := h.all(func(c): return c.s == h[0].s)
	var vs: Array = by_v.keys()
	vs.sort()
	var straight: bool = vs.size() == 5 and (vs[4] - vs[0] == 4 or vs == [2, 3, 4, 5, 14])
	var n0: int = groups[0].is.size()
	var n1: int = groups[1].is.size() if groups.size() > 1 else 0
	if straight and flush:
		return [9 if vs[0] == 10 else 8, idx]
	if n0 == 4:
		return [7, groups[0].is]
	if n0 == 3 and n1 == 2:
		return [6, idx]
	if flush:
		return [5, idx]
	if straight:
		return [4, idx]
	if n0 == 3:
		return [3, groups[0].is]
	if n0 == 2 and n1 == 2:
		return [2, groups[0].is + groups[1].is]
	if n0 == 2:
		return [1, groups[0].is]
	var hi := 0
	for i in h.size():
		if h[i].v > h[hi].v:
			hi = i
	return [0, [hi]]


## 결정 카드 숫자: 족보 카드 중 가장 높은 숫자 (풀하우스는 트리플 숫자, A-2-3-4-5는 5)
static func key_value(h: Array, r: int, is_: Array) -> int:
	var vals := is_.map(func(i): return h[i].v)
	if r == 6:
		for v in vals:
			if vals.count(v) == 3:
				return v
	if r == 4 or r == 8:
		var sorted_vals := vals.duplicate()
		sorted_vals.sort()
		if sorted_vals == [2, 3, 4, 5, 14]:
			return 5
	return vals.max()


## 결정 카드와 같은 숫자의 족보 카드 인덱스들 (문양은 이 중 랜덤)
static func tied(h: Array, r: int, is_: Array) -> Array:
	var kv := key_value(h, r, is_)
	return is_.filter(func(i): return h[i].v == kv)


## 유닛 = {"suit", "rank", "role"}
static func make_unit(h: Array, r: int, is_: Array) -> Dictionary:
	var t := tied(h, r, is_)
	var pick: int = t.pick_random() if t else is_[0]
	return {"suit": h[pick].s, "rank": r, "role": role_of(key_value(h, r, is_))}
