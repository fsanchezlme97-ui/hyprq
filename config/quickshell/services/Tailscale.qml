pragma Singleton
// Estado de Tailscale para el icono de la bandeja, el centro de control y Ajustes › Red (hq-vpn tailscale json).
// Sin sondeo de fondo: se lee al arrancar, cuando cambia el título del icono de Tailscale en la bandeja (lo cambia al
// conectar o desconectar: TrayItem llama a refresh) y, mientras algo lo enseña (UseCounter sobre «users»), cada 8 s.
//   Tailscale.installed · active (tailscaled en marcha) · state (Running, Stopped, NeedsLogin, Starting…) · connected
//   Tailscale.ip · network · peers · exitNodes [{name, ip, online, active}] · exitNode · busy
//   Tailscale.refresh() · up() · down() · setExit(ip | "none") · Tailscale.cmd (scripts/hq-vpn)
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Singleton {
    id: root
    readonly property string cmd: Paths.script("hq-vpn")
    property var ts: ({ installed: false })
    readonly property bool installed: ts.installed === true
    readonly property bool active: ts.service === "active"
    readonly property string state: ts.state ?? ""
    readonly property bool connected: state === "Running"
    readonly property string ip: ts.ip ?? ""
    readonly property string network: ts.network ?? ""
    readonly property int peers: Number(ts.peers) || 0
    readonly property var exitNodes: ts.exitNodes ?? []
    readonly property string exitNode: ts.exitNode ?? ""
    property bool busy: false
    property int users: 0

    function refresh(): void { proc.running = false; proc.running = true; }
    // Las órdenes tardan un poco en verse en el estado: se relee varias veces seguidas
    function run(args: var): void {
        busy = true;
        Quickshell.execDetached([cmd, "tailscale"].concat(args));
        later.n = 0; later.restart();
    }
    function up(): void { run(["up"]); }
    function down(): void { run(["down"]); }
    function setExit(ip: string): void { run(["exit", ip]); }

    Timer { interval: 8000; running: root.users > 0; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }
    Timer { id: later; interval: 1500; repeat: true; property int n: 0; onTriggered: { root.refresh(); if (++n >= 6) { stop(); root.busy = false; } } }
    Process {
        id: proc
        running: true
        command: [root.cmd, "tailscale", "json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.ts = JSON.parse(text); } catch (e) {}
                if (!later.running) root.busy = false;
            }
        }
    }
}
