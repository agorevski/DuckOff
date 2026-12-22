extends RefCounted

const BOOK := {
	"influencer": ["INFLUENCER DUCK", "TAKES A SELFIE. EVEN IN FREE FALL."],
	"crypto": ["CRYPTO DUCK", "VOLATILE BILL. VALUE CHANGES MID FLIGHT."],
	"grandma": ["GRANDMA GOOSE", "BROUGHT SLIPPERS. NOT FOR WEARING."],
	"gym": ["GYM BRO GOOSE", "FLEX FIRST. ASK QUESTIONS NEVER."],
	"wizard": ["WIZARD DUCK", "TURNS HONKS INTO QUACKS."],
	"pinata": ["PINATA DUCK", "HIT REPEATEDLY FOR A SURPRISE."],
	"ufo": ["UFO DUCK", "THE TRUTH IS OUT THERE. SO IS YOUR FLOCK."],
	"duck": ["RUBBER DUCK", "LIFEGUARD ON DUTY. CANNOT SWIM."],
	"chad": ["CHAD DUCK", "NEVER SKIPS LEG DAY. BOTH OF THEM."],
	"baby": ["BABY DUCK", "SMALL BILL. HUGE DAYCARE BILL."],
	"golden": ["GOLDEN DUCK", "SITS ON A NEST EGG. LITERALLY."],
	"disco": ["DISCO DUCK", "DOUBLES POINTS. REFUSES TO SPLIT THE BILL."],
	"bread": ["BREAD DUCK", "TWO BABIES IN A LOAF. DO NOT TOAST."],
	"robot": ["ROBOT DUCK", "SLOWS TIME TO INSTALL A MANDATORY UPDATE."],
	"bomb": ["BOMB DUCK", "HAS A SHORT FUSE AND A LONG RAP SHEET."],
	"goose": ["GOOSE", "YOUR LOCAL PARKING ENFORCEMENT."],
	"angry": ["ANGRY GOOSE", "WOKE UP ON THE WRONG SIDE OF THE LAKE."],
	"armored": ["ARMORED GOOSE", "THREE HITS TO OPEN. NO PULL TAB."],
	"karen": ["KAREN GOOSE", "LEFT A ONE STAR REVIEW OF THE SUN."],
	"boss": ["THE GOOSEFATHER", "MAKES YOU AN OFFER YOU CAN'T REGOOSE."],
	"quacken": ["THE QUACKEN", "SUNK SIX SHIPS AND ONE BATH TOY."],
	"ceo": ["THE CEO", "REPLACED THE POND WITH A SPREADSHEET."],
	"magnet": ["DUCK MAGNET", "ATTRACTS DUCKS. STILL SINGLE."],
	"slow": ["SLOW MOTION", "THE POND IS BUFFERING."],
	"repel": ["GOOSE REPELLENT", "SMELLS LIKE RESPONSIBILITY."],
	"double": ["DOUBLE TROUBLE", "TWO SCORES FOR THE PRICE OF WON."],
}

# Stat -> title, challenge, target, blade points.
const ACHIEVEMENTS := {
	"ducks": ["BILL COLLECTOR", "SLICE 100 DUCKS", 100, 1000],
	"combo": ["ON A ROLL", "REACH A 10 COMBO", 10, 750],
	"best": ["BIG BILL", "SCORE 5000 IN ONE RUN", 5000, 1500],
	"perfects": ["LASER FOCUS", "LAND 25 PERFECTS", 25, 1250],
	"near_misses": ["CLOSE SHAVE", "GET 15 NEAR MISSES", 15, 1000],
	"attack": ["CLOCK BLOCKER", "SCORE 3000 IN TIME ATTACK", 3000, 1000],
	"zen": ["INNER GEESE", "SCORE 3000 IN ZEN", 3000, 1000],
	"revenge": ["HONK BACK", "SCORE 3000 IN REVENGE", 3000, 1000],
}
const MISSIONS := {
	"ducks": ["BATH TIME", "SLICE 20 DUCKS", 20, 500],
	"score": ["BREADWINNER", "EARN 2500 SCORE ACROSS RUNS", 2500, 750],
	"perfects": ["DEAD CENTER", "LAND 5 PERFECTS", 5, 500],
	"near_misses": ["LIVING DANGEROUSLY", "GET 5 NEAR MISSES", 5, 750],
}


static func _missions(day: String) -> Dictionary:
	var missions := MISSIONS.duplicate()
	var index := int(Time.get_unix_time_from_datetime_string(day) / 86400.0)
	missions.erase(missions.keys()[index % missions.size()])
	return missions


static func _progress(data: Dictionary, key: String, daily: bool) -> int:
	if daily:
		return data.daily.get(key, 0)
	return data.get(key, data.bests.get(key, 0))


static func award(data: Dictionary) -> void:
	for daily in [false, true]:
		var goals := _missions(data.day) if daily else ACHIEVEMENTS
		var claimed: Dictionary = data.daily if daily else data.achievements
		for key in goals:
			var flag := "paid_" + str(key)
			if not claimed.has(flag) and _progress(data, key, daily) >= goals[key][2]:
				claimed[flag] = true
				data.earned += goals[key][3]


static func entries(data: Dictionary, tab: String) -> Array:
	var rows := []
	if tab == "book":
		for kind in BOOK:
			var seen: bool = data.seen.has(kind)
			var entry := {
				"title": BOOK[kind][0] if seen else "???",
				"detail": BOOK[kind][1] if seen else "SPOT THIS ONE IN A RUN.",
				"progress": "SEEN" if seen else "???",
				"done": seen,
				"kind": kind if seen else "",
			}
			rows.append(entry)
	elif tab in ["achievements", "daily"]:
		var daily := tab == "daily"
		var goals := _missions(data.day) if daily else ACHIEVEMENTS
		for key in goals:
			var goal: Array = goals[key]
			var count := mini(_progress(data, key, daily), goal[2])
			var entry := {
				"title": goal[0],
				"detail": "%s  +%d PTS" % [goal[1], goal[3]],
				"progress": "%d/%d" % [count, goal[2]],
				"done": count == goal[2],
				"kind": "",
			}
			rows.append(entry)
	return rows
