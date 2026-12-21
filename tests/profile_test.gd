extends SceneTree

const Profile = preload("res://scripts/profile.gd")
const SAVE = "user://profile_test.cfg"
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _initialize():
	var old := ConfigFile.new()
	old.set_value("pond", "best", 1200)
	old.set_value("pond", "earned", 1200)
	old.set_value("pond", "blade", 1)
	check(old.save(SAVE) == OK, "Write legacy save")
	var profile := Profile.new(SAVE)
	check(profile.best_for("classic") == 1200 and profile.data.blade == 1, "Legacy migration")
	profile.data.haptics = false
	profile.data.theme = 1
	profile.start()
	profile.discover("robot")
	profile.discover("robot")
	var loaded := Profile.new(SAVE)
	var seen := loaded.entries("book").filter(func(row): return row.done)
	check(seen.size() == 1 and seen[0].kind == "robot", "Persist one sighting")
	check(not loaded.data.haptics and loaded.data.theme == 1, "Persist settings")

	var game := {
		"mode": "attack",
		"score": 2500,
		"ducks": 20,
		"geese": 1,
		"perfects": 5,
		"near_misses": 5,
		"best_combo": 10,
	}
	profile.record(game)
	var paid: int = profile.data.earned
	check(paid >= 1200 + 2500 + 750 + 1500, "Pay combo and daily rewards")
	profile.record(game)
	loaded = Profile.new(SAVE)
	check(loaded.data.earned == paid and loaded.data.ducks == 20, "No repeat payouts")
	check(loaded.best_for("attack") == 2500 and loaded.best_for("classic") == 1200, "Mode records")
	check(loaded.entries("achievements").filter(func(row): return row.done).size() == 1, "Combo")
	check(loaded.entries("daily").all(func(row): return row.done), "Persist missions")
	loaded.start()
	game.near_misses = 0
	loaded.record(game)
	check(loaded.data.earned == paid + game.score, "No repeat rewards after reload")

	loaded.data.day = "2000-01-01"
	loaded.record(game)
	check(loaded.entries("daily").all(func(row): return not row.done), "Midnight resets missions")
	check(loaded.data.earned == paid + game.score, "No pre-midnight totals credited twice")
	loaded.start()
	game.mode = "zen"
	game.near_misses = 5
	loaded.record(game)
	var daily_reward: int = paid - 1200 - game.score - 750
	check(loaded.data.earned == paid + 2 * game.score + daily_reward, "Only daily rewards renew")
	check(Profile.new(SAVE).best_for("zen") == 2500, "Save another mode independently")
	DirAccess.remove_absolute(SAVE)
	if not failures:
		print("Profile tests passed")
	quit(int(failures > 0))
