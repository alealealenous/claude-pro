extends CanvasLayer
## Empat musim ala Eropa dan cuacanya. Partikel digambar di layar, warna dunia diatur main.gd.

signal season_changed(season: int)
signal day_changed(day: int)
signal weather_changed(weather: String)

const DAY_SECONDS := 540.0  # satu hari di game = 9 menit main
const DAYS_PER_SEASON := 30
const SEASON_SECONDS := DAY_SECONDS * DAYS_PER_SEASON
const NAMES := ["Musim semi", "Musim panas", "Musim gugur", "Musim dingin"]
const WEATHER_NAMES := {"clear": "Cerah", "cloudy": "Berawan", "rain": "Hujan", "snow": "Salju"}
# peluang cuaca tiap musim
const ODDS := [
	["clear", "clear", "cloudy", "rain"],
	["clear", "clear", "clear", "rain"],
	["clear", "cloudy", "cloudy", "rain"],
	["cloudy", "snow", "snow", "clear"],
]
const TINT := [Color(1, 1, 1), Color(1.06, 1.02, 0.92), Color(1.02, 0.9, 0.8), Color(0.88, 0.93, 1.05)]

const Screen := preload("res://scripts/screen.gd")
var season := 0
var year := 1
var weather := "clear"
var elapsed := 0.0  # detik sejak musim ini mulai

var _weather_left := 40.0
var _time := 0.0
var _drops: Array[Vector3] = []  # x, y, kecepatan acak
var _pad := Node2D.new()
var _rain := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 2
	add_child(_pad)
	_pad.draw.connect(_draw_sky)
	_rain.stream = load("res://assets/sounds/rain.wav")
	_rain.volume_db = -12
	_rain.finished.connect(_rain.play)
	add_child(_rain)
	var rng := RandomNumberGenerator.new()
	for i in 130:
		_drops.append(Vector3(rng.randf() * 1000.0, rng.randf() * 380.0, rng.randf_range(0.7, 1.3)))

func restore(new_season: int, new_elapsed: float) -> void:
	season = posmod(new_season, 4)
	elapsed = new_elapsed
	set_weather("clear")
	season_changed.emit(season)

func set_weather(value: String) -> void:
	weather = value
	if weather == "rain" and not _rain.playing:
		_rain.play()
	elif weather != "rain":
		_rain.stop()
	weather_changed.emit(weather)

## Tidur: loncat ke pagi hari berikutnya.
func sleep() -> void:
	var next := day() * DAY_SECONDS
	if next >= SEASON_SECONDS:
		if season == 3:
			year += 1
		restore(season + 1, 0.0)
	else:
		elapsed = next

## Dipanggil main.gd hanya saat permainan berjalan, jadi musim tidak lewat di menu.
func day() -> int:
	return int(elapsed / DAY_SECONDS) + 1

func advance(delta: float) -> void:
	var before := day()
	elapsed += delta
	if elapsed < SEASON_SECONDS and day() != before:
		day_changed.emit(day())
	if elapsed >= SEASON_SECONDS:
		if season == 3:
			year += 1
		restore(season + 1, 0.0)
		_weather_left = 20.0
	_weather_left -= delta
	if _weather_left <= 0.0:
		_weather_left = randf_range(90.0, 200.0)
		set_weather(ODDS[season][randi() % 4])

func label() -> String:
	return "Hari %d/%d, %s\n%s" % [day(), DAYS_PER_SEASON, NAMES[season].to_lower().trim_prefix("musim "), WEATHER_NAMES[weather]]

func _process(delta: float) -> void:
	_time += delta
	_pad.queue_redraw()

func _draw_sky() -> void:
	var view := Screen.size(_pad.get_parent())
	if weather != "clear":
		_pad.draw_rect(Rect2(Vector2.ZERO, view), Color(0.2, 0.25, 0.4, 0.22 if weather == "rain" else 0.12))
	var count := _drops.size()
	for i in count:
		var d := _drops[i]
		if weather == "rain":
			var x := fposmod(d.x - _time * 90.0, (view.x + 40.0)) - 20.0
			var y := fposmod(d.y + _time * 420.0 * d.z, (view.y + 20.0)) - 10.0
			_pad.draw_line(Vector2(x, y), Vector2(x - 3, y + 11), Color(0.75, 0.86, 1.0, 0.6), 1.0)
		elif weather == "snow":
			var x := fposmod(d.x + sin(_time + i) * 14.0, (view.x + 20.0)) - 10.0
			var y := fposmod(d.y + _time * 34.0 * d.z, (view.y + 20.0)) - 10.0
			_pad.draw_circle(Vector2(x, y), 1.2 + (i % 3) * 0.6, Color(1, 1, 1, 0.85))
		elif i < 26 and season in [0, 2]:
			# kelopak bunga di musim semi, daun kering di musim gugur
			var x := fposmod(d.x + _time * 22.0 * d.z + sin(_time * 2.0 + i) * 10.0, (view.x + 20.0)) - 10.0
			var y := fposmod(d.y + _time * 26.0 * d.z, (view.y + 20.0)) - 10.0
			var color := Color(1.0, 0.75, 0.82, 0.9)
			if season == 2:
				color = [Color("d9822b"), Color("b5532a"), Color("e0b23c")][i % 3]
			_pad.draw_rect(Rect2(x, y, 4, 3 if i % 2 else 2), color)
