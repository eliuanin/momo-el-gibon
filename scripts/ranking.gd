class_name Ranking
extends Node
## Ranking global de puntajes (estilo arcade) guardado en Firebase Firestore.
##
## Se habla con la API REST de Firestore, sin clave: las reglas de la base
## (archivo firestore.rules del repo, pegadas en la consola de Firebase) dejan
## leer a todos y solo crear puntajes válidos; nadie puede cambiar ni borrar.
## Acá no hay nada secreto: el ID del proyecto es público.

signal top_listo  # llegó (o falló) el top: mirar `top`, `estado_top`
signal envio_listo  # terminó un envío: mirar `estado_envio`, `mi_posicion`, `mi_id`

## ID del proyecto de Firebase. Vacío = ranking apagado (el juego no lo muestra).
const PROYECTO := "momo-ranking"
const COLECCION := "puntajes"
const CANTIDAD_TOP := 10
## Reset del ranking: solo cuentan los puntajes guardados desde esta versión del
## juego. Los viejos siguen en la base (las reglas no dejan borrar), pero no se
## muestran ni cuentan para el puesto. Para otro reset: poner acá la versión nueva.
const TEMPORADA_DESDE := "1.16.1"
## Cuántos puntajes se piden para armar el top (los viejos se descartan acá).
const PEDIR_PARA_TOP := 100
## Tope para contar cuántos hay arriba tuyo; si se llega, el puesto queda sin saber.
const PEDIR_PARA_PUESTO := 1000
const LARGO_TAG := 3
const ALFABETO := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
## Tags que no se aceptan (las reglas de la base tienen la misma lista).
const TAGS_PROHIBIDOS := ["PUT", "PTO", "PTA", "PIJ", "CUL", "ORT", "CHT", "MRD", "SEX", "NAZ", "KKK",
	"FAG", "FUK", "FCK", "FUC", "ASS", "CUM", "DIK", "DIC", "COK", "TIT", "NIG", "NGR", "JOT"]

enum Estado { NADA, CARGANDO, LISTO, ERROR }

var top: Array[Dictionary] = []  # {id, tag, puntaje, distancia}
var estado_top := Estado.NADA
var estado_envio := Estado.NADA
var mi_id := ""  # id del último puntaje que mandó este jugador
var mi_posicion := 0  # puesto en el ranking del último envío (1 = primero)
var mi_entrada := {}  # {tag, puntaje, distancia} del último envío
## Id del puntaje de esta partida: si un envío parece fallar y se reintenta, se usa
## el mismo id, así nunca queda repetido en el ranking.
var _id_envio := ""
## Para probar contra el emulador de Firebase: --ranking-local=127.0.0.1:8085
var _base_local := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ranking-local="):
			_base_local = a.trim_prefix("--ranking-local=")


func activo() -> bool:
	return PROYECTO != "" or _base_local != ""


static func tag_valido(tag: String) -> bool:
	if tag.length() != LARGO_TAG or tag in TAGS_PROHIBIDOS:
		return false
	for ch in tag:
		if not ALFABETO.contains(ch):
			return false
	return true


func _proyecto() -> String:
	return PROYECTO if PROYECTO != "" else "demo-momo"


func _url(accion: String) -> String:
	var raiz := "https://firestore.googleapis.com" if _base_local == "" else "http://" + _base_local
	return "%s/v1/projects/%s/databases/(default)/documents%s" % [raiz, _proyecto(), accion]


## Pide el top. Emite top_listo al terminar (bien o mal).
func cargar_top() -> void:
	if not activo() or estado_top == Estado.CARGANDO:
		return
	estado_top = Estado.CARGANDO
	var consulta := {"structuredQuery": {
		"from": [{"collectionId": COLECCION}],
		"orderBy": [{"field": {"fieldPath": "puntaje"}, "direction": "DESCENDING"}],
		"limit": PEDIR_PARA_TOP}}
	_pedir(":runQuery", consulta, func(ok: bool, datos: Variant) -> void:
		if not ok or not datos is Array:
			estado_top = Estado.ERROR
			top_listo.emit()
			return
		var lista: Array[Dictionary] = []
		for fila in datos:
			if lista.size() >= CANTIDAD_TOP:
				break
			if fila is Dictionary and fila.has("document"):
				var entrada := _leer_documento(fila.document)
				if es_de_temporada(entrada.version):
					lista.append(entrada)
		top = lista
		estado_top = Estado.LISTO
		top_listo.emit())


## Manda un puntaje. Al terminar emite envio_listo; si salió bien, también
## averigua el puesto (mi_posicion) y recarga el top.
func enviar(tag: String, puntaje: int, distancia: int, agarres: int, segundos: int, version: String) -> void:
	if not activo() or estado_envio == Estado.CARGANDO:
		return
	estado_envio = Estado.CARGANDO
	if _id_envio == "":
		_id_envio = _id_nuevo()
	var id := _id_envio
	var nombre := "projects/%s/databases/(default)/documents/%s/%s" % [_proyecto(), COLECCION, id]
	var campos := {
		"tag": {"stringValue": tag},
		"puntaje": {"integerValue": str(puntaje)},
		"distancia": {"integerValue": str(distancia)},
		"agarres": {"integerValue": str(agarres)},
		"segundos": {"integerValue": str(segundos)},
		"version": {"stringValue": version},
	}
	var cuerpo := {"writes": [{
		"update": {"name": nombre, "fields": campos},
		"updateTransforms": [{"fieldPath": "fecha", "setToServerValue": "REQUEST_TIME"}],
		"currentDocument": {"exists": false}}]}
	var guardado := func() -> void:
		mi_id = id
		mi_entrada = {"id": id, "tag": tag, "puntaje": puntaje, "distancia": distancia}
		_buscar_posicion(puntaje)
	_pedir(":commit", cuerpo, func(ok: bool, _datos: Variant) -> void:
		if ok:
			guardado.call()
			return
		# Puede que se haya guardado igual (o que ya estuviera de un intento
		# anterior): si el puntaje con este id existe, cuenta como guardado.
		_pedir("/%s/%s" % [COLECCION, id], {}, func(existe: bool, _d: Variant) -> void:
			if existe:
				guardado.call()
			else:
				estado_envio = Estado.ERROR
				envio_listo.emit(), HTTPClient.METHOD_GET))


## Cuántos puntajes de esta temporada hay más altos que el mío: ese +1 es mi
## puesto. Se trae solo la versión de cada uno para separar los viejos.
func _buscar_posicion(puntaje: int) -> void:
	var consulta := {"structuredQuery": {
		"from": [{"collectionId": COLECCION}],
		"select": {"fields": [{"fieldPath": "version"}]},
		"where": {"fieldFilter": {"field": {"fieldPath": "puntaje"}, "op": "GREATER_THAN",
			"value": {"integerValue": str(puntaje)}}},
		"orderBy": [{"field": {"fieldPath": "puntaje"}, "direction": "DESCENDING"}],
		"limit": PEDIR_PARA_PUESTO}}
	_pedir(":runQuery", consulta, func(ok: bool, datos: Variant) -> void:
		mi_posicion = 0
		if ok and datos is Array:
			var arriba := 0
			var leidos := 0
			for fila in datos:
				if fila is Dictionary and fila.has("document"):
					leidos += 1
					if es_de_temporada(_leer_documento(fila.document).version):
						arriba += 1
			if leidos < PEDIR_PARA_PUESTO:
				mi_posicion = arriba + 1
		estado_envio = Estado.LISTO
		estado_top = Estado.NADA
		cargar_top()
		envio_listo.emit())


func _leer_documento(doc: Dictionary) -> Dictionary:
	var f: Dictionary = doc.get("fields", {})
	return {
		"id": str(doc.get("name", "")).get_file(),
		"tag": str(f.get("tag", {}).get("stringValue", "???")),
		"puntaje": int(f.get("puntaje", {}).get("integerValue", "0")),
		"distancia": int(f.get("distancia", {}).get("integerValue", "0")),
		"version": str(f.get("version", {}).get("stringValue", "")),
	}


## ¿El puntaje se guardó con TEMPORADA_DESDE o una versión más nueva?
static func es_de_temporada(version: String) -> bool:
	var a := version.split(".")
	var b := TEMPORADA_DESDE.split(".")
	for i in maxi(a.size(), b.size()):
		var x := int(a[i]) if i < a.size() and a[i].is_valid_int() else 0
		var y := int(b[i]) if i < b.size() and b[i].is_valid_int() else 0
		if x != y:
			return x > y
	return true


func _id_nuevo() -> String:
	var letras := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	var id := ""
	for i in 20:
		id += letras[randi() % letras.length()]
	return id


## Pedido con JSON (POST por defecto); `listo` recibe (ok, respuesta JSON).
func _pedir(accion: String, cuerpo: Dictionary, listo: Callable, metodo := HTTPClient.METHOD_POST) -> void:
	var http := HTTPRequest.new()
	http.timeout = 12.0
	# En el navegador la respuesta ya llega descomprimida pero con el encabezado
	# "gzip": si Godot la intenta descomprimir otra vez, falla aunque el servidor
	# haya contestado bien (por eso en la v1.6 se guardaba y decía que no).
	http.accept_gzip = false
	add_child(http)
	http.request_completed.connect(func(resultado: int, codigo: int, _h: PackedStringArray, datos: PackedByteArray) -> void:
		http.queue_free()
		var resultado_ok := resultado == HTTPRequest.RESULT_SUCCESS or resultado == HTTPRequest.RESULT_BODY_DECOMPRESS_FAILED
		var ok := resultado_ok and codigo >= 200 and codigo < 300
		if not ok:
			push_warning("Ranking: %s falló (resultado %d, código %d) %s" % [accion, resultado, codigo, datos.get_string_from_utf8().left(300)])
		listo.call(ok, JSON.parse_string(datos.get_string_from_utf8()) if ok else null))
	var err: int
	if metodo == HTTPClient.METHOD_GET:
		err = http.request(_url(accion), [], metodo)
	else:
		err = http.request(_url(accion), ["Content-Type: application/json"], metodo, JSON.stringify(cuerpo))
	if err != OK:
		http.queue_free()
		listo.call(false, null)
