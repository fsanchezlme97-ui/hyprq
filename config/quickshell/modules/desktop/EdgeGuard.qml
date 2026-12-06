// Con un panel pegado a un borde, tapa el filo de la pantalla a su lado con el color de la superficie. Ahí quedan el
// hueco y el borde translúcido de las ventanas, que dejan ver el fondo; el desenfoque del panel recogía esa raya
// clara y la estiraba hacia dentro. Solo a lo largo de cada panel (Shell.edgeRects): antes tapaba todo el contorno y
// se veía como un marco negro. Va en la capa Top, debajo de los paneles, sin desenfoque ni ratón. El lado de la barra
// no: lo cubre ella. Lo crea Desktop.qml, uno por pantalla.
import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.."

PanelWindow {
    id: win
    required property var mon           // su pantalla (leer «screen» aquí hacía un bucle de enlace con «visible»)
    screen: mon
    readonly property int w: Settings.winGap        // hueco + borde de las ventanas
    // Tramos del filo junto a cada panel a menos de «near» del borde (los avisos van a 8-10 px)
    readonly property var segs: {
        const out = [], bar = Shell.barPosFor(mon), W = mon?.width ?? 0, H = mon?.height ?? 0, near = w + 12;
        for (const k in Shell.edgeRects) {
            const r = Shell.edgeRects[k];
            if (r.s !== mon?.name) continue;
            if (bar !== "arriba" && r.y <= near) out.push({ x: r.x, y: 0, w: r.w, h: w });
            if (bar !== "abajo" && H - r.y - r.h <= near) out.push({ x: r.x, y: H - w, w: r.w, h: w });
            if (bar !== "izquierda" && r.x <= near) out.push({ x: 0, y: r.y, w: w, h: r.h });
            if (bar !== "derecha" && W - r.x - r.w <= near) out.push({ x: W - w, y: r.y, w: w, h: r.h });
        }
        return out;
    }
    visible: Theme.glassy && !Shell.locked && segs.length > 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell:edge"      // sin «hq-»: no se desenfoca
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; bottom: true; left: true; right: true }
    mask: Region {}
    Repeater {
        model: win.segs
        Rectangle {
            required property var modelData
            x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
            // en oscuro, algo más que la superficie: así lo que recoge el desenfoque queda como el interior del panel
            color: Theme.light ? Theme.s1 : Qt.darker(Theme.s1, 1.6)
        }
    }
}
