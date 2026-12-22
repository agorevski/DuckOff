extends SceneTree

const Sanctuary = preload("res://scripts/sanctuary.gd")
const Profile = preload("res://scripts/profile.gd")
const SAVE = "user://sanctuary_test.cfg"
var failures := 0


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1


func _initialize():
	DirAccess.remove_absolute(SAVE)
	var sanctuary := Sanctuary.new()
	var profile := Profile.new(SAVE)
	var game := {
		"mode": "classic",
		"ducks": 7,
		"geese": 0,
		"score": 2000,
		"best_combo": 7,
		"perfects": 7,
		"near_misses": 0
	}
	var ui := {"game": game, "profile": profile}
	sanctuary.action(ui, "san_toggle_REEDS")
	check(not profile.data.decorations.has("REEDS"), "Locked decoration unavailable")
	profile.start()
	sanctuary.check_guests(ui)
	game.ducks += 1
	profile.record(game)
	sanctuary.checkpoint(ui)
	check(sanctuary.caption(profile) == "SANCTUARY!", "Pending visitor")
	sanctuary.action(ui, "san_welcome")
	sanctuary.checkpoint(ui)
	check(profile.data.guests.get("KING CRUMB") == true, "Repeated checkpoint keeps welcome")
	profile.data.earned = 2500
	sanctuary.action(ui, "san_toggle_REEDS")
	var loaded := Profile.new(SAVE)
	check(loaded.data.decorations.get("REEDS", false), "Persist rank unlock at threshold")
	check(loaded.data.guests.get("KING CRUMB") == true, "Persist resident")
	check(loaded.data.mastery.get(0) == 5, "Persist completed trial")
	ui.profile = loaded
	loaded.data.blade = 1
	loaded.start()
	game.perfects = 0
	game.ducks = 12
	loaded.record(game)
	sanctuary.checkpoint(ui)
	sanctuary.checkpoint(ui)
	check(loaded.data.mastery.get(1) == 12, "Do not sum repeated checkpoints")
	loaded.start()
	game.ducks = 9
	loaded.record(game)
	sanctuary.checkpoint(ui)
	check(loaded.data.mastery.get(1) == 12, "Keep best single run per blade")
	game.ducks = 0
	game.near_misses = 3
	game.score = 30
	sanctuary.check_guests(ui)
	game.mode = "revenge"
	game.geese = 13
	sanctuary.check_guests(ui)
	game.ducks = 1
	sanctuary.checkpoint(ui)
	var guests: Dictionary = Profile.new(SAVE).data.guests
	check(guests.get("MOON BILL") == false, "Scored grazes invite Moon Bill")
	check(guests.get("GHOST HONK") == false, "Earlier revenge invitation survives a duck hit")
	DirAccess.remove_absolute(SAVE)
	if not failures:
		print("Sanctuary tests passed")
	quit(int(failures > 0))
