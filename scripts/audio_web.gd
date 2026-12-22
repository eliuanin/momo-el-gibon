class_name AudioWeb
extends RefCounted
## Audio para el celular (v1.13). En la web, Godot mezcla el sonido en el mismo hilo que
## dibuja: si un cuadro tarda (en un teléfono pasa seguido), la música se corta. Acá los
## sonidos se le entregan una sola vez al navegador, y después solo se le dice cuál tocar
## y en qué momento exacto: los mezcla él, aparte, y no se cortan aunque el juego se trabe.
## La usan musica.gd y sfx.gd; en la compu no se usa.

const JS := """
(function () {
	if (window.momoAudio) return;
	var ctx = new (window.AudioContext || window.webkitAudioContext)();
	var sonidos = {}, pausado = false, sonando = new Set();
	var G = 0.631;  // los mismos volúmenes que en la compu (-3 y -1 dB)
	function ganancia(v, destino) { var g = ctx.createGain(); g.gain.value = v; if (destino) g.connect(destino); return g; }
	// Limitador suave de musica.gd: derecho hasta 0,8 y de ahí se achata.
	function limitador(destino) {
		var c = new Float32Array(4097);
		for (var i = 0; i < 4097; i++) {
			var x = (i / 2048 - 1) * 4, a = Math.abs(x);
			c[i] = a > 0.8 ? Math.sign(x) * (0.8 + 0.2 * Math.tanh((a - 0.8) / 0.2)) : x;
		}
		var w = ctx.createWaveShaper(); w.curve = c; w.connect(destino);
		return ganancia(0.25, w);
	}
	function estereo(destino) { var m = ctx.createChannelMerger(2); m.connect(destino); return m; }
	var salida = limitador(ctx.destination);
	var mezcla = limitador(ganancia(G, salida));
	var g_mus = ganancia(0, mezcla), g_duck = ganancia(1, g_mus), filtro = ctx.createBiquadFilter();
	filtro.type = 'lowpass'; filtro.Q.value = -3; filtro.frequency.value = 20000; filtro.connect(g_duck);
	var g_ef = ganancia(0, mezcla), g_eco = ganancia(1, g_ef), g_sfx = ganancia(0.891, salida);
	var buses = [estereo(filtro), estereo(g_ef), estereo(g_sfx), estereo(g_eco)];
	function despertar() { if (!pausado && !document.hidden && ctx.state !== 'running') ctx.resume(); }
	['touchend', 'pointerup', 'click', 'keydown'].forEach(function (e) { document.addEventListener(e, despertar, true); });
	document.addEventListener('visibilitychange', function () { if (document.hidden) ctx.suspend(); else despertar(); });
	window.momoAudio = {
		tiene: function (n) { return n in sonidos; },
		cargar: function (n, b64, rate, canales) {
			var bin = atob(b64), bytes = new Uint8Array(bin.length);
			for (var i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
			var s = new Int16Array(bytes.buffer), largo = Math.floor(s.length / canales);
			var b = ctx.createBuffer(canales, Math.max(largo, 1), rate);
			for (var c = 0; c < canales; c++) {
				var d = b.getChannelData(c);
				for (var k = 0; k < largo; k++) d[k] = s[k * canales + c] / 32767;
			}
			sonidos[n] = b;
		},
		ahora: function () { return ctx.state === 'running' ? ctx.currentTime : -1; },
		latencia: function () { return Math.min(ctx.outputLatency || ctx.baseLatency || 0, 0.2); },
		tocar: function (n, cuando, vol, paneo, bus, tono) {
			var b = sonidos[n];
			if (!b || ctx.state !== 'running') return;
			var f = ctx.createBufferSource();
			f.buffer = b; f.playbackRate.value = tono;
			var l = ganancia(vol * (1 - Math.max(paneo, 0))), r = ganancia(vol * (1 + Math.min(paneo, 0)));
			if (b.numberOfChannels > 1) { var sp = ctx.createChannelSplitter(2); f.connect(sp); sp.connect(l, 0); sp.connect(r, 1); }
			else { f.connect(l); f.connect(r); }
			l.connect(buses[bus], 0, 0); r.connect(buses[bus], 0, 1);
			sonando.add(f);
			f.onended = function () { sonando.delete(f); l.disconnect(); r.disconnect(); };
			f.start(Math.max(cuando, 0));
		},
		volumenes: function (mus, ef) {
			g_mus.gain.setTargetAtTime(mus, ctx.currentTime, 0.015);
			g_ef.gain.setTargetAtTime(ef, ctx.currentTime, 0.015);
		},
		duck: function (cuando) {
			var t = Math.max(cuando, ctx.currentTime);
			g_duck.gain.cancelScheduledValues(t);
			g_duck.gain.setValueAtTime(0.6, t); g_duck.gain.linearRampToValueAtTime(1, t + 0.1);
		},
		filtrar: function () {
			var t = ctx.currentTime, f = filtro.frequency;
			f.cancelScheduledValues(t); f.setValueAtTime(220, t); f.exponentialRampToValueAtTime(20000, t + 0.3);
		},
		cortarEco: function () {
			var viejo = g_eco, t = ctx.currentTime;
			viejo.gain.setValueAtTime(1, t); viejo.gain.linearRampToValueAtTime(0, t + 0.06);
			g_eco = ganancia(1, g_ef); buses[3] = estereo(g_eco);
			setTimeout(function () { viejo.disconnect(); }, 1500);
		},
		pausar: function (si) { pausado = si; if (si) ctx.suspend(); else despertar(); },
		callar: function () { sonando.forEach(function (f) { try { f.stop(); } catch (e) {} }); sonando.clear(); }
	};
})();
"""

enum Bus { MUSICA, EFECTO, SFX, ECO }

static var _js  # window.momoAudio


## Devuelve el audio del navegador, o null si no es un celular en la web.
static func crear():
	if _js == null and OS.has_feature("web") and Tactil.es_celular():
		JavaScriptBridge.eval(JS, true)
		_js = JavaScriptBridge.get_interface("momoAudio")
	return _js


static func cargar_muestras(nombre: String, m: PackedFloat32Array, rate: float) -> void:
	if _js.tiene(nombre):
		return
	var datos := PackedByteArray()
	datos.resize(m.size() * 2)
	for i in m.size():
		datos.encode_s16(i * 2, int(clampf(m[i], -1.0, 1.0) * 32767.0))
	_js.cargar(nombre, Marshalls.raw_to_base64(datos), rate, 1)


static func cargar_wav(nombre: String, w: AudioStreamWAV) -> void:
	if not _js.tiene(nombre):
		_js.cargar(nombre, Marshalls.raw_to_base64(w.data), w.mix_rate, 2 if w.stereo else 1)
