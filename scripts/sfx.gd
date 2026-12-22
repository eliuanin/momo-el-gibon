class_name Sfx
extends Node
## Efectos de sonido. Los afinados a la música (conga, slap, plop, snap, pluck) y el
## boing se generan por código; el resto son los .wav de `sonidos/`, hechos con
## earshot a partir de grabaciones reales. Los que se repiten tienen varias tomas.

const RATE := 22050
const NOTA_MADERA := 64.5  # nota MIDI a la que suena madera.wav

var _players := {}  # nombre -> una o más tomas del mismo sonido
var _ultima := {}  # nombre -> última toma que sonó (para no repetirla)
var _web  # en el celular los toca el navegador (audio_web.gd)
static var _hechos := {}  # nombre -> tomas ya armadas (se arman una sola vez)
var volumen := 1.0  # lo elige el jugador con la ruedita (0..1)


func _ready() -> void:
	# Limitador suave en la salida (Master): bombo + eco + cachetazo en racha 10+
	# no saturan. Release largo para que no "bombee".
	if AudioServer.get_bus_effect_count(0) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -1.0
		lim.pre_gain_db = -1.0
		lim.release = 0.12
		AudioServer.add_bus_effect(0, lim)
	_web = AudioWeb.crear()
	if not _hechos.is_empty():
		for nombre in _hechos:
			for stream in _hechos[nombre].duplicate():
				_poner(nombre, stream)
		return
	# Todo afinado en La para transponerlo a la nota del acorde que suena.
	_add("conga", _wav(Musica.conga(0)))  # BIEN: golpe sordo
	_add("slap", _wav(Musica.conga(1)))  # cachetazo: slap de conga
	_add("plop", _wav(Musica.plop()))  # cachetazo: plop de mono
	for toma in [1, 2, 3, 4]:
		_add("cachetazo", _archivo("cachetazo_%d" % toma))  # la palmada, sobre el slap
	for toma in [1, 2, 3]:
		_add("risa", _archivo("risa_%d" % toma))
		_add("aire", _archivo("aire_%d" % toma))
	for nombre in ["raspon", "caida", "golpe_piso", "nam", "ptui", "trueno", "madera", "grito_brillo"]:
		_add(nombre, _archivo(nombre))
	# PERFECTO: snap brillante + pluck de sinte (3 capas según la racha), de musica.gd.
	_add("snap", _wav(Musica.snap(RandomNumberGenerator.new())))
	for capa in 3:
		_add("pluck%d" % capa, _wav(Musica.pluck(capa)))
	_add("boing", _boing())


func play(name: String, pitch := 1.0, ganancia_db := 0.0) -> void:
	var tomas: Array = _players.get(name, [])
	if tomas.is_empty():
		return
	var i := 0
	if tomas.size() > 1:
		i = (_ultima.get(name, 0) + randi_range(1, tomas.size() - 1)) % tomas.size()
		_ultima[name] = i
	if _web != null:
		_web.tocar(tomas[i], 0.0, maxf(volumen, 0.0001) * db_to_linear(ganancia_db), 0.0, AudioWeb.Bus.SFX, pitch)
		return
	var p: AudioStreamPlayer = tomas[i]
	p.pitch_scale = pitch
	p.volume_db = linear_to_db(maxf(volumen, 0.0001)) + ganancia_db
	p.play()


func _add(name: String, stream: AudioStreamWAV) -> void:
	_hechos.get_or_add(name, []).append(stream)
	_poner(name, stream)


func _poner(name: String, stream: AudioStreamWAV) -> void:
	if _web != null:
		var clave := "sfx_%s_%d" % [name, _players.get(name, []).size()]
		AudioWeb.cargar_wav(clave, stream)
		_players.get_or_add(name, []).append(clave)
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	_players.get_or_add(name, []).append(p)


func _archivo(nombre: String) -> AudioStreamWAV:
	return load("res://sonidos/%s.wav" % nombre)


func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


## "Boing" de dibujo animado al rebotar en el piso.
func _boing() -> AudioStreamWAV:
	var n := int(0.35 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f := 140.0 + 260.0 * t + 60.0 * sin(t * 40.0) * (1.0 - t)
		phase += TAU * f / RATE
		s[i] = sin(phase) * 0.5 * pow(1.0 - t, 1.5)
	return _wav(s)
