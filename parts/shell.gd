extends Node
## Everything around the round, from journey.json: first start, result, home, levels, things that got ready, shop, places for
## ads, settings, saving, and the welcome for people who come back. The plan that journey.gd checked is the plan that runs.
## Needs save_file.gd, interruptions.gd, safe_area.gd and pretend_store.gd beside it. Then the main scene is a Node with:
##
##   extends "res://shell/shell.gd"
##   func _init() -> void:
##       game = preload("res://night.tscn")
##       look = {"paper": "#1D2440", "card": "#2B3560", "ink": "#FFF4DC", "main": "#F2B441", "on_main": "#2A1B00"}
##
## The scene in `game` is one round. It shows itself, knows nothing about menus and money, and has:
##   signal ended(won: bool, result: Dictionary)      # stars 0 to 3, coins, line: one sentence on why it went so
##   func begin(round: int, how: Dictionary) -> void  # from 1. how: seed (daily things), what (from `back`), easy (after losses
##       or a week away: your round has to be easier then), calm (less movement) and vibration (both from the settings)
##   func more(gives: String) -> void                 # only if an ad in the journey helps after a loss: go on playing
##
## Give the shell a face of its own by overriding these, or it looks like every other game:
##   func home_view() -> Control                      # the picture behind the home screen, or null
##   func screen(id: String) -> Control               # what is on a screen of your own from the journey, such as a collection
##   func item_view(id: String) -> Control            # a picture of a thing in the shop, or null
##   func round_done(won: bool, result: Dictionary) -> void   # keep what was made in the round. The save is written after it
##   func finished() -> void                          # the last level is won. Usually home. Say what comes next, or offer it
##   func bought(id: String) -> void                  # something is owned now. Also called for each owned thing at the start
## A Control over the whole screen as the root of the round takes every touch away from _unhandled_input(): use _gui_input()
## there, or mouse_filter IGNORE. "opens" counts played rounds for screens and things that come back, and won levels for all
## else, such as a new rule. `ask` from the journey is not built, because notifications and ratings need addons.
## For tests call forget(): the save lies in three files, and deleting one of them only brings the backup.
## Buttons that only you need ("500 coins") go into `tests`. They get a screen of their own, which a released game does not have.
## `save.data.mine` belongs to the game, for example for the collection. Before a release replace `store`, see pretend_store.gd.

const Save := preload("save_file.gd")
const Stops := preload("interruptions.gd")
const Safe := preload("safe_area.gd")
const Store := preload("pretend_store.gd")
const OURS := ["game", "result", "home", "pause", "settings", "shop", "levels"]
const NAMES := {"en": "English", "tr": "Türkçe", "de": "Deutsch", "es": "Español", "pt": "Português"}
const SAY := {
	"en": {"play": "Play", "next": "Next", "again": "Again", "home": "Home", "levels": "All levels", "shop": "Shop", "settings": "Settings", "pause": "Pause", "on": "Go on", "back": "Back", "won": "Done!", "lost": "Not this time", "level": "Level {n}", "ready": "ready", "hours": "in {n} h", "soon": "Opens in {n}: {what}", "open": "New: {what}", "sound": "Sound", "music": "Music", "vibration": "Vibration", "calm": "Less movement", "restore": "Restore purchases", "over": "Start over", "sure": "Really? Tap again", "easy": "An easier one", "ad": "AD", "ad_place": "An ad will be shown here", "watch": "Watch an ad: {what}", "owned": "yours", "test": "Test shop, no money is taken", "failed": "That did not work. Nothing was charged", "waiting": "Waiting for approval", "welcome": "Good to see you", "kept": "Everything is where you left it.", "gift": "A present for you: {n}", "warm": "We begin with an easy round.", "lesson": "Show me again how it works", "try": "Try: away for {n} days", "language": "Language", "coins": "{n} coins", "again_ok": "Everything is back", "testing": "For testing only"},
	"tr": {"play": "Oyna", "next": "Sonraki", "again": "Tekrar", "home": "Ana ekran", "levels": "Bölümler", "shop": "Mağaza", "settings": "Ayarlar", "pause": "Ara", "on": "Devam", "back": "Geri", "won": "Oldu!", "lost": "Bu sefer olmadı", "level": "Bölüm {n}", "ready": "hazır", "hours": "{n} saat sonra", "soon": "{n} tur sonra: {what}", "open": "Yeni: {what}", "sound": "Ses", "music": "Müzik", "vibration": "Titreşim", "calm": "Daha az hareket", "restore": "Satın alınanları geri yükle", "over": "Baştan başla", "sure": "Emin misin? Tekrar dokun", "easy": "Daha kolay bir tane", "ad": "REKLAM", "ad_place": "Burada reklam çıkacak", "watch": "Reklam izle: {what}", "owned": "senin", "test": "Deneme mağazası, para alınmaz", "failed": "Olmadı. Para çekilmedi", "waiting": "Onay bekleniyor", "welcome": "Seni görmek güzel", "kept": "Her şey bıraktığın yerde.", "gift": "Sana bir hediye: {n}", "warm": "Kolay bir turla başlıyoruz.", "lesson": "Nasıl oynandığını tekrar göster", "try": "Dene: {n} gün ara", "language": "Dil", "coins": "{n} jeton", "again_ok": "Her şey geri geldi", "testing": "Yalnızca deneme için"},
	"de": {"play": "Spielen", "next": "Weiter", "again": "Nochmal", "home": "Start", "levels": "Alle Level", "shop": "Laden", "settings": "Einstellungen", "pause": "Pause", "on": "Weiterspielen", "back": "Zurück", "won": "Geschafft!", "lost": "Diesmal nicht", "level": "Level {n}", "ready": "bereit", "hours": "in {n} Std.", "soon": "In {n}: {what}", "open": "Neu: {what}", "sound": "Ton", "music": "Musik", "vibration": "Vibration", "calm": "Weniger Bewegung", "restore": "Käufe wiederherstellen", "over": "Von vorn beginnen", "sure": "Wirklich? Nochmal tippen", "easy": "Ein leichteres", "ad": "WERBUNG", "ad_place": "Hier kommt Werbung hin", "watch": "Werbung ansehen: {what}", "owned": "gehört dir", "test": "Testladen, es wird nichts bezahlt", "failed": "Das hat nicht geklappt. Es wurde nichts bezahlt", "waiting": "Wartet auf Zustimmung", "welcome": "Schön, dass du da bist", "kept": "Alles ist noch da.", "gift": "Ein Geschenk für dich: {n}", "warm": "Wir beginnen mit einer leichten Runde.", "lesson": "Zeig mir noch einmal, wie es geht", "try": "Probe: {n} Tage weg", "language": "Sprache", "coins": "{n} Münzen", "again_ok": "Alles ist wieder da", "testing": "Nur zum Testen"},
	"es": {"play": "Jugar", "next": "Siguiente", "again": "Otra vez", "home": "Inicio", "levels": "Niveles", "shop": "Tienda", "settings": "Ajustes", "pause": "Pausa", "on": "Seguir", "back": "Volver", "won": "¡Hecho!", "lost": "Esta vez no", "level": "Nivel {n}", "ready": "listo", "hours": "en {n} h", "soon": "En {n}: {what}", "open": "Nuevo: {what}", "sound": "Sonido", "music": "Música", "vibration": "Vibración", "calm": "Menos movimiento", "restore": "Restaurar compras", "over": "Empezar de cero", "sure": "¿Seguro? Toca otra vez", "easy": "Uno más fácil", "ad": "ANUNCIO", "ad_place": "Aquí irá un anuncio", "watch": "Ver un anuncio: {what}", "owned": "es tuyo", "test": "Tienda de prueba, no se cobra nada", "failed": "No ha funcionado. No se ha cobrado nada", "waiting": "Esperando aprobación", "welcome": "Qué bien verte", "kept": "Todo sigue donde lo dejaste.", "gift": "Un regalo para ti: {n}", "warm": "Empezamos con una ronda fácil.", "lesson": "Enséñame otra vez cómo se juega", "try": "Prueba: {n} días fuera", "language": "Idioma", "coins": "{n} monedas", "again_ok": "Todo ha vuelto", "testing": "Solo para pruebas"},
	"pt": {"play": "Jogar", "next": "Próximo", "again": "De novo", "home": "Início", "levels": "Fases", "shop": "Loja", "settings": "Ajustes", "pause": "Pausa", "on": "Continuar", "back": "Voltar", "won": "Conseguiu!", "lost": "Desta vez não", "level": "Fase {n}", "ready": "pronto", "hours": "em {n} h", "soon": "Em {n}: {what}", "open": "Novo: {what}", "sound": "Som", "music": "Música", "vibration": "Vibração", "calm": "Menos movimento", "restore": "Restaurar compras", "over": "Começar do zero", "sure": "Tem certeza? Toque de novo", "easy": "Uma mais fácil", "ad": "ANÚNCIO", "ad_place": "Aqui vai um anúncio", "watch": "Ver um anúncio: {what}", "owned": "é seu", "test": "Loja de teste, nada é cobrado", "failed": "Não funcionou. Nada foi cobrado", "waiting": "Aguardando aprovação", "welcome": "Que bom ver você", "kept": "Tudo está onde você deixou.", "gift": "Um presente para você: {n}", "warm": "Começamos com uma rodada fácil.", "lesson": "Mostre de novo como se joga", "try": "Teste: {n} dias fora", "language": "Idioma", "coins": "{n} moedas", "again_ok": "Tudo voltou", "testing": "Só para testes"},
}

var game: PackedScene
var plan := "res://journey.json"
var rounds := 12                 # how many levels there are. 0: it goes on for ever, without a list of levels
var look := {}                   # paper, card, ink, soft, main, on_main, good, corner (0 to 48), font (a path)
var say := {}                    # other words: {"tr": {"play": "Yola çık", "level": "{n}. gece"}}
var save: Save
var store: Node
var stops: Node
var j := {}                      # the journey
var at := ""                     # the screen that is open
var playing: Node                # the round that runs
var testing := OS.is_debug_build()      # false in a released game
var tests := {}                    # the game's own buttons for testing, {"500 coins": Callable}. Never put them anywhere else
var now := Callable()            # tests can pretend another time (seconds)

var _u := 1.0
var _round := 1
var _how := {}
var _layer: CanvasLayer
var _root: Control
var _theme: Theme
var _last := {}                  # the last result
var _wants := ""                 # what an ad was watched for
var _rebuild := Callable()

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(plan))
	if read is Dictionary:
		j = read
	else:
		push_error("Shell: cannot read %s. In an export, add *.json to the include filter" % plan)
	rounds = int(_dict("round").get("count", rounds))
	save = Save.new("user://game.json", 1, {"next": 1, "stars": {}, "coins": 0, "played": 0, "losses": 0, "seen": 0, "taken": {}, "orders": [], "owned": [], "seconds": 0.0,
		"ad_at": -1.0e9, "day": 0, "ads_today": {}, "language": "", "sound": true, "music": true, "vibration": true, "calm": false, "mine": {}})
	save.read()
	store = Store.new()
	store.purchased.connect(_on_purchased)
	store.failed.connect(func(_id: String, why: String) -> void: _note(_t("waiting" if why == "pending" else "failed")) if why != "cancelled" else null)
	store.ad_done.connect(_on_ad)
	add_child(store)
	stops = Stops.new()
	stops.can_pause = func() -> bool: return at == "game"
	stops.save_now.connect(_keep)
	stops.paused.connect(_pause)
	stops.leave_asked.connect(func() -> void: _home() if at != "home" and _is_open("home") else stops.leave())
	add_child(stops)
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)
	get_viewport().size_changed.connect(_resized)
	_sounds()
	_make_theme()
	for id: Variant in save.data.owned:
		bought(id)
	store.look()
	var away: float = (_now() - save.data.seen) / 86400.0 if save.data.seen else 0.0
	_mark_time()
	if save.data.played == 0:
		play(1)                  # a new player starts in the game
	elif away >= 1.0:
		_welcome(int(away))
	elif _is_open("home"):
		_home()
	else:
		play(save.data.next)

func _process(delta: float) -> void:
	if at == "game" and not get_tree().paused:
		save.data.seconds += delta

# ---- to override ----

func home_view() -> Control:
	return null

func screen(_id: String) -> Control:
	return null

func item_view(_id: String) -> Control:
	return null

func round_done(_won: bool, _result: Dictionary) -> void:
	pass

func finished() -> void:
	if _is_open("home"):
		_home()
	else:
		play(1)

func bought(_id: String) -> void:
	pass

func forget() -> void:
	for end: String in Save.ENDS:
		DirAccess.remove_absolute(save.path + end)
	store.forget()
	save.read()

# ---- a round ----

func play(round: int, how := {}) -> void:
	_round = round
	_how = how
	_drop()
	at = "game"
	playing = game.instantiate()
	playing.process_mode = PROCESS_MODE_PAUSABLE
	add_child(playing)
	playing.connect("ended", _ended)
	playing.call("begin", round, how.merged({"calm": save.data.calm, "vibration": save.data.vibration}))
	_open(_bar)

func _ended(won: bool, result: Dictionary) -> void:
	if at != "game":
		return
	var d := save.data
	_last = {"won": won, "stars": int(result.get("stars", 1 if won else 0)), "coins": int(result.get("coins", 0)), "line": str(result.get("line", "")), "doubled": false, "opened": []}
	var before := {}
	for what: String in _dict("opens"):
		before[what] = _count(what)
	d.played += 1
	d.coins += _last.coins
	d.losses = 0 if won else d.losses + 1
	if won and not _how.has("what"):
		d.stars[str(_round)] = maxi(int(d.stars.get(str(_round), 0)), _last.stars)
		d.next = maxi(d.next, _round + 1) if rounds <= 0 else clampi(_round + 1, d.next, rounds)
	if _how.has("what"):
		d.taken[_how.what] = _now()
	for what: String in _dict("opens"):
		if int(_dict("opens")[what]) == _count(what) and int(_dict("opens")[what]) != before[what]:
			_last.opened.append(what)
	round_done(won, result)
	_keep()
	at = "result"
	_open(_result)

func _result() -> void:
	var won: bool = _last.won
	var box := _sheet(_t("won" if won else "lost"))
	if _last.stars > 0:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in 3:
			row.add_child(Star.new(76 * _u, _c("main") if i < _last.stars else Color(_c("ink"), 0.18)))
		box.add_child(row)
	if _last.line:
		box.add_child(_text(_last.line, 30))
	if _last.coins:
		box.add_child(_text("+" + _t("coins", _last.coins), 30))
	for what: String in _last.opened:
		box.add_child(_text(_t("open", 0, _name(what)), 30, "main"))
	if _last.opened.is_empty():
		var near := [1 << 30, ""]
		for what: String in _dict("opens"):
			var left := int(_dict("opens")[what]) - _count(what)
			if left > 0 and left < near[0] and what != "home":
				near = [left, what]
		if near[1]:
			box.add_child(_text(_t("soon", near[0], _name(near[1])), 26, "soft"))
	var offer := _offer("after_win" if won else "after_loss")
	if not offer.is_empty() and not _last.doubled and (won or playing.has_method("more")):
		box.add_child(_button(str(offer.gives) if _paid_for_no_ads() else _t("watch", 0, str(offer.gives)), func() -> void: _watch(offer), false))
	if not won and save.data.losses >= 5:
		box.add_child(_button(_t("easy"), func() -> void: _leave_result(func() -> void: play(_round, {"easy": true})), false))
	if won:
		var goes_home: bool = _is_open("home") and (_how.has("what") or rounds > 0 and _round >= rounds)
		box.add_child(_button(_t("home" if goes_home else "next"), func() -> void: _leave_result(_go_on)))
		if goes_home:
			return
	else:
		box.add_child(_button(_t("again"), func() -> void: _leave_result(func() -> void: play(_round, _how))))
	if _is_open("home"):
		box.add_child(_button(_t("home"), func() -> void: _leave_result(_home), false))

func _go_on() -> void:
	if _how.has("what") and _is_open("home"):
		_home()
	elif rounds > 0 and _round >= rounds and not _how.has("what"):
		finished()
	else:
		play(save.data.next if _how.has("what") else (_round + 1 if rounds <= 0 else mini(_round + 1, rounds)))

# ---- ads ----

## The rule for full-screen ads stands in the journey, and only here is it carried out: after the result, never before it.
func _leave_result(then: Callable) -> void:
	var moment := "after_win" if _last.won else "after_loss"
	for a: Dictionary in _list("ads"):
		if a.get("kind") == "full" and a.get("where") in [moment, "after_round"] and _may_ad(a):
			save.data.ad_at = save.data.seconds
			_keep()
			_ad(then, int(a.get("seconds", 5)))
			return
	then.call()

func _may_ad(a: Dictionary) -> bool:
	return save.data.played >= int(a.get("from_round", 0)) and save.data.seconds - save.data.ad_at >= float(a.get("every", 0)) and not _paid_for_no_ads()

func _paid_for_no_ads() -> bool:
	return _list("shop").any(func(s: Dictionary) -> bool: return s.get("kind") == "no_ads" and s.id in save.data.owned)

func _offer(moment: String) -> Dictionary:
	if int(_now() / 86400.0) != save.data.day:
		save.data.day = int(_now() / 86400.0)
		save.data.ads_today = {}
	for a: Dictionary in _list("ads"):
		if a.get("kind") == "chosen" and a.get("where") in [moment, "after_round"] and save.data.played >= int(a.get("from_round", 0)) and int(save.data.ads_today.get(str(a.get("gives")), 0)) < int(a.get("a_day", 99)):
			return a
	return {}

func _watch(a: Dictionary) -> void:
	var what := str(a.get("gives", ""))
	save.data.ads_today[what] = int(save.data.ads_today.get(what, 0)) + 1
	if _paid_for_no_ads():                # the reward stays, the ad is gone
		_wants = what
		_on_ad("", true)
		return
	save.data.ad_at = save.data.seconds   # whoever chose one has paid already
	_ad(func() -> void:
		_wants = what
		store.show_ad("chosen"), 3)

func _on_ad(_kind: String, rewarded: bool) -> void:
	if _wants == "" or at != "result":
		return
	_wants = ""
	if not rewarded:
		_open(_result)
	elif _last.won:
		save.data.coins += _last.coins
		_last.coins *= 2
		_last.doubled = true
		_keep()
		_open(_result)
	else:
		save.data.losses -= 1
		save.data.played -= 1
		var gives: Array = _list("ads").filter(func(a: Dictionary) -> bool: return a.get("kind") == "chosen" and a.get("where") in ["after_loss", "after_round"])
		at = "game"
		_open(_bar)
		playing.call("more", str(gives[0].gives))

## Only the place where an ad will be. The real one comes from an addon.
func _ad(then: Callable, seconds: int) -> void:
	var state := {"left": mini(seconds, 5)}
	_open(func() -> void:
		var box := _page(_t("ad"))
		box.add_child(_text(_t("ad_place"), 32))
		var b := _button(str(state.left), func() -> void:
			if state.left <= 0:
				then.call())
		b.disabled = state.left > 0
		box.add_child(b)
		var clock := Timer.new()
		clock.timeout.connect(func() -> void:
			state.left -= 1
			b.text = str(state.left) if state.left > 0 else _t("on")
			b.disabled = state.left > 0
			if state.left <= 0:
				clock.stop())
		b.add_child(clock)
		if state.left > 0:
			clock.start(1.0)
		else:
			b.text = _t("on"))

# ---- screens ----

func _home() -> void:
	_drop()
	at = "home"
	_open(func() -> void:
		var back := home_view()
		_root.add_child(_full(ColorRect.new()))
		(_root.get_child(-1) as ColorRect).color = _c("paper")
		if back:
			_root.add_child(_full(back))
		var box := _column(_safe(true))
		var name_ := _text(str(j.get("game", "")), 60)
		box.add_child(name_)
		if save.data.coins:
			box.add_child(_text(_t("coins", save.data.coins), 30))
		var gap := Control.new()
		gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(gap)
		for b: Dictionary in _list("back"):
			if save.data.played >= int(b.get("from_round", 0)):
				var left := _hours_left(b)
				var t := _button("%s · %s" % [str(b.what), _t("ready") if left <= 0 else _t("hours", ceili(left))], func() -> void: play(save.data.next, {"what": str(b.what), "seed": int(_now() / 3600.0 / maxf(float(b.get("hours", 24)), 1))}), false)
				t.disabled = left > 0
				box.add_child(t)
		box.add_child(_button("%s · %s" % [_t("play"), _t("level", save.data.next)], func() -> void: play(save.data.next)))
		var row := HFlowContainer.new()
		row.alignment = FlowContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("h_separation", int(14 * _u))
		row.add_theme_constant_override("v_separation", int(14 * _u))
		if rounds > 0 and _is_open("levels"):
			row.add_child(_button(_t("levels"), _levels, false, true))
		for id: String in _dict("screens"):
			if not id in OURS and _is_open(id):
				var inside := screen(id)
				if inside:
					inside.free()
					row.add_child(_button(_title(id), func() -> void: _own(id), false, true))
		if not _list("shop").is_empty() and _is_open("shop"):
			row.add_child(_button(_t("shop"), _shop, false, true))
		row.add_child(_button(_t("settings"), _settings, false, true))
		box.add_child(row))

func _own(id: String) -> void:
	at = id
	_open(func() -> void:
		var box := _page(_title(id))
		var inside := screen(id)
		inside.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(inside)
		box.add_child(_button(_t("play"), func() -> void: play(save.data.next)))
		box.add_child(_button(_t("back"), _home, false)))

func _levels() -> void:
	at = "levels"
	_open(func() -> void:
		var box := _page(_t("levels"))
		var grid := HFlowContainer.new()
		grid.alignment = FlowContainer.ALIGNMENT_CENTER
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", int(14 * _u))
		grid.add_theme_constant_override("v_separation", int(14 * _u))
		for n in range(1, rounds + 1):
			var b := _button(str(n), func() -> void: play(n), n == save.data.next, true)
			b.custom_minimum_size = Vector2(120, 120) * _u
			b.disabled = n > save.data.next
			var stars := HBoxContainer.new()
			stars.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stars.add_theme_constant_override("separation", 0)
			for i in int(save.data.stars.get(str(n), 0)):
				stars.add_child(Star.new(26 * _u, _c("main") if n != save.data.next else _c("on_main")))
			b.add_child(stars)
			stars.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, int(8 * _u))
			grid.add_child(b)
		box.add_child(_scroll(grid))
		box.add_child(_button(_t("back"), _home, false)))

func _shop() -> void:
	at = "shop"
	_open(func() -> void:
		var box := _page(_t("shop"))
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", int(18 * _u))
		for s: Dictionary in _list("shop"):
			var mine: bool = s.id in save.data.owned
			var card := PanelContainer.new()
			var v := VBoxContainer.new()
			var view := item_view(s.id)
			if view:
				view.custom_minimum_size.y = maxf(view.custom_minimum_size.y, 200 * _u)
				view.mouse_filter = Control.MOUSE_FILTER_IGNORE
				v.add_child(view)
			v.add_child(_text(str(s.id), 34))
			if s.has("about"):
				v.add_child(_text(str(s.about), 26, "soft"))
			var once: bool = s.get("kind") in ["unlock", "no_ads", "looks", "season"]
			var b := _button(_t("owned") if mine else "%.2f %s" % [float(s.get("price", 0)), j.get("currency", "$")], func() -> void: store.buy(s.id, once), not mine)
			b.disabled = mine
			v.add_child(b)
			card.add_child(v)
			list.add_child(card)
		list.add_child(_text(_t("test"), 24, "soft"))
		box.add_child(_scroll(list))
		box.add_child(_button(_t("restore"), _restore, false))
		box.add_child(_button(_t("back"), _home, false)))

func _restore() -> void:
	store.restore()
	_note(_t("again_ok"))

func _settings() -> void:
	at = "settings"
	_open(func() -> void:
		var box := _page(_t("settings"))
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", int(14 * _u))
		for key: String in ["sound", "music", "vibration", "calm"]:
			if key == "music" and AudioServer.get_bus_index("Music") < 0:
				continue
			var c := _button(_t(key), Callable(), false)
			c.alignment = HORIZONTAL_ALIGNMENT_LEFT
			c.name = key
			var knob := Switch.new(Vector2(96, 52) * _u, save.data[key], _c("main"), Color(_c("ink"), 0.3), _c("card"))
			c.add_child(knob)
			knob.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
			knob.offset_left = -118 * _u
			knob.offset_right = -22 * _u
			knob.offset_top = -26 * _u
			knob.offset_bottom = 26 * _u
			c.pressed.connect(func() -> void:
				save.data[key] = not save.data[key]
				knob.on = save.data[key]
				knob.queue_redraw()
				_sounds()
				_keep())
			list.add_child(c)
		var languages: Array = SAY.keys() if say.is_empty() else SAY.keys().filter(func(l: String) -> bool: return say.has(l) or l == _language())
		if languages.size() > 1:
			list.add_child(_button("%s: %s" % [_t("language"), NAMES[_language()]], func() -> void:
				save.data.language = languages[(languages.find(_language()) + 1) % languages.size()]
				_keep()
				_settings(), false))
		list.add_child(_button(_t("lesson"), func() -> void: play(1), false))
		if not _list("shop").is_empty():
			list.add_child(_button(_t("restore"), _restore, false))
		var over := _button(_t("over"), Callable(), false)
		over.pressed.connect(func() -> void:
			if over.text != _t("sure"):
				over.text = _t("sure")
				return
			var kept: Dictionary = save.data
			save.data = save.defaults.duplicate(true)
			for key: String in ["owned", "orders", "language", "sound", "music", "vibration", "calm"]:
				save.data[key] = kept[key]
			_mark_time()
			play(1))
		list.add_child(over)
		if testing:
			list.add_child(_button(_t("testing"), _testing, false))
		box.add_child(_scroll(list))
		box.add_child(_button(_t("back"), _home if _is_open("home") else func() -> void: play(save.data.next), false)))

## Buttons for whoever makes the game, on a screen of their own. A released game has neither the screen nor the way to it.
func _testing() -> void:
	if not testing:
		return
	_open(func() -> void:
		var box := _sheet(_t("testing"))
		var list := VBoxContainer.new()
		for days: int in [2, 8, 40]:
			list.add_child(_button(_t("try", days), func() -> void: _welcome(days), false))
		for name_: String in tests:
			list.add_child(_button(name_, tests[name_], false))
		box.add_child(_scroll(list))
		box.add_child(_button(_t("back"), _settings, false)))

func _pause() -> void:
	_open(func() -> void:
		var box := _sheet(_t("pause"))
		box.add_child(_button(_t("on"), func() -> void:
			stops.resume()
			_open(_bar)))
		box.add_child(_button(_t("again"), func() -> void:
			stops.resume()
			play(_round, _how), false))
		box.add_child(_button(_t("home") if _is_open("home") else _t("settings"), func() -> void:
			stops.resume()
			if _is_open("home"):
				_home()
			else:
				_drop()
				_settings(), false)))

func _bar() -> void:
	var b := _button("II", func() -> void: stops.pause(), false)
	b.name = "Pause"
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(92, 92) * _u
	_safe().add_child(b)

## Sent to one thing: a day away, what got ready. A week, an easy round. A month, the first lesson again.
func _welcome(days: int) -> void:
	_drop()
	at = "welcome"
	var gift := 0 if days < 3 else mini(days, 14) * 5
	save.data.coins += gift
	_keep()
	_open(func() -> void:
		var back := home_view()
		if back:
			_root.add_child(_full(back))
		var box := _sheet(_t("welcome"))
		box.add_child(_text(_t("kept"), 30))
		if gift:
			box.add_child(_text(_t("gift", _t("coins", gift)), 30, "main"))
		for b: Dictionary in _list("back"):
			if save.data.played >= int(b.get("from_round", 0)) and _hours_left(b) <= 0:
				box.add_child(_text("%s · %s" % [str(b.what), _t("ready")], 30))
		if days >= 7:
			box.add_child(_text(_t("warm"), 28, "soft"))
		box.add_child(_button(_t("play"), func() -> void: play(save.data.next, {"easy": true} if days >= 7 else {})))
		if days >= 30:
			box.add_child(_button(_t("lesson"), func() -> void: play(1), false))
		if _is_open("home"):
			box.add_child(_button(_t("home"), _home, false)))

# ---- shop ----

func _on_purchased(id: String, order: String) -> void:
	if not order in save.data.orders:
		save.data.orders.append(order)
		for s: Dictionary in _list("shop"):
			if s.id == id and s.get("kind") == "coins":
				save.data.coins += int(s.get("gives", 100))
	for s: Dictionary in _list("shop"):
		if s.id == id and s.get("kind") != "coins" and not id in save.data.owned:
			save.data.owned.append(id)
			bought(id)
	if save.write(true) == OK:
		store.finish(order)
	if at == "shop":
		_shop()

# ---- helpers ----

func _now() -> float:
	return now.call() if now.is_valid() else Time.get_unix_time_from_system()

func _mark_time() -> void:
	save.data.seen = maxf(_now(), save.data.seen)   # a clock that was set back earns nothing
	save.write()

func _keep() -> void:
	_mark_time()

func _list(key: String) -> Array:
	return j[key].filter(func(x: Variant) -> bool: return x is Dictionary) if j.get(key) is Array else []

func _dict(key: String) -> Dictionary:
	return j[key] if j.get(key) is Dictionary else {}

func _count(what: String) -> int:
	var by_rounds: bool = what in OURS or _dict("screens").has(what) or _list("back").any(func(b: Dictionary) -> bool: return b.get("what") == what)
	return save.data.played if by_rounds else int(save.data.next) - 1 + int(save.data.stars.has(str(rounds)))

func _is_open(id: String) -> bool:
	return save.data.played >= int(_dict("opens").get(id, _dict("opens").get("home", 0)))

func _hours_left(b: Dictionary) -> float:
	return float(b.get("hours", 24)) - (_now() - float(save.data.taken.get(str(b.what), 0))) / 3600.0

func _language() -> String:
	for l: String in [save.data.language, str(j.get("language", "")), OS.get_locale_language()]:
		if SAY.has(l):
			return l
	return "en"

func _t(key: String, n: Variant = 0, what := "") -> String:
	var l := _language()
	return str(say.get(l, {}).get(key, SAY[l][key])).replace("{n}", str(n)).replace("{what}", what)

## Our own screens have a name in each language, the rest is called as the journey says.
func _name(what: String) -> String:
	return _t(what) if what in OURS else (_title(what) if _dict("screens").has(what) else what)

func _title(id: String) -> String:
	return str(_dict("screens")[id].get("name", id.capitalize()))

func _c(key: String) -> Color:
	return Color(look.get(key, {"paper": "#22304A", "card": "#30415F", "ink": "#FFF6E5", "soft": "#B9C3D6", "main": "#F6B73C", "on_main": "#2B1C00"}.get(key, "#FF00FF")))

func _sounds() -> void:
	AudioServer.set_bus_mute(0, not save.data.sound)
	if AudioServer.get_bus_index("Music") >= 0:
		AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), not save.data.music)

func _drop() -> void:
	if is_instance_valid(playing):
		playing.queue_free()
	playing = null

func _resized() -> void:
	_make_theme()
	if _rebuild.is_valid():
		_open.call_deferred(_rebuild)

func _make_theme() -> void:
	var view := get_viewport().get_visible_rect().size
	_u = minf(minf(view.x, view.y) / 720.0, maxf(view.x, view.y) / 1150.0)
	_theme = Theme.new()
	if look.get("font", ""):
		_theme.default_font = load(look.font)
	_theme.default_font_size = int(32 * _u)
	var panel := _box(_c("card"), 32)
	_theme.set_stylebox("panel", "PanelContainer", panel)
	for kind: String in ["Button"]:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			_theme.set_color(state, kind, _c("ink"))
		_theme.set_color("font_disabled_color", kind, Color(_c("ink"), 0.55))
		_theme.set_stylebox("focus", kind, StyleBoxEmpty.new())
	_theme.set_color("font_color", "Label", _c("ink"))

func _box(color: Color, inside: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(int(float(look.get("corner", 24)) * _u))
	s.set_content_margin_all(inside * _u)
	return s

func _button(text: String, action: Callable, main := true, small := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0 if small else 420, 92 if small or not main else 116) * _u
	b.focus_mode = Control.FOCUS_NONE
	b.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	var color := _c("main") if main else _c("card").lerp(_c("ink"), 0.12)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var s := _box(color.darkened(0.12) if state == "pressed" else (Color(color, 0.45) if state == "disabled" else color), 14)
		s.content_margin_left = 26 * _u
		s.content_margin_right = 26 * _u
		if state != "pressed" and state != "disabled":
			s.border_color = color.darkened(0.28)
			s.border_width_bottom = int(6 * _u)
		b.add_theme_stylebox_override(state, s)
	if main:
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, _c("on_main"))
		b.add_theme_font_size_override("font_size", int(38 * _u))
	if action.is_valid():
		b.pressed.connect(action)
	return b

func _text(text: String, size: float, color := "ink") -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", int(size * _u))
	l.add_theme_color_override("font_color", _c(color))
	return l

func _full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _open(build: Callable) -> void:
	_rebuild = build
	if is_instance_valid(_root):
		_root.queue_free()
		_layer.remove_child(_root)
	_root = _full(Control.new())
	_root.theme = _theme
	_layer.add_child(_root)
	build.call()

func _safe(room := false) -> MarginContainer:
	var s: MarginContainer = Safe.new()
	s.extra = int((36 if room else 20) * _u)
	_root.add_child(s)
	return s

func _column(into: Container) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(18 * _u))
	v.custom_minimum_size.x = 0
	into.add_child(v)
	var view := get_viewport().get_visible_rect().size
	if view.x > view.y:          # lying phones and computers: a column in the middle
		v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.custom_minimum_size.x = 640 * _u
	return v

func _page(title: String) -> VBoxContainer:
	var paper := ColorRect.new()
	paper.color = _c("paper")
	_root.add_child(_full(paper))
	paper.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := _column(_safe(true))
	v.add_child(_text(title, 48))
	return v

func _sheet(title: String) -> VBoxContainer:
	var shade := ColorRect.new()
	shade.color = Color(_c("paper").darkened(0.5), 0.6)
	_root.add_child(_full(shade))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe(true).add_child(middle)
	var card := PanelContainer.new()
	card.custom_minimum_size.x = 560 * _u
	middle.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(20 * _u))
	card.add_child(v)
	v.add_child(_text(title, 48))
	if not save.data.calm:
		card.modulate.a = 0.0
		var t := card.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		t.tween_property(card, "modulate:a", 1.0, 0.15)
	return v

func _scroll(inside: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.add_child(inside)
	return s

func _note(text: String) -> void:
	var l := _text(text, 30)
	l.add_theme_stylebox_override("normal", _box(_c("card").darkened(0.3), 20))
	_root.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, int(90 * _u))
	l.custom_minimum_size.x = 520 * _u
	l.position.x = (get_viewport().get_visible_rect().size.x - 520 * _u) / 2
	l.create_tween().tween_callback(l.queue_free).set_delay(2.5)

class Switch extends Control:
	var on := false
	var colors: Array
	func _init(wide: Vector2, on_: bool, yes: Color, no: Color, knob: Color) -> void:
		custom_minimum_size = wide
		on = on_
		colors = [no, yes, knob]
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := size.y / 2
		var line := StyleBoxFlat.new()
		line.bg_color = colors[int(on)]
		line.set_corner_radius_all(int(r))
		draw_style_box(line, Rect2(Vector2.ZERO, size))
		draw_circle(Vector2(size.x - r if on else r, r), r * 0.76, colors[2])

class Star extends Control:
	var color := Color.WHITE
	func _init(wide: float, color_: Color) -> void:
		custom_minimum_size = Vector2(wide, wide)
		color = color_
		mouse_filter = MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var points := PackedVector2Array()
		for i in 10:
			points.append(size / 2 + Vector2.from_angle(-PI / 2 + i * PI / 5) * size.x * (0.46 if i % 2 == 0 else 0.21))
		draw_colored_polygon(points, color)
