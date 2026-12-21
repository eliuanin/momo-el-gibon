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
# Eco del PERFECTO: la nota del pluck se repite 2 veces en corcheas de la música
# (ping-pong), así llena el hueco hasta el próximo agarre.
var _eco_paso := -1000  # paso del último agarre perfecto
var _eco_nota := 69
var _eco_capa := 0
var _eco_vol := 0.0
var _eco_fb := 0.45
var _aullido_lado := 1.0
var estampida := false  # main.gd: en la estampida se refuerza la percusión
var racha_actual := 0  # main.gd: con la racha se van sumando capas ("se arma la canción")
var tambores := false  # main.gd: Ritmo de Tambores, el tambor marca cada agarre
var _duck := 0.0  # 1 = la música se corre un toque para dejar pasar un golpe/aviso
var _ultima_riff := 69  # última nota del riff que sonó (el cachetazo la sigue en racha)
const CRITICOS := ["grunido", "zumbido"]  # avisos que corren la música (ducking)
var _filtro := 0.0  # 1 = música apagada (pasa-bajos) por un agarre "casi"; baja sola
var _lp := Vector2.ZERO


func _ready() -> void:
	_rng.seed = 1234
	_armar_muestras()
	# Los plucks del eco del PERFECTO se arman todos al cargar: armarlos la primera
	# vez que suena cada nota hacía un tirón en medio de la partida.
	for compas in BAJOS.size():
		var raiz: int = BAJOS[compas] + 24
		var iv: Array = ACORDES[compas]
		for nota in [raiz, raiz + iv[1], raiz + iv[2], raiz + 12]:
			for capa in 3:
				pluck_nota(capa, nota)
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
	# Se mezcla por tramos: en cada muestra donde toca algo (una semicorchea de la
	# música o un cuarto de pulso de los avisos) se disparan los sonidos, y entre
	# medio se suman las voces de corrido. Suena igual que mezclar muestra por
	# muestra, pero en el navegador cuesta mucho menos (antes pegaba tirones).
	_acc_l.resize(libres)
	_acc_r.resize(libres)
	_acc_el.resize(libres)
	_acc_er.resize(libres)
	_acc_l.fill(0.0)
	_acc_r.fill(0.0)
	_acc_el.fill(0.0)
	_acc_er.fill(0.0)
	var c_lp := lerpf(1.0, 0.06, _filtro)
	var g_mus := (0.6 if tambores else 1.0) * volumen * vol_musica * GANANCIA
	var g_ef := 0.85 * vol_efectos * GANANCIA
	var baja_duck := 1.0 / (0.1 * RATE)
	var j := 0
	while j < libres:
		var tiempo := (en_cola + j) / RATE + latencia
		var pj := pulso + tiempo / seg_pulso
		var paso := _paso_de(pj)
		while paso > _paso_hecho:
			_paso_hecho += 1
			_disparar(_paso_hecho)
		_revisar_avisos(pj)
		# Hasta dónde no toca nada nuevo: se estima con cuentas y se confirma con
		# la misma fórmula de muestra por muestra (así no cambia ni una muestra).
		var est := (float(_paso_hecho - _offset + 1) / (4.0 * _factor) - pulso) * seg_pulso - latencia
		est = minf(est, (float(_aviso_hecho + 1) / 4.0 - pulso) * seg_pulso - latencia)
		var fin := clampi(ceili(est * RATE) - en_cola, j + 1, libres)
		while fin > j + 1 and _toca_algo(fin - 1, pulso, seg_pulso, en_cola, latencia):
			fin -= 1
		while fin < libres and not _toca_algo(fin, pulso, seg_pulso, en_cola, latencia):
			fin += 1
		_mezclar(j, fin)
		var lx := _lp.x
		var ly := _lp.y
		var dk := _duck
		for i in range(j, fin):
			# Pasa-bajos breve cuando perdés el envión (agarre "casi").
			lx += (_acc_l[i] - lx) * c_lp
			ly += (_acc_r[i] - ly) * c_lp
			dk = maxf(dk - baja_duck, 0.0)  # ~100 ms
			var d := (1.0 - 0.4 * dk) * g_mus
			# Limitador suave (como _limitar, escrito acá para que sea más liviano).
			var x := lx * d + _acc_el[i] * g_ef
			var y := ly * d + _acc_er[i] * g_ef
			if absf(x) > 0.8:
				x = signf(x) * (0.8 + 0.2 * tanh((absf(x) - 0.8) / 0.2))
			if absf(y) > 0.8:
				y = signf(y) * (0.8 + 0.2 * tanh((absf(y) - 0.8) / 0.2))
			salida[i] = Vector2(x, y)
		_lp = Vector2(lx, ly)
		_duck = dk
		j = fin
	if libres > 0:
		_ef = Vector2(_acc_el[libres - 1], _acc_er[libres - 1])
	_gen.push_buffer(salida)


## ¿En la muestra `k` del buffer toca una semicorchea nueva o un aviso nuevo?
func _toca_algo(k: int, pulso: float, seg_pulso: float, en_cola: int, latencia: float) -> bool:
	var pk := pulso + ((en_cola + k) / RATE + latencia) / seg_pulso
	return _paso_de(pk) > _paso_hecho or floori(pk * 4.0) != _aviso_hecho


func _paso_de(pulso: float) -> int:
	return floori(pulso * 4.0 * _factor) + _offset


## Doble tiempo mientras el juego va lento; al cambiar, el conteo sigue parejo.
func _elegir_factor(pulso: float, bpm: float) -> void:
	fijar_factor(bpm, roundf(pulso))


## Cuántos tiempos de música entran en un pulso del juego (un agarre) a ese BPM.
static func factor_de(bpm: float) -> int:
	return 2 if bpm < BPM_DOBLE_TIEMPO else 1


func factor() -> int:
	return _factor


## En qué tiempo de la música (negras, contando desde el arranque) cae el pulso
## `pulso` del juego, con el factor de ahora. Los enteros son tiempos justos:
## posmod(tiempo, 4) da 0, 1, 2, 3 = tiempo 1, 2, 3, 4 del compás (clap en 2 y 4).
func tiempo_en(pulso: float) -> float:
	return (pulso * 4.0 * _factor + _offset) / 4.0


## main.gd lo llama en cada agarre con el BPM nuevo. El cambio de factor se hace
## justo en el agarre (`pulso_agarre`, entero), así el bombo sigue cayendo en los
## agarres. Al pasar a doble tiempo, el agarre cae siempre en el tiempo 1 o 3 (y
## el clap en el medio entre dos agarres); si hace falta se saltea un tiempo.
func fijar_factor(bpm: float, pulso_agarre: float) -> void:
	var nuevo := factor_de(bpm)
	if nuevo == _factor:
		return
	var n := roundf(pulso_agarre)
	var paso_n := 4 * roundi((roundi(n * 4.0 * _factor) + _offset) / 4.0)
	var salto := 0
	if nuevo == 2 and posmod(paso_n / 4, 2) == 1:
		salto = 4
	_factor = nuevo
	_offset = paso_n + salto - roundi(n * 4.0 * _factor)
	if _paso_hecho >= 0:
		_paso_hecho += salto


var _acc_l := PackedFloat64Array()
var _acc_r := PackedFloat64Array()
var _acc_el := PackedFloat64Array()
var _acc_er := PackedFloat64Array()


## Suma las voces que suenan en las muestras [desde, hasta) del buffer.
## Una voz que termina adentro del tramo se saca (como antes, muestra a muestra).
func _mezclar(desde: int, hasta: int) -> void:
	var largo := hasta - desde
	var k := 0
	while k < _voces.size():
		var v: Array = _voces[k]
		var m: PackedFloat32Array = v[0]
		var p: int = v[1]
		var n := mini(largo, m.size() - p)
		if n <= 0:
			_voces.remove_at(k)
			continue
		var vol: float = v[2]
		var paneo: float = v[3]
		var gl := 1.0 - maxf(paneo, 0.0)
		var gr := 1.0 + minf(paneo, 0.0)
		var al := _acc_el if v[4] else _acc_l
		var ar := _acc_er if v[4] else _acc_r
		var baja: float = v[5] if v.size() > 5 else 0.0
		if baja > 0.0:
			for i in n:  # eco apagándose
				vol = maxf(vol - baja, 0.0)
				var x: float = m[p + i] * vol
				al[desde + i] += x * gl
				ar[desde + i] += x * gr
			v[2] = vol
		else:
			for i in n:
				var x: float = m[p + i] * vol
				al[desde + i] += x * gl
				ar[desde + i] += x * gr
		v[1] = p + n
		if n < largo:
			_voces.remove_at(k)  # terminó adentro del tramo
			continue
		k += 1


## Avisos de sonido, en tiempo del juego (no de la música), paneados al lado:
## - medio pulso antes de cada agarre, un "toc" suave del lado de la rama (preparate);
## - justo en el agarre, el "toc" fuerte del mismo lado (¡ahora!). Izquierda grave, derecha aguda;
## - en el momento del cachetazo, un silbido del lado del bicho (en el medio entre
##   dos agarres, o junto con el agarre cuando la música ya no va a doble tiempo).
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
			var q0: Dictionary = consulta_avisos.call(_aviso_hecho / 4)
			var lado: int = q0.rama
			_silbido_bicho(q0.bicho_agarre, q0.trampa_agarre)  # cachetazo junto con el agarre
			if lado != 0:
				_tocar("aviso_izq" if lado < 0 else "aviso_der", 0.55, 0.9 * lado, true)
				if tambores:
					# Ritmo de Tambores: tambor seco y al frente justo en el agarre,
					# del lado de la rama; la música se corre para que se escuche limpio.
					_tocar("tambor_guia", 1.3, 0.6 * lado, true)
					_duck = 1.0
		elif q == 2:
			var prox: int = consulta_avisos.call(_aviso_hecho / 4 + 1).rama
			if prox != 0:
				_tocar("aviso_izq" if prox < 0 else "aviso_der", 0.2, 0.9 * prox, true)
				if tambores:
					_tocar("tambor_guia", 0.4, 0.6 * prox, true)  # "preparate": golpe suave antes
			var q4: Dictionary = consulta_avisos.call(_aviso_hecho / 4)
			_silbido_bicho(q4.bicho, q4.trampa)


## Silbido del lado del bicho en el momento justo del cachetazo (zumbido si es panal).
func _silbido_bicho(bicho: int, trampa: int) -> void:
	if bicho != 0:
		_tocar("silbido_izq" if bicho < 0 else "silbido_der", 0.45, 0.9 * bicho, true)
	elif trampa != 0:
		_tocar("zumbido", 0.35, 0.9 * trampa, true)  # panal: ¡no cachetear!


## Suena un efecto en la mezcla, paneado (-1 izquierda, 1 derecha).
func efecto(nombre: String, vol: float, paneo := 0.0) -> void:
	_tocar(nombre, vol, paneo, true)


## Dispara lo que toca en la semicorchea `paso` (4 por tiempo, loop de 16 tiempos).
## Arpegio del PERFECTO: 8 pasos cíclicos sobre el acorde que suena ahora
## (raíz, tercera, quinta, octava). Con racha de 5 salta una octava arriba.
const ARPEGIO := [0, 2, 1, 2, 3, 2, 1, 2]
const VOL_PERFECTO := [0.5, 0.58, 0.6]  # volumen del pluck por capa (sutil al principio)


func nota_perfecto(n: int) -> int:
	var compas := posmod(_paso_hecho, 64) / 16
	var raiz: int = BAJOS[compas] + 24  # zona media: redondo, no chilla
	var iv: Array = ACORDES[compas]
	var tonos := [raiz, raiz + iv[1], raiz + iv[2], raiz + 12]
	return tonos[ARPEGIO[(n - 1) % ARPEGIO.size()]]


## Capa del pluck según la racha: 0 limpio, 1 más brillante, 2 doble y gordo.
static func capa_perfecto(racha: int) -> int:
	return 2 if racha >= 10 else (1 if racha >= 5 else 0)


## main.gd avisa un agarre "casi": la música se apaga 0,3 s como si perdieras el envión.
func envion_perdido() -> void:
	_filtro = 1.0


## Ducking: la música baja un poco ~100 ms para que el golpe o el aviso se entienda.
func duck() -> void:
	_duck = 1.0


## Nota para el cachetazo: en racha 5+ sigue al riff (se funde con la canción);
## si no, la raíz del acorde. Queda en la zona media (MIDI 52..64).
func nota_cachetazo() -> int:
	var compas := posmod(_paso_hecho, 64) / 16
	var n: int = _ultima_riff if racha_actual >= 5 else BAJOS[compas] + 12
	while n > 64:
		n -= 12
	while n < 52:
		n += 12
	return n


## Nota del BIEN: tono del acorde actual, grave y sordo (zona MIDI 52..64).
func nota_bien(n: int) -> int:
	var nota := nota_perfecto(maxi(n, 1)) - 12
	while nota > 64:
		nota -= 12
	return nota


## main.gd avisa cada PERFECTO (en el pulso entero `pulso`) con la racha que lleva.
func perfecto(pulso: float, racha: int, nota: int, vol: float) -> void:
	_eco_paso = _paso_de(roundf(pulso))
	_eco_nota = nota
	_eco_capa = capa_perfecto(racha)
	_eco_vol = vol
	_eco_fb = 0.55 if racha >= 5 else 0.42


## Se cortó la racha: no más ecos, y los que suenan se apagan rápido pero sin clic.
func cortar_eco() -> void:
	_eco_paso = -1000
	for v in _voces:
		if v.size() > 5:
			v[5] = v[2] / (0.06 * RATE)  # se apaga en 60 ms


func _disparar(paso: int) -> void:
	_eco(paso)
	var s := posmod(paso, 64)
	var tiempo := s / 4
	var sub := s % 4
	var compas := tiempo / 4
	var bajo: int = BAJOS[compas]
	var n1 := nivel >= 0.5
	var n2 := nivel >= 1.5

	var pelada := racha_actual < 3 and not n1 and not estampida

	# --- Base, siempre: bombo en cada tiempo, bajo rebotando en el contratiempo ---
	# Sin racha suena pelada: sin hat abierto y con el clap más atrás.
	if sub == 0:
		_tocar("bombo", 0.75 if n2 else 0.65)
	if sub == 2:
		_tocar("bajo_%d" % bajo, 0.42)
		if not pelada:
			_tocar("hat_abierto", 0.16, 0.25)
	if sub == 3 and (n1 or tiempo % 2 == 1):
		_tocar("bajo_%d" % (bajo + 12), 0.22)  # rebote de octava
	if sub == 0 and tiempo % 2 == 1:
		_tocar("clap", 0.28 if pelada else 0.4)
	# --- Racha 3 y 4: entran hats y percusión de selva suave ---
	if not pelada and not n1:
		if sub == 2:
			_tocar("hat", 0.09, -0.35)
		if sub == 3:
			_tocar("bongo_agudo", 0.13, 0.45)
		if sub == 1 and tiempo % 2 == 1:
			_tocar("bongo_grave", 0.15, -0.45)
	# Riff de supersaw en corcheas (pelado en el nivel 0, completo desde la racha de 5).
	if sub % 2 == 0:
		var i := tiempo * 2 + sub / 2
		var nota: int = RIFF[i]
		if nota >= 0 and (n1 or RIFF_BASE[i % 8] == 1):
			_tocar("stab_%d" % nota, 0.14 if pelada else 0.2, 0.15 if i % 2 == 0 else -0.15)
			_ultima_riff = nota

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

	# --- Estampida: redoble en corcheas y bongós todo el tiempo ---
	if estampida:
		if sub % 2 == 0:
			_tocar("redoble", 0.16 if sub == 0 else 0.1, _rng.randf_range(-0.3, 0.3))
		if not n1 and sub == 3:
			_tocar("bongo_agudo", 0.22, 0.45)
		if not n1 and sub == 1:
			_tocar("bongo_grave", 0.24, -0.45)

	# --- Racha de 10: modo tenso ---
	if n2:
		# Hoover en el primer tiempo de cada compás.
		if sub == 0 and tiempo % 4 == 0:
			_tocar("hoover_%d" % (bajo + 24), 0.24)
		# Redoble que crece en el último compás del loop.
		if compas == 3:
			var crece := float(s - 48) / 16.0
			_tocar("redoble", 0.08 + 0.22 * crece, _rng.randf_range(-0.2, 0.2))


## Repeticiones del pluck del PERFECTO en las corcheas que siguen (izquierda, derecha).
func _eco(paso: int) -> void:
	var d := paso - _eco_paso
	if d != 2 and d != 4:
		return
	var rep := d / 2
	var m := pluck_nota(_eco_capa, _eco_nota)
	if _voces.size() > 28:
		_voces.remove_at(0)
	_voces.append([m, 0, _eco_vol * pow(_eco_fb, rep), -0.45 if rep == 1 else 0.45, true, 0.0])


var _plucks := {}


## Pluck de la capa dada transpuesto a la nota MIDI (se guarda para no recalcular).
func pluck_nota(capa: int, nota: int) -> PackedFloat32Array:
	var clave := capa * 1000 + nota
	if not _plucks.has(clave):
		if not _plucks.has(capa * 1000):
			_plucks[capa * 1000] = pluck(capa)
		_plucks[clave] = _transponer(_plucks[capa * 1000], pow(2.0, (nota - 69) / 12.0))
	return _plucks[clave]


func _tocar(nombre: String, vol: float, paneo := 0.0, es_efecto := false) -> void:
	var m = _muestras.get(nombre)
	if m == null:
		return
	if _voces.size() > 28:
		_voces.remove_at(0)
	if es_efecto and nombre in CRITICOS:
		_duck = 1.0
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
	_muestras["aullido_0"] = _aullido(520.0)
	_muestras["aullido_1"] = _aullido(640.0)
	_muestras["aviso_izq"] = _bloque(700.0)
	_muestras["aviso_der"] = _bloque(1250.0)
	_muestras["silbido_izq"] = _silbido(900.0)
	_muestras["silbido_der"] = _silbido(1500.0)
	_muestras["hojas"] = _hojas()
	_muestras["zumbido"] = _zumbido()
	_muestras["grunido"] = _grunido()
	_muestras["chiflido"] = _chiflido()
	_muestras["orangutan"] = _orangutan(105.0, 7)
	_muestras["orangutan_b"] = _orangutan(82.0, 8)
	_muestras["risotada"] = _risotada()
	_muestras["rafaga"] = _rafaga()
	_muestras["tambor_guia"] = _tambor_guia()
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


## Limitador suave: por debajo de 0,8 no toca nada; arriba redondea en vez de
## recortar, así el pluck + la música en racha 10 no saturan con clic.
static func _limitar(x: float) -> float:
	var ax := absf(x)
	if ax <= 0.8:
		return x
	return signf(x) * (0.8 + 0.2 * tanh((ax - 0.8) / 0.2))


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


## Tambor guía del Ritmo de Tambores: golpe seco, con cuerpo y ataque claro.
func _tambor_guia() -> PackedFloat32Array:
	var b := _buffer(0.2)
	var fase := 0.0
	var prev := 0.0
	for i in b.size():
		var t := i / RATE
		fase += TAU * 190.0 * (1.0 + 0.5 * exp(-t * 50.0)) / RATE
		var x := _rng.randf_range(-1.0, 1.0)
		var chasquido := (x - prev) * exp(-t * 120.0)
		prev = x
		b[i] = tanh((sin(fase) * exp(-t * 22.0) + chasquido * 0.7) * 1.6) * 0.9
	return b


## Ráfaga de viento: ruido filtrado que crece y se va, con silbido suave.
func _rafaga() -> PackedFloat32Array:
	var b := _buffer(2.4)
	var lp := 0.0
	var lp2 := 0.0
	var fase := 0.0
	for i in b.size():
		var t := float(i) / b.size()
		var env := pow(sin(PI * t), 1.5)
		var corte := 0.02 + 0.08 * env
		lp += corte * (_rng.randf_range(-1.0, 1.0) - lp)
		lp2 += corte * (lp - lp2)
		fase += TAU * lerpf(380.0, 620.0, env) / RATE
		b[i] = (lp2 * 9.0 + sin(fase) * 0.06 * env) * env * 0.8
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
	var b := _buffer(0.4)  # corto y seco
	var fase := 0.0
	var prev := 0.0
	for i in b.size():
		var t := i / RATE
		var hz := lerpf(95.0, 72.0, t / 0.4)
		fase += hz / RATE
		var sierra := 2.0 * fposmod(fase, 1.0) - 1.0
		var aspero := 0.55 + 0.45 * sin(TAU * 23.0 * t)  # vibra como garganta
		var env := minf(t / 0.015, 1.0) * clampf((0.38 - t) / 0.12, 0.0, 1.0)
		var x := _rng.randf_range(-1.0, 1.0)
		var v := _saturar((sierra * 0.8 + x * 0.25) * aspero * env, 2.5)
		if t > 0.58:  # clac
			var tc := t - 0.58
			v += (x - prev) * exp(-tc * 90.0) * 1.2
		prev = x
		b[i] = v * 0.7
	return b


## Pluck de sinte estilo hard bounce / eurodance, afinado en La 440: sierra con
## filtro pasa-bajos que se cierra rápido. Capa 0: limpio y suave. Capa 1: filtro más
## abierto (más brillante). Capa 2: además dos sierras desafinadas y octava arriba.
static func pluck(capa: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(0.32 * RATE))
	var fases := [0.0, 0.0, 0.0]
	var lp := 0.0
	var lp2 := 0.0
	# Filtro más cerrado que antes: tecla brillante pero redonda, sin filo arriba.
	var abre: float = [0.11, 0.17, 0.22][capa]
	var caida := 9.0
	for i in b.size():
		var t := i / RATE
		fases[0] += 440.0 / RATE
		fases[1] += 440.0 * 1.008 / RATE
		fases[2] += 880.0 * 0.996 / RATE
		var x: float = 2.0 * fposmod(fases[0], 1.0) - 1.0
		if capa >= 2:
			x = (x + (2.0 * fposmod(fases[1], 1.0) - 1.0) + 0.6 * (2.0 * fposmod(fases[2], 1.0) - 1.0)) / 2.2
		x = x * 0.6 + sin(TAU * fases[0]) * 0.5  # cuerpo de seno: más cálido
		var corte := 0.02 + abre * exp(-t * 18.0)  # el filtro se cierra: "pluck"
		lp += corte * (x - lp)
		lp2 += corte * (lp - lp2)
		b[i] = lp2 * exp(-t * caida) * minf(t * 3000.0, 1.0) * 0.9
	return b


## Conga afinada en La3 (MIDI 57), para transponer a la nota del acorde.
## tipo 0: golpe apagado y sordo (BIEN). tipo 1: slap seco con pegada (cachetazo).
static func conga(tipo: int) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int((0.16 if tipo == 0 else 0.13) * RATE))
	var r := RandomNumberGenerator.new()
	r.seed = 31 + tipo
	var fase := 0.0
	var fase2 := 0.0
	var lp := 0.0
	var prev := 0.0
	for i in b.size():
		var t := i / RATE
		var f := 220.0 * (1.0 + 0.35 * exp(-t * 60.0))  # el parche se estira y baja
		fase += f / RATE
		fase2 += f * 1.59 / RATE
		var ruido := r.randf_range(-1.0, 1.0)
		if tipo == 0:
			lp += 0.12 * (ruido - lp)
			b[i] = (sin(TAU * fase) * 0.8 + lp * 0.6 * exp(-t * 80.0)) * exp(-t * 26.0) * minf(t * 4000.0, 1.0) * 0.8
		else:
			var hp := ruido - prev  # chasquido de la palma
			prev = ruido
			lp += 0.35 * (hp - lp)
			var cuerpo := sin(TAU * fase) * 0.7 + sin(TAU * fase2) * 0.3
			b[i] = (cuerpo * exp(-t * 32.0) + lp * 1.1 * exp(-t * 70.0)) * minf(t * 4000.0, 1.0) * 0.85
	return b


## "¡Plop!" cómico de mono afinado en La4 (MIDI 69): globito que sube y se corta.
static func plop() -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(0.09 * RATE))
	var fase := 0.0
	for i in b.size():
		var t := i / RATE
		var u := t / 0.09
		fase += 440.0 * lerpf(0.75, 1.6, sqrt(u)) / RATE
		b[i] = sin(TAU * fase) * sin(PI * minf(u * 1.4, 1.0)) * 0.55
	return b


## Snap del acierto: transiente brillante de 40 ms, sin graves (no pisa el bombo).
static func snap(rng: RandomNumberGenerator) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(0.04 * RATE))
	var prev := 0.0
	var prev2 := 0.0
	for i in b.size():
		var t := i / RATE
		var x := rng.randf_range(-1.0, 1.0)
		var agudo := x - 2.0 * prev + prev2  # pasa-altos: solo brillo
		prev2 = prev
		prev = x
		b[i] = (agudo * 0.15 + sin(TAU * 2200.0 * t) * 0.2) * exp(-t * 120.0)
	return b


## Chiflido de mono: silbido que sube rápido y vuelve a bajar.
func _chiflido() -> PackedFloat32Array:
	var b := _buffer(0.45)
	var fase := 0.0
	for i in b.size():
		var t := i / RATE
		var u := t / 0.45
		fase += TAU * (1400.0 + 1300.0 * sin(PI * u)) / RATE
		b[i] = sin(fase) * sin(PI * u) * 0.5
	return b


## Risotada de mono: "ja-ja-ja-ja" agudo y nasal que baja.
func _risotada() -> PackedFloat32Array:
	var b := _buffer(0.6)
	var fase := 0.0
	for i in b.size():
		var t := i / RATE
		var golpe := fposmod(t, 0.12) / 0.12
		var hz := lerpf(950.0, 650.0, t / 0.6) * (1.0 + 0.15 * (1.0 - golpe))
		fase += TAU * hz / RATE
		var env := sin(PI * minf(golpe * 1.4, 1.0)) * (1.0 - t / 0.6 * 0.5)
		b[i] = (sin(fase) + 0.4 * sin(fase * 2.0) + 0.2 * sin(fase * 3.0)) * env * 0.4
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


## Llamado largo de orangután: rugidos graves y ásperos que se aceleran y suben,
## y terminan en un bramido largo. Distorsionado para que suene violento.
func _orangutan(f: float, semilla: int) -> PackedFloat32Array:
	var b := _buffer(1.35)
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var inicios := [0.0, 0.2, 0.37, 0.52, 0.65, 0.77, 0.88]
	var largos := [0.17, 0.15, 0.13, 0.11, 0.1, 0.09, 0.45]
	var fase := 0.0
	var y1 := 0.0
	var y2 := 0.0
	for i in b.size():
		var t := i / RATE
		var x := 0.0
		var fc := 500.0
		for k in inicios.size():
			var tt: float = t - inicios[k]
			if tt < 0.0 or tt > largos[k]:
				continue
			var u: float = tt / largos[k]
			var hz := f * (1.0 + 0.11 * k) * lerpf(0.8, 1.2, sqrt(u))
			fase += hz / RATE
			var env := minf(u * 8.0, 1.0) * pow(1.0 - u, 0.6 if k < 6 else 1.2)
			var sierra := 2.0 * fposmod(fase, 1.0) - 1.0
			var aspero := 0.6 + 0.4 * sin(TAU * 31.0 * t)  # garganta que vibra
			x = (sierra * aspero + r.randf_range(-1.0, 1.0) * 0.45) * env * (0.75 + 0.05 * k)
			fc = lerpf(450.0, 950.0, u) + 60.0 * k  # la boca se abre: "uo-AAH"
		# Formante (resonador de 2 polos) para que suene a boca grande.
		var rr := 0.93
		var th := TAU * fc / RATE
		var y := (1.0 - rr) * 2.2 * x + 2.0 * rr * cos(th) * y1 - rr * rr * y2
		y2 = y1
		y1 = y
		b[i] = tanh((y * 1.6 + x * 0.35) * 2.2) * 0.85
	return b


static func _transponer(m: PackedFloat32Array, factor: float) -> PackedFloat32Array:
	var o := PackedFloat32Array()
	o.resize(int(m.size() / factor))
	for i in o.size():
		o[i] = m[mini(int(i * factor), m.size() - 1)]
	return o


## Arma un .wav de muestra (sin el juego) para escuchar la música: va pasando
## por los 3 niveles de intensidad al tempo de juego que se le pase.
## Con `con_agarres` simula un PERFECTO en cada pulso (snap + pluck con eco).
func exportar_wav(ruta: String, seg_pulso: float, pulsos_por_nivel: int, con_agarres := false) -> void:
	if _muestras.is_empty():
		_armar_muestras()
	var golpe := snap(_rng)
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
		racha_actual = [0, 5, 10][int(nivel)]
		if con_agarres and int(pulso) > ultimo_pulso:
			ultimo_pulso = int(pulso)
			var racha := ultimo_pulso + 1
			var nota := nota_perfecto(racha)
			var vol: float = VOL_PERFECTO[capa_perfecto(racha)]
			perfecto(float(ultimo_pulso), racha, nota, vol)
			_voces.append([golpe, 0, 0.8, 0.0, true])
			_voces.append([pluck_nota(capa_perfecto(racha), nota), 0, vol, 0.0, true, 0.0])
		var paso := _paso_de(pulso)
		while paso > _paso_hecho:
			_paso_hecho += 1
			_disparar(_paso_hecho)
		_acc_l = PackedFloat64Array([0.0])
		_acc_r = PackedFloat64Array([0.0])
		_acc_el = PackedFloat64Array([0.0])
		_acc_er = PackedFloat64Array([0.0])
		_mezclar(0, 1)
		var m := Vector2(_acc_l[0], _acc_r[0]) * GANANCIA + Vector2(_acc_el[0], _acc_er[0]) * 0.85 * GANANCIA
		datos.encode_s16(i * 4, int(_limitar(m.x) * 30000.0))
		datos.encode_s16(i * 4 + 2, int(_limitar(m.y) * 30000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = int(RATE)
	w.stereo = true
	w.data = datos
	w.save_to_wav(ruta)
	_voces.clear()
	_paso_hecho = -1
	volumen = 0.0
