"""Después de exportar a Web: le pone la versión (el commit) al nombre del .pck y agrega
un chequeo en index.html que recarga la página si hay una versión más nueva publicada.
Así el navegador no se queda con el juego viejo guardado (GitHub Pages guarda 10 minutos).
Uso: python3 version_web.py <carpeta del sitio> <versión>"""
import json
import pathlib
import re
import sys

sitio = pathlib.Path(sys.argv[1])
version = sys.argv[2]
pck = f"index.{version}.pck"
(sitio / "index.pck").rename(sitio / pck)

html = (sitio / "index.html").read_text(encoding="utf-8")
m = re.search(r"const GODOT_CONFIG = (\{.*?\});", html)
if not m:
	sys.exit("No encontré GODOT_CONFIG en index.html")
config = json.loads(m.group(1))
config["mainPack"] = pck
config["fileSizes"][pck] = config["fileSizes"].pop("index.pck")
html = html.replace(m.group(0), "const GODOT_CONFIG = " + json.dumps(config, separators=(",", ":")) + ";")

chequeo = """<script>
// Si hay una versión más nueva publicada, recargar una vez para traerla.
(function () {
	var v = "%s";
	fetch("version.txt?t=" + Date.now(), { cache: "no-store" })
		.then(function (r) { return r.ok ? r.text() : v; })
		.then(function (t) {
			t = t.trim();
			if (t && t !== v && !sessionStorage.getItem("momo-recarga-" + t)) {
				sessionStorage.setItem("momo-recarga-" + t, "1");
				location.reload();
			}
		})
		.catch(function () {});
})();
</script>
""" % version
if "</head>" not in html:
	sys.exit("No encontré </head> en index.html")
html = html.replace("</head>", chequeo + "</head>", 1)
(sitio / "index.html").write_text(html, encoding="utf-8")
(sitio / "version.txt").write_text(version + "\n", encoding="utf-8")
print("Versión web:", version, "->", pck)
