extends Node
## Placeholder beeps, made in code so there are no sound files to license.

const RATE := 22050
# name: [start pitch, end pitch, seconds, noise amount, volume]
const SOUNDS := {
	"swing": [700.0, 300.0, 0.09, 0.7, 0.25],
	"slam": [140.0, 45.0, 0.28, 0.5, 0.6],
	"hit": [420.0, 160.0, 0.1, 0.35, 0.4],
	"hurt": [330.0, 110.0, 0.2, 0.2, 0.4],
	"jump": [260.0, 520.0, 0.11, 0.0, 0.2],
	"swap": [520.0, 880.0, 0.12, 0.0, 0.25],
	"tick": [660.0, 660.0, 0.04, 0.0, 0.2],
	"ready": [900.0, 1200.0, 0.1, 0.0, 0.25],
	"deny": [180.0, 140.0, 0.12, 0.0, 0.3],
	"fire": [240.0, 90.0, 0.35, 0.8, 0.35],
	"ice": [1400.0, 600.0, 0.35, 0.25, 0.25],
	"splat": [300.0, 60.0, 0.3, 0.6, 0.4],
	"upgrade": [440.0, 1320.0, 0.5, 0.0, 0.3],
	"coin": [1050.0, 1500.0, 0.12, 0.0, 0.2],
	"heal": [520.0, 1040.0, 0.2, 0.0, 0.25],
	"splash": [500.0, 180.0, 0.2, 0.85, 0.25],
	"stroke": [380.0, 240.0, 0.12, 0.7, 0.18],
	"gust": [200.0, 120.0, 0.5, 0.95, 0.12],
	"caw": [620.0, 380.0, 0.22, 0.45, 0.3],
	"knock": [900.0, 500.0, 0.04, 0.15, 0.12],
	"drop": [500.0, 1100.0, 0.16, 0.0, 0.25],
	"rival_drop": [330.0, 440.0, 0.12, 0.0, 0.14],
	"crack": [1800.0, 200.0, 0.6, 0.65, 0.35],
	"hollow": [210.0, 150.0, 0.16, 0.1, 0.5],
	"talk": [880.0, 820.0, 0.03, 0.0, 0.1],
}

# Short tunes, made up for this game. name: [volume, [[pitch, seconds], ...]]
const TUNES := {
	"lost": [0.2, [[440.0, 0.14], [370.0, 0.14], [293.7, 0.4]]],
	"solved": [0.24, [[440.0, 0.09], [554.4, 0.09], [659.3, 0.09], [554.4, 0.09], [740.0, 0.14], [987.8, 0.4]]],
}

var players := {}
var played := {}                 # how often each has played, for the checks


func _ready() -> void:
	for key in SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = _make(SOUNDS[key])
		add_child(p)
		players[key] = p
	for key in TUNES:
		var p := AudioStreamPlayer.new()
		p.stream = _tune(TUNES[key])
		add_child(p)
		players[key] = p


func play(key: String) -> void:
	players[key].play()
	played[key] = played.get(key, 0) + 1


## The notes one after another, joined into one sound.
func _tune(t: Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	for note in t[1]:
		data.append_array(_make([note[0], note[0], note[1], 0.0, t[0]]).data)
	var wav := _make([440.0, 440.0, 0.01, 0.0, 0.0])
	wav.data = data
	return wav


func _make(s: Array) -> AudioStreamWAV:
	var count := int(RATE * s[2])
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in count:
		var k := i / float(count)
		phase += lerpf(s[0], s[1], k) / RATE
		var tone := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		var v: float = lerpf(tone, randf_range(-1.0, 1.0), s[3]) * (1.0 - k) * s[4]
		data.encode_s16(i * 2, int(v * 20000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = data
	return wav
