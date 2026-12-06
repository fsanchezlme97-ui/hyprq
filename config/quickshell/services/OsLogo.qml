pragma Singleton
// Logo de la distribución (LOGO=/ID= de /etc/os-release; HQ_OS_LOGO=archlinux|fedora|… para probar) en un solo
// color, para el botón de Aplicaciones de la barra. Lo resuelve scripts/hq-oslogo (variante simbólica, pixmaps,
// temas de iconos → distributor-logo → tux). Si no hay nada, svg queda vacío y la barra muestra ⌘.
// Al arrancar sale al instante el de la última vez (~/.local/state/hyprq/oslogo.svg): buscarlo en los temas de
// iconos con el disco aún frío tardaba unos segundos. hq-oslogo lo comprueba igualmente en segundo plano.
//   OsLogo.available · OsLogo.source(color) → data: URL del SVG pintado de ese color
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root
    property string svg: ""
    readonly property bool available: svg !== ""

    function hex(c) {
        const h = n => Math.round(n * 255).toString(16).padStart(2, "0");
        return "#" + h(c.r) + h(c.g) + h(c.b);
    }
    function source(c): string {
        return available ? "data:image/svg+xml;utf8," + encodeURIComponent(svg.replace(/currentColor/g, typeof c === "string" ? c : hex(c))) : "";
    }

    // HQ_OS_LOGO (pruebas) no toca la caché
    readonly property bool fake: (Quickshell.env("HQ_OS_LOGO") ?? "") !== ""
    FileView {
        id: cache
        path: root.fake ? "" : Paths.state + "/oslogo.svg"
        printErrors: false
        onLoaded: if (root.svg === "" && text().indexOf("<svg") >= 0) root.svg = text()
    }
    Process {
        running: true
        command: [Paths.script("hq-oslogo")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.svg = text.indexOf("<svg") >= 0 ? text : "";
                if (!root.fake && root.svg !== "" && cache.text() !== root.svg) cache.setText(root.svg);
            }
        }
    }
}
