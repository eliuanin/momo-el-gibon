class_name Sfx
extends Node
## Sonidos generados por código (no hace falta ningún archivo de audio).
## Cuando haya sonidos de verdad, se reemplazan acá cargando los .wav/.ogg.

const RATE := 22050

var _players := {}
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
	# Todo afinado en La para transponerlo a la nota del acorde que suena.
	_add("conga", _wav(Musica.conga(0)))  # BIEN: golpe sordo
	_add("slap", _wav(Musica.conga(1)))  # cachetazo: slap de conga
	_add("plop", _wav(Musica.plop()))  # cachetazo: plop de mono
	_add("raspon", _raspon())
	# PERFECTO: snap brillante + pluck de sinte (3 capas según la racha), de musica.gd.
	_add("snap", _wav(Musica.snap(RandomNumberGenerator.new())))
	for capa in 3:
		_add("pluck%d" % capa, _wav(Musica.pluck(capa)))
	_add("aire", _whoosh())
	_add("caida", _fall())
	_add("boing", _boing())
	_add("trueno", _trueno())
	_add("nam", _nam())
	_add("risa", _risa())


func play(name: String, pitch := 1.0, ganancia_db := 0.0) -> void:
	var p: AudioStreamPlayer = _players.get(name)
	if p:
		p.pitch_scale = pitch
		p.volume_db = linear_to_db(maxf(volumen, 0.0001)) + ganancia_db
		p.play()


func _add(name: String, stream: AudioStreamWAV) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	add_child(p)
	_players[name] = p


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


func _tone(freq: float, dur: float, vol: float, slide: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += TAU * (freq + slide * t) / RATE
		s[i] = sin(phase) * vol * pow(1.0 - t, 2.0)
	return _wav(s)






## Resbalón: raspón de manos contra la corteza que se apaga, con un tono que cae.
func _raspon() -> AudioStreamWAV:
	var n := int(0.22 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var lp := 0.0
	var fase := 0.0
	for i in n:
		var t := float(i) / n
		var x := float(i) / RATE
		var corte := lerpf(0.6, 0.05, t)  # el raspón se va oscureciendo
		lp += corte * (rng.randf_range(-1.0, 1.0) - lp)
		var crujido: float = 0.6 + 0.4 * signf(sin(TAU * 55.0 * x))  # textura de corteza
		fase += TAU * lerpf(320.0, 110.0, t) / RATE
		s[i] = (lp * 1.6 * crujido + sin(fase) * 0.35) * pow(1.0 - t, 1.5) * minf(t * 40.0, 1.0)
	return _wav(s)


func _whoosh() -> AudioStreamWAV:
	var n := int(0.16 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.15 + 0.3 * t)
		s[i] = lp * sin(PI * t) * 0.9
	return _wav(s)


func _fall() -> AudioStreamWAV:
	return _tone(700.0, 0.7, 0.3, -550.0)





## Risita de gibón: dos "uup" agudos que suben.
func _risa() -> AudioStreamWAV:
	var n := int(0.32 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var parte := fmod(t * 2.0, 1.0)  # dos sílabas
		var f := lerpf(700.0, 1300.0, parte) * (1.0 if t < 0.5 else 1.15)
		phase += TAU * f / RATE
		s[i] = sin(phase) * sin(PI * parte) * 0.25
	return _wav(s)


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


## Trueno: ruido grave que retumba.
func _trueno() -> AudioStreamWAV:
	var n := int(1.6 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / n
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.04)
		lp2 = lerpf(lp2, lp, 0.1)
		var env := minf(t * 30.0, 1.0) * pow(1.0 - t, 2.0) * (0.7 + 0.3 * sin(t * 25.0))
		s[i] = lp2 * 6.0 * env
	return _wav(s)


## "¡Ñam!" del cocodrilo: dos mordiscos graves y secos.
func _nam() -> AudioStreamWAV:
	var n := int(0.4 * RATE)
	var s := PackedFloat32Array()
	s.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in n:
		var x := float(i) / RATE
		var v := 0.0
		for g: float in [0.0, 0.16]:
			if x >= g:
				var tt: float = x - g
				v += (sin(TAU * lerpf(160.0, 60.0, minf(tt / 0.1, 1.0)) * tt) * 0.8 + rng.randf_range(-0.3, 0.3)) * exp(-tt * 25.0)
		s[i] = v * 0.8
	return _wav(s)
