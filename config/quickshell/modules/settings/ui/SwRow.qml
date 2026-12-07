// Fila con interruptor: título (600) + subtítulo y separador superior c.ov.
//   SwRow { label: "Animaciones"; sub: "…"; tech: "animations:enabled"; checked: …; onToggled: v => … }
//   tech (comando o clave de configuración) solo se ve con Ajustes › Acerca › «Detalles técnicos»
//   o con key: "animado" → lee/escribe Settings directamente.
import QtQuick
import QtQuick.Layouts
import "../../.."
import "../../../components"

Item {
    id: root
    property string label: ""
    property string sub: ""
    property string tech: ""
    readonly property string subText: tech === "" || Settings.get("settingsTech", false) !== true ? sub : sub === "" ? tech : sub + " · " + tech
    readonly property bool mono: sub === ""
    property string key: ""
    property bool def: false
    property bool checked: key !== "" ? !!Settings.get(key, def) : false
    // enabled: el de Item (antes se redeclaraba y tapaba al de Qt; mismo valor por defecto)
    property bool separator: true
    property alias trailing: extra.data
    signal toggled(bool value)
    Layout.fillWidth: true
    // el subtítulo largo pasa a dos líneas en vez de cortarse («…»)
    implicitHeight: Math.max(subText !== "" ? 48 : 46, col.implicitHeight + 14)
    Rectangle { visible: root.separator; width: parent.width; height: 1; color: Theme.ov }
    RowLayout {
        anchors.fill: parent
        anchors.topMargin: 1
        spacing: 12
        ColumnLayout {
            id: col
            Layout.fillWidth: true
            spacing: 1
            Txt { Layout.fillWidth: true; text: root.label; weight: Font.DemiBold; opacity: root.enabled ? 1 : 0.6 }
            Txt {
                Layout.fillWidth: true
                visible: root.subText !== ""
                text: root.subText
                muted: true
                size: root.mono ? 11 : 11.5
                font.family: root.mono ? Theme.mono : Theme.font
                wrapMode: Text.WordWrap
                maximumLineCount: 2
            }
        }
        Row { id: extra; spacing: 8; Layout.alignment: Qt.AlignVCenter }
        Sw {
            checked: root.checked
            enabled: root.enabled
            onToggled: v => { if (root.key !== "") Settings.set(root.key, v); root.toggled(v); }
        }
    }
}
