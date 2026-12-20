class_name Musica
extends Node
## Música del juego, estilo hard bounce (referencia: 240 KM/H, Adrián Mills, Serafina),
## generada por código y pegada al ritmo de las ramas.
## - El bombo cae en cada agarre. Mientras el juego va lento (menos de 95 pulsos
##   por minuto) la música va a doble tiempo, así arranca enérgica (160-190 BPM).
## - El bajo rebota en el contratiempo, entre bombo y bombo.
## Capas según la racha (main.gd pasa la intensidad):
##   0: bombo, bajo, clap, hats y riff de supersaw.
##   1 (racha 5): + hats en semicorcheas, bongós de selva y el riff completo.
##   2 (racha 10): + hoover, redoble que sube y bombo más fuerte: modo tenso.
## Los sonidos se arman una vez al cargar; después solo se mezclan. Para usar
## samples propios (por ejemplo, de FL Studio), se cargan en _armar_muestras()
## con los mismos nombres.

const RATE := 22050.0
const BUFFER := 0.12  # segundos de audio por adelantado
const GANANCIA := 0.7  # para que no sature cuando suenan muchas capas juntas
const BPM_DOBLE_TIEMPO := 95.0  # por debajo, la música va al doble

# Progresión de 4 compases en La menor: Lam - Fa - Sol - Mim (notas MIDI del bajo).
const BAJOS := [45, 41, 43, 40]
# Acorde de cada compás (Lam, Fa, Sol, Mim): intervalos sobre el bajo.
const ACORDES := [[0, 3, 7], [0, 4, 7], [0, 4, 7], [0, 3, 7]]
# Riff de supersaw en corcheas (2 por tiempo, 16 tiempos). -1 = silencio.
const RIFF := [
	69, -1, 69, 72, -1, 76, -1, 74,   72, -1, 69, -1, 76, -1, 74, 72,
	65, -1, 65, 69, -1, 72, -1, 74,   72, -1, 69, -1, 65, -1, 67, 69,
	67, -1, 67, 71, -1, 74, -1, 76,   74, -1, 71, -1, 79, -1, 76, 74,
	64, -1, 64, 67, -1, 71, -1, 72,   71, -1, 67, -1, 64, -1, 71, -1]
# En el nivel 0 solo suenan las notas marcadas (el riff "pelado").
const RIFF_BASE := [1, 0, 1, 0, 0, 1, 0, 0]

var volumen := 0.0  # volumen general (sube y baja suave)
var volumen_objetivo := 0.6
var vol_musica := 1.0  # lo elige el jugador con la ruedita (0..1)
var vol_efectos := 1.0  # avisos y efectos mezclados acá (0..1)
var _ef := Vector2.ZERO  # parte de efectos de la última muestra mezclada
var nivel := 0.0  # intensidad suavizada 0..2

var _player: AudioStreamPlayer
var _gen: AudioStreamGeneratorPlayback
var _muestras := {}
var _voces: Array = []  # [muestra, posición, volumen, paneo, es_efecto]
var _paso_hecho := -1  # última semicorchea disparada
var _factor := 2  # 2 = doble tiempo
var _offset := 0  # para que el conteo de pasos siga parejo al cambiar de factor
var _rng := RandomNumberGenerator.new()

## Avisos para jugar sin mirar. main.gd pone acá una función que, dado un pulso
## del juego, devuelve {"rama": lado de la rama que se agarra en ese pulso (0 = nada),
## "bicho": lado del bicho que se cachetea medio pulso después (0 = nada),
## "trampa": lo mismo pero para un panal, que NO hay que cachetear}.
var consulta_avisos: Callable
var _aviso_hecho := -1  # último cuarto de pulso del juego revisado
# Cadena de tambores: después de cada PERFECTO suena un "ta-ka" de tambor
# que lleva al próximo agarre, así los golpes quedan encadenados en ritmo.
var _cadena_paso := -1000  # paso del último agarre perfecto
var _cadena_racha := 0
var _aullido_lado := 1.0
var _filtro := 0.0  # 1 = música apagada (pasa-bajos) por un agarre "casi"; baja sola
var _lp := Vector2.ZERO


func _ready() -> void:
	_rng.seed = 1234
	_armar_muestras()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = BUFFER
	_player = AudioStreamPlayer.new()
	_player.stream = stream
	_player.volume_db = -3.0
	add_child(_player)
	_player.play()
	_gen = _player.get_stream_playback()


## Lo llama main.gd cada cuadro. `pulso`: en qué pulso va el juego (los enteros
## son los agarres); `seg_pulso`: cuánto dura un pulso; `intensidad`: 0, 1 o 2.
func actualizar(pulso: float, seg_pulso: float, intensidad: int, delta: float) -> void:
	nivel = move_toward(nivel, float(intensidad), delta * 1.5)
	volumen = move_toward(volumen, volumen_objetivo, delta * 0.8)
	_filtro = maxf(_filtro - delta / 0.3, 0.0)
	_elegir_factor(pulso, 60.0 / seg_pulso)
	if _gen == null:
		return
	var libres := _gen.get_frames_available()
	if libres <= 0:
		return
	var en_cola := int(BUFFER * RATE) - libres
	var latencia := AudioServer.get_output_latency()
	# Si el juego saltó (reinicio), retomar desde donde está.
	var paso_ahora := _paso_de(pulso + (en_cola / RATE + latencia) / seg_pulso)
	if _paso_hecho < 0 or absi(paso_ahora - _paso_hecho) > 8:
		_paso_hecho = paso_ahora - 1

	var salida := PackedVector2Array()
	salida.resize(libres)
	for j in libres:
		var tiempo := (en_cola + j) / RATE + latencia
		var pj := pulso + tiempo / seg_pulso
		var paso := _paso_de(pj)
		while paso > _paso_hecho:
			_paso_hecho += 1
			_disparar(_paso_hecho)
		_revisar_avisos(pj)
		var mus := _mezclar()
		# Pasa-bajos breve cuando perdés el envión (agarre "casi").
		_lp += (mus - _lp) * lerpf(1.0, 0.06, _filtro)
		var m := _lp * volumen * vol_musica * GANANCIA + _ef * 0.85 * vol_efectos * GANANCIA
		salida[j] = Vector2(clampf(m.x, -1.0, 1.0), clampf(m.y, -1.0, 1.0))
	_gen.push_buffer(salida)


func _paso_de(pulso: float) -> int:
	return floori(pulso * 4.0 * _factor) + _offset


## Doble tiempo mientras el juego va lento; al cambiar, el conteo sigue parejo.
func _elegir_factor(pulso: float, bpm: float) -> void:
	var nuevo := 2 if bpm < BPM_DOBLE_TIEMPO else 1
	if nuevo != _factor:
		var antes := _paso_de(pulso)
		_factor = nuevo
		_offset += antes - _paso_de(pulso)


func _mezclar() -> Vector2:
	var l := 0.0
	var r := 0.0
	var el := 0.0
	var er := 0.0
	var k := 0
	while k < _voces.size():
		var v: Array = _voces[k]
		var m: PackedFloat32Array = v[0]
		var p: int = v[1]
		if p >= m.size():
			_voces.remove_at(k)
			continue
		var x: float = m[p] * v[2]
		if v[4]:
			el += x * (1.0 - maxf(v[3], 0.0))
			er += x * (1.0 + minf(v[3], 0.0))
		else:
			l += x * (1.0 - maxf(v[3], 0.0))
			r += x * (1.0 + minf(v[3], 0.0))
		v[1] = p + 1
		k += 1
	_ef = Vector2(el, er)
	return Vector2(l, r)


## Avisos de sonido, en tiempo del juego (no de la música), paneados al lado:
## - medio pulso antes de cada agarre, un "toc" suave del lado de la rama (preparate);
## - justo en el agarre, el "toc" fuerte del mismo lado (¡ahora!). Izquierda grave, derecha aguda;
## - en el momento del cachetazo, un silbido del lado del bicho.
## Suenan siempre, toques o no: son la guía, no la respuesta a la tecla.
func _revisar_avisos(pj: float) -> void:
	var c := floori(pj * 4.0)
	if _aviso_hecho < 0 or absi(c - _aviso_hecho) > 8:
		_aviso_hecho = c - 1
	while c > _aviso_hecho:
		_aviso_hecho += 1
		if not consulta_avisos.is_valid():
			continue
		var q := posmod(_aviso_hecho, 4)
		if q == 0:
			var lado: int = consulta_avisos.call(_aviso_hecho / 4).rama
			if lado != 0:
				_tocar("aviso_izq" if lado < 0 else "aviso_der", 0.55, 0.9 * lado, true)
		elif q == 2:
			var prox: int = consulta_avisos.call(_aviso_hecho / 4 + 1).rama
			if prox != 0:
				_tocar("aviso_izq" if prox < 0 else "aviso_der", 0.2, 0.9 * prox, true)
			var q4: Dictionary = consulta_avisos.call(_aviso_hecho / 4)
			if q4.bicho != 0:
				_tocar("silbido_izq" if q4.bicho < 0 else "silbido_der", 0.45, 0.9 * q4.bicho, true)
			elif q4.get("trampa", 0) != 0:
				_tocar("zumbido", 0.35, 0.9 * q4.trampa, true)  # panal: ¡no cachetear!


## Suena un efecto en la mezcla, paneado (-1 izquierda, 1 derecha).
func efecto(nombre: String, vol: float, paneo := 0.0) -> void:
	_tocar(nombre, vol, paneo, true)


## Dispara lo que toca en la semicorchea `paso` (4 por tiempo, loop de 16 tiempos).
## Nota (MIDI) del perfecto número `n` de la racha: sube por el acorde que está
## sonando en este compás (dos octavas), y arriba de todo va y viene.
func nota_perfecto(n: int) -> int:
	var compas := posmod(_paso_hecho, 64) / 16
	var raiz: int = BAJOS[compas] + 12
	var tonos := []
	for octava in 2:
		for iv in ACORDES[compas]:
			tonos.append(raiz + 12 * octava + iv)
	tonos.append(raiz + 24)
	if n <= tonos.size():
		return tonos[n - 1]
	var vaiven := [4, 5, 6, 5]
	return tonos[vaiven[(n - tonos.size() - 1) % vaiven.size()]]


## main.gd avisa un agarre "casi": la música se apaga 0,3 s como si perdieras el envión.
func envion_perdido() -> void:
	_filtro = 1.0


## main.gd avisa cada PERFECTO (en el pulso entero `pulso`) con la racha que lleva.
func perfecto(pulso: float, racha: int) -> void:
	_cadena_paso = _paso_de(roundf(pulso))
	_cadena_racha = racha


func _disparar(paso: int) -> void:
	_tambores_cadena(paso)
	var s := posmod(paso, 64)
	var tiempo := s / 4
	var sub := s % 4
	var compas := tiempo / 4
	var bajo: int = BAJOS[compas]
	var n1 := nivel >= 0.5
	var n2 := nivel >= 1.5

	# --- Base, siempre: bombo en cada tiempo, bajo rebotando en el contratiempo ---
	if sub == 0:
		_tocar("bombo", 0.75 if n2 else 0.65)
	if sub == 2:
		_tocar("bajo_%d" % bajo, 0.42)
		_tocar("hat_abierto", 0.16, 0.25)
	if sub == 3 and (n1 or tiempo % 2 == 1):
		_tocar("bajo_%d" % (bajo + 12), 0.22)  # rebote de octava
	if sub == 0 and tiempo % 2 == 1:
		_tocar("clap", 0.4)
	# Riff de supersaw en corcheas (pelado en el nivel 0, completo desde la racha de 5).
	if sub % 2 == 0:
		var i := tiempo * 2 + sub / 2
		var nota: int = RIFF[i]
		if nota >= 0 and (n1 or RIFF_BASE[i % 8] == 1):
			_tocar("stab_%d" % nota, 0.2, 0.15 if i % 2 == 0 else -0.15)

	# --- Racha de 5: hats, bongós bien al frente y monos aullando ---
	if n1:
		_tocar("hat", 0.12 if sub == 2 else 0.07, -0.35)
		# Bongós en todas las semicorcheas: agudo-agudo-grave-agudo.
		if sub == 2:
			_tocar("bongo_grave", 0.28, -0.45)
		elif sub != 0 or tiempo % 2 == 1:
			_tocar("bongo_agudo", 0.22 if sub == 1 else 0.16, 0.45)
		# Un mono aúlla cada dos compases (cada compás en el modo tenso), de un lado y del otro.
		if s % (16 if n2 else 32) == 4:
			_aullido_lado = -_aullido_lado
			_tocar("aullido_%d" % _rng.randi_range(0, 1), 0.22, 0.6 * _aullido_lado)

	# --- Racha de 10: modo tenso ---
	if n2:
		# Hoover en el primer tiempo de cada compás.
		if sub == 0 and tiempo % 4 == 0:
			_tocar("hoover_%d" % (bajo + 24), 0.24)
		# Redoble que crece en el último compás del loop.
		if compas == 3:
			var crece := float(s - 48) / 16.0
			_tocar("redoble", 0.08 + 0.22 * crece, _rng.randf_range(-0.2, 0.2))


## Redoble de tambor en semicorcheas entre un perfecto y el próximo agarre
## ("ta-ka-ta-ka"), más tupido con más racha.
func _tambores_cadena(paso: int) -> void:
	var por_pulso := 4 * _factor
	var d := paso - _cadena_paso
	if d <= 0 or d >= por_pulso:
		return
	var semi := d * 4.0 / por_pulso  # posición en semicorcheas (0..4)
	var en_semi := is_equal_approx(semi, roundf(semi))
	if not en_semi and _cadena_racha < 10:
		return  # fusas solo con racha de 10
	if is_equal_approx(semi, 1.0) and _cadena_racha < 5:
		return  # con poca racha deja respirar el primer golpe
	var agudo := int(d) % 2 == 1
	var vol := (0.24 if agudo else 0.27) * (0.7 if not en_semi else 1.0)
	_tocar("tambor_agudo" if agudo else "tambor_medio", vol, 0.3 if agudo else -0.3, true)


func _tocar(nombre: String, vol: float, paneo := 0.0, es_efecto := false) -> void:
	var m = _muestras.get(nombre)
	if m == null:
		return
	if _voces.size() > 28:
		_voces.remove_at(0)
	_voces.append([m, 0, vol, paneo, es_efecto])


# ---------------------------------------------------------------- Sonidos

func _armar_muestras() -> void:
	_muestras["bombo"] = _bombo()
	_muestras["clap"] = _clap()
	_muestras["hat"] = _ruido(0.035, 1.0, 12.0)
	_muestras["hat_abierto"] = _ruido(0.16, 1.0, 5.0)
	_muestras["redoble"] = _redoble()
	_muestras["bongo_agudo"] = _bongo(440.0)
	_muestras["bongo_grave"] = _bongo(270.0)
	_muestras["tambor_medio"] = tambor(210.0, _rng)
	_muestras["tambor_agudo"] = tambor(330.0, _rng)
	_muestras["aullido_0"] = _aullido(520.0)
	_muestras["aullido_1"] = _aullido(640.0)
	_muestras["aviso_izq"] = _bloque(700.0)
	_muestras["aviso_der"] = _bloque(1250.0)
	_muestras["silbido_izq"] = _silbido(900.0)
	_muestras["silbido_der"] = _silbido(1500.0)
	_muestras["hojas"] = _hojas()
	_muestras["zumbido"] = _zumbido()
	_muestras["grunido"] = _grunido()
	for b in BAJOS:
		_muestras["bajo_%d" % b] = _bajo(_hz(b))
		_muestras["bajo_%d" % (b + 12)] = _bajo(_hz(b + 12))
		_muestras["hoover_%d" % (b + 24)] = _hoover(_hz(b + 24))
	var notas := {}
	for n in RIFF:
		if n >= 0:
			notas[n] = true
	for n in notas:
		_muestras["stab_%d" % n] = _stab(_hz(n))


static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (midi - 69) / 12.0)


func _buffer(seg: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seg * RATE))
	return b


static func _saturar(x: float, empuje: float) -> float:
	return tanh(x * empuje) / tanh(empuje)


## Bombo hard: golpe con click, barrido de tono rápido y saturación fuerte.
func _bombo() -> PackedFloat32Array:
	var b := _buffer(0.32)
	var fase := 0.0
	for i in b.size():
		var t := i / RATE
		fase += TAU * (48.0 + 210.0 * exp(-t * 32.0)) / RATE
		var cuerpo := sin(fase) * exp(-t * 7.0)
		var click := _rng.randf_range(-1.0, 1.0) * exp(-t * 400.0) * 0.6
		b[i] = _saturar(cuerpo + click, 3.5) * minf((0.32 - t) / 0.03, 1.0)
	return b


## Bajo rebotón: dos sierras desafinadas, filtro que se cierra y saturación.
func _bajo(f: float) -> PackedFloat32Array:
	var b := _buffer(0.17)
	var lp := 0.0
	for i in b.size():
		var t := i / RATE
		var s1 := fmod(f * t, 1.0) * 2.0 - 1.0
		var s2 := fmod(f * 1.01 * t, 1.0) * 2.0 - 1.0
		var corte := 0.05 + 0.5 * exp(-t * 30.0)
		lp += ((s1 + s2) * 0.5 - lp) * corte
		var env := minf(t * 600.0, 1.0) * exp(-t * 14.0)
		b[i] = _saturar(lp * 1.6 + sin(TAU * f * t) * 0.6, 2.0) * env
	return b


## Stab de supersaw: 5 sierras desafinadas, corto y brillante.
func _stab(f: float) -> PackedFloat32Array:
	var b := _buffer(0.22)
	var desafines := [-0.012, -0.006, 0.0, 0.006, 0.012]
	var lp := 0.0
	for i in b.size():
		var t := i / RATE
		var x := 0.0
		for d in desafines:
			x += fmod(f * (1.0 + d) * t + d * 7.0, 1.0) * 2.0 - 1.0
		x /= 5.0
		lp += (x - lp) * (0.25 + 0.4 * exp(-t * 20.0))
		b[i] = lp * minf(t * 500.0, 1.0) * exp(-t * 9.0)
	return b


## Hoover: sierras muy desafinadas que bajan de tono al entrar (el clásico "uuaa").
func _hoover(f: float) -> PackedFloat32Array:
	var b := _buffer(0.9)
	var fases := [0.0, 0.0, 0.0, 0.0]
	var desafines := [-0.03, -0.01, 0.012, 0.028]
	var lp := 0.0
	for i in b.size():
		var t := i / RATE
		var glide := 1.0 + 0.35 * exp(-t * 9.0)
		var x := 0.0
		for k in 4:
			fases[k] = fmod(fases[k] + f * glide * (1.0 + desafines[k]) / RATE, 1.0)
			x += fases[k] * 2.0 - 1.0
		x = x / 4.0 + 0.4 * sin(TAU * f * 0.5 * t)
		lp += (x - lp) * 0.3
		var env := minf(t * 80.0, 1.0) * clampf((0.9 - t) / 0.4, 0.0, 1.0)
		b[i] = _saturar(lp, 1.5) * env
	return b


func _clap() -> PackedFloat32Array:
	var b := _buffer(0.2)
	var prev := 0.0
	for i in b.size():
		var t := i / RATE
		var x := _rng.randf_range(-1.0, 1.0)
		var hp := x - prev
		prev = x
		var golpes := 0.0
		for g in [0.0, 0.011, 0.022]:
			if t >= g:
				golpes = maxf(golpes, exp(-(t - g) * 120.0))
		var cola := exp(-t * 18.0) * 0.5
		b[i] = hp * maxf(golpes, cola) * 0.8
	return b


func _redoble() -> PackedFloat32Array:
	var b := _buffer(0.12)
	for i in b.size():
		var t := i / RATE
		var ruido := _rng.randf_range(-1.0, 1.0) * exp(-t * 25.0)
		var tono := sin(TAU * 190.0 * t) * exp(-t * 40.0)
		b[i] = ruido * 0.7 + tono * 0.5
	return b


func _ruido(seg: float, vol: float, caida: float) -> PackedFloat32Array:
	var b := _buffer(seg)
	var prev := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		var x := _rng.randf_range(-1.0, 1.0)
		b[i] = (x - prev) * vol * 0.5 * exp(-t * caida) * minf(t * 20.0, 1.0)
		prev = x
	return b


## Bloque de madera: "toc" seco y claro que corta la mezcla.
func _bloque(f: float) -> PackedFloat32Array:
	var b := _buffer(0.09)
	for i in b.size():
		var t := i / RATE
		b[i] = (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.7 * t) * exp(-t * 60.0)) * exp(-t * 45.0)
	return b


## Silbido que sube (aviso de cachetazo).
func _silbido(f: float) -> PackedFloat32Array:
	var b := _buffer(0.14)
	var fase := 0.0
	for i in b.size():
		var t := i / RATE
		fase += TAU * f * (0.7 + 0.6 * t / 0.14) / RATE
		b[i] = sin(fase) * sin(PI * t / 0.14)
	return b


## Zumbido de abejas (aviso de trampa y castigo al cachetear el panal).
func _zumbido() -> PackedFloat32Array:
	var b := _buffer(0.5)
	for i in b.size():
		var t := i / RATE
		var f := 220.0 + 25.0 * sin(TAU * 7.0 * t)
		var saw := fmod(f * t, 1.0) * 2.0 - 1.0
		var env := minf(t * 30.0, 1.0) * clampf((0.5 - t) / 0.15, 0.0, 1.0)
		b[i] = saw * 0.5 * env * (0.7 + 0.3 * sin(TAU * 23.0 * t))
	return b


## "Frrsh" de hojas (aviso de que va a salir un bicho).
func _hojas() -> PackedFloat32Array:
	var b := _buffer(0.35)
	var prev := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		var x := _rng.randf_range(-1.0, 1.0)
		b[i] = (x - prev * 0.6) * sin(PI * t) * (0.6 + 0.4 * sin(t * 60.0)) * 0.7
		prev = x
	return b


func _bongo(f: float) -> PackedFloat32Array:
	var b := _buffer(0.15)
	var fase := 0.0
	for i in b.size():
		var t := i / RATE
		fase += TAU * f * (1.0 + 0.3 * exp(-t * 40.0)) / RATE
		b[i] = (sin(fase) + 0.3 * _rng.randf_range(-1.0, 1.0) * exp(-t * 80.0)) * exp(-t * 25.0)
	return b


## Gruñido de cocodrilo: grave, áspero y con un "clac" de mandíbula al final.
func _grunido() -> PackedFloat32Array:
	var b := _buffer(0.7)
	var fase := 0.0
	var prev := 0.0
	for i in b.size():
		var t := i / RATE
		var hz := lerpf(95.0, 70.0, t / 0.7)
		fase += hz / RATE
		var sierra := 2.0 * fposmod(fase, 1.0) - 1.0
		var aspero := 0.55 + 0.45 * sin(TAU * 23.0 * t)  # vibra como garganta
		var env := minf(t / 0.05, 1.0) * clampf((0.55 - t) / 0.2, 0.0, 1.0)
		var x := _rng.randf_range(-1.0, 1.0)
		var v := _saturar((sierra * 0.8 + x * 0.25) * aspero * env, 2.5)
		if t > 0.58:  # clac
			var tc := t - 0.58
			v += (x - prev) * exp(-tc * 90.0) * 1.2
		prev = x
		b[i] = v * 0.7
	return b


## Tambor de selva (tipo djembé): golpe con parche que baja de tono y chasquido de mano.
## Es estático para que sfx.gd use el mismo sonido en el golpe del agarre.
static func tambor(f: float, rng: RandomNumberGenerator, seg := 0.3) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(seg * RATE))
	var fase := 0.0
	var prev := 0.0
	for i in b.size():
		var t := i / RATE
		fase += TAU * f * (1.0 + 0.6 * exp(-t * 60.0)) / RATE
		var cuerpo := sin(fase) + 0.35 * sin(fase * 2.32) * exp(-t * 30.0)
		var x := rng.randf_range(-1.0, 1.0)
		var mano := (x - prev) * exp(-t * 120.0) * 0.6
		prev = x
		b[i] = _saturar((cuerpo * exp(-t * 14.0) + mano) * 0.9, 1.6)
	return b


## Mono aullando (como los gibones): "uuu-ÚUP" que sube y se acelera, con vibrato.
func _aullido(f: float) -> PackedFloat32Array:
	var b := _buffer(0.75)
	var fase := 0.0
	var inicios := [0.0, 0.15, 0.28, 0.39, 0.5]
	var largos := [0.14, 0.12, 0.1, 0.1, 0.22]
	for i in b.size():
		var t := i / RATE
		var v := 0.0
		for k in inicios.size():
			var tt: float = t - inicios[k]
			if tt < 0.0 or tt > largos[k]:
				continue
			var u: float = tt / largos[k]
			var sube := 1.0 + 0.12 * k  # cada "uup" un poco más agudo
			var hz := f * sube * (0.75 + 0.55 * u * u) * (1.0 + 0.03 * sin(TAU * 11.0 * t))
			fase += TAU * hz / RATE
			var env := sin(PI * u) * (0.7 + 0.1 * k)
			v = (sin(fase) + 0.25 * sin(fase * 2.0) + 0.08 * sin(fase * 3.0)) * env
		b[i] = v * 0.8
	return b


static func _transponer(m: PackedFloat32Array, factor: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(int(m.size() / factor))
	for i in o.size():
		o[i] = m[mini(int(i * factor), m.size() - 1)]
	return o


## Arma un .wav de muestra (sin el juego) para escuchar la música: va pasando
## por los 3 niveles de intensidad al tempo de juego que se le pase.
## Con `con_agarres` simula un PERFECTO en cada pulso (tambor del agarre + cadena).
func exportar_wav(ruta: String, seg_pulso: float, pulsos_por_nivel: int, con_agarres := false) -> void:
	if _muestras.is_empty():
		_armar_muestras()
	# El golpe del agarre sube por la pentatónica de La, como en el juego.
	var sfx_tmp: Node = load("res://scripts/sfx.gd").new()
	var base: AudioStreamWAV = sfx_tmp._chime()
	sfx_tmp.free()
	var crudo := base.data
	var base_m := PackedFloat32Array()
	base_m.resize(crudo.size() / 2)
	for k in base_m.size():
		base_m[k] = crudo.decode_s16(k * 2) / 32000.0
	var ultimo_pulso := -1
	volumen = 1.0
	_voces.clear()
	_paso_hecho = -1
	_offset = 0
	_factor = 2 if 60.0 / seg_pulso < BPM_DOBLE_TIEMPO else 1
	var total := int(pulsos_por_nivel * 3 * seg_pulso * RATE)
	var datos := PackedByteArray()
	datos.resize(total * 4)
	for i in total:
		var pulso := i / RATE / seg_pulso
		nivel = float(mini(int(pulso / pulsos_por_nivel), 2))
		if con_agarres and int(pulso) > ultimo_pulso:
			ultimo_pulso = int(pulso)
			var racha := ultimo_pulso + 1
			perfecto(float(ultimo_pulso), racha)
			var nota := nota_perfecto(racha)
			_voces.append([_transponer(base_m, pow(2.0, (nota - 69) / 12.0)), 0, 0.8, 0.0, true])
		var paso := _paso_de(pulso)
		while paso > _paso_hecho:
			_paso_hecho += 1
			_disparar(_paso_hecho)
		var m := _mezclar() * GANANCIA + _ef * 0.85 * GANANCIA
		datos.encode_s16(i * 4, int(clampf(m.x, -1.0, 1.0) * 30000.0))
		datos.encode_s16(i * 4 + 2, int(clampf(m.y, -1.0, 1.0) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	w.stereo = true
	w.data = datos
	w.save_to_wav(ruta)
	_voces.clear()
	_paso_hecho = -1
	volumen = 0.0
