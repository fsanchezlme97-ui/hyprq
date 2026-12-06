// Enviar con Taildrop (vista "taildrop"): elige a qué equipo de tu red de Tailscale van los archivos.
// La abre «hq-vpn tailscale pick [archivo…]» (FilesQ, el botón Tailscale del centro de control) con las rutas en
// JSON %-codificado como argumento («qs ipc call» parte los argumentos por las comas). Los equipos salen de
// «hq-vpn tailscale targets» (los que pueden recibir: tuyos o compartidos contigo); los desconectados se ven, pero
// no se pueden elegir. Envía «hq-vpn tailscale send», que avisa al acabar o si falla.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../.."
import "../../components"
import "../../services"

Overlay {
    id: pop
    view: "taildrop"
    place: "screen"
    lift: 80
    panelWidth: 380
    panelHeight: card.implicitHeight

    readonly property var files: {
        if (!shown) return [];
        try { const a = JSON.parse(decodeURIComponent(Shell.arg ?? "[]")); return Array.isArray(a) ? a.filter(f => typeof f === "string" && f !== "") : []; }
        catch (e) { return []; }
    }
    property var targets: []
    property bool loading: false
    onShownChanged: if (shown) { loading = true; targets = []; list.running = false; list.running = true; Tailscale.refresh(); }
    Process {
        id: list
        command: [Tailscale.cmd, "tailscale", "targets"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { pop.targets = JSON.parse(text).sort((a, b) => (b.online - a.online) || a.name.localeCompare(b.name)); } catch (e) { pop.targets = []; }
                pop.loading = false;
            }
        }
    }
    function send(t: var): void {
        Quickshell.execDetached([Tailscale.cmd, "tailscale", "send", t.ip].concat(files));
        Shell.close();
    }
    function base(p: string): string { return p.replace(/\/+$/, "").split("/").pop(); }

    Glass {
        id: card
        anchors.fill: parent
        kind: "popup"
        implicitHeight: col.implicitHeight + 32

        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 12

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Icon { name: "tailscale"; size: 16; color: Theme.t }
                Txt { text: "Enviar con Taildrop"; size: 14; weight: Font.DemiBold; Layout.fillWidth: true }
                Txt { text: pop.files.length === 1 ? "1 archivo" : pop.files.length + " archivos"; muted: true; size: 11.5 }
            }
            Txt {
                Layout.fillWidth: true
                text: pop.files.slice(0, 3).map(f => pop.base(f)).join(" · ") + (pop.files.length > 3 ? " y " + (pop.files.length - 3) + " más" : "")
                muted: true; size: 11.5
            }

            Txt {
                visible: !Tailscale.connected && !Tailscale.busy
                Layout.fillWidth: true
                text: !Tailscale.installed ? "Tailscale no está instalado." : "Tailscale no está conectado: conéctalo para enviar."
                color: Theme.danger; size: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone
            }
            Btn {
                visible: Tailscale.installed && Tailscale.active && Tailscale.state === "Stopped"
                text: "Conectar"; kind: "primary"; icon: "tailscale"
                onClicked: Tailscale.up()
            }

            Txt {
                visible: Tailscale.connected && !pop.loading && pop.targets.length === 0
                Layout.fillWidth: true
                text: "No hay ningún equipo al que enviar: añade otro a tu red o pide que lo compartan contigo."
                muted: true; size: 12; wrapMode: Text.WordWrap; elide: Text.ElideNone
            }
            Txt { visible: pop.loading; text: "Buscando equipos…"; muted: true; size: 12 }

            // Equipos (los conectados primero)
            Flickable {
                visible: Tailscale.connected && pop.targets.length > 0
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(rows.implicitHeight, 320)
                contentHeight: rows.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                ColumnLayout {
                    id: rows
                    width: parent.width
                    spacing: 4
                    Repeater {
                        model: pop.targets
                        Rectangle {
                            id: row
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 44
                            radius: Theme.r(9)
                            opacity: modelData.online ? 1 : 0.5
                            color: ma.containsMouse && modelData.online ? Theme.fill2 : "transparent"
                            RowLayout {
                                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                                spacing: 12
                                Rectangle {
                                    implicitWidth: 8; implicitHeight: 8; radius: 4
                                    color: row.modelData.online ? Theme.p : Theme.tv
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    Txt { Layout.fillWidth: true; text: row.modelData.name; weight: Font.DemiBold }
                                    Txt { Layout.fillWidth: true; text: row.modelData.online ? row.modelData.ip : "desconectado"; muted: true; size: 11; tabular: true }
                                }
                                Icon { visible: ma.containsMouse && row.modelData.online; name: "upload"; size: 15; color: Theme.p }
                            }
                            MouseArea {
                                id: ma
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: row.modelData.online && pop.files.length > 0
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pop.send(row.modelData)
                            }
                        }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Btn { icon: "folder"; text: "Otros archivos…"; onClicked: { Shell.close(); Quickshell.execDetached([Tailscale.cmd, "tailscale", "pick"]); } }
                Item { Layout.fillWidth: true }
                Btn { kind: "ghost"; text: "Cancelar"; onClicked: Shell.close() }
            }
        }
    }
}
