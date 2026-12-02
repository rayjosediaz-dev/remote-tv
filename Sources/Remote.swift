import SwiftUI
import Network
import CoreBluetooth

final class Discovery: NSObject, ObservableObject, CBCentralManagerDelegate {
    @Published var devices: [String] = []
    @Published var status = "Pulsa Buscar"
    private var browsers: [NWBrowser] = []
    private var bluetooth: CBCentralManager?
    func add(_ name: String) { if !devices.contains(name) { devices.append(name) } }
    func start() {
        stop(); devices = []; status = "Buscando servicios anunciados…"
        for type in ["_roku._tcp", "_airplay._tcp", "_googlecast._tcp", "_androidtvremote2._tcp"] {
            let browser = NWBrowser(for: .bonjour(type: type, domain: nil), using: .tcp)
            browser.browseResultsChangedHandler = { [weak self] results, _ in
                for result in results { if case let .service(name, _, _, _) = result.endpoint { self?.add("\(name) · \(type)") } }
            }
            browser.start(queue: .main); browsers.append(browser)
        }
        bluetooth = CBCentralManager(delegate: self, queue: .main)
    }
    func stop() { browsers.forEach { $0.cancel() }; browsers = []; bluetooth?.stopScan(); status = "Búsqueda detenida" }
    func centralManagerDidUpdateState(_ central: CBCentralManager) { if central.state == .poweredOn { central.scanForPeripherals(withServices: nil) } }
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) { if let name = peripheral.name { add("\(name) · Bluetooth LE") } }
}

@main struct ProjectRemoteApp: App { var body: some Scene { WindowGroup { RemoteView() } } }
struct RemoteView: View {
    @StateObject private var discovery = Discovery()
    @State private var host = ""
    @State private var authorized = false
    @State private var verified = false
    @State private var message = "Introduce la IP de tu Roku"
    private var base: URL? {
        let parts = host.split(separator: ".").compactMap { UInt8($0) }
        guard parts.count == 4, host.split(separator: ".").count == 4 else { return nil }
        guard parts[0] == 10 || (parts[0] == 192 && parts[1] == 168) || (parts[0] == 172 && (16...31).contains(parts[1])) else { return nil }
        return URL(string: "http://\(parts.map(String.init).joined(separator: ".")):8060")
    }
    var body: some View {
        TabView {
            NavigationStack { List {
                Section { Button { discovery.start() } label: { Label("Buscar dispositivos", systemImage: "antenna.radiowaves.left.and.right") }; Button("Detener") { discovery.stop() }; Text(discovery.status).font(.caption) }
                Section("Dispositivos anunciados") { ForEach(discovery.devices, id: \.self) { Text($0) } }
                Section { Text("La detección no implica compatibilidad de control. Bluetooth solo detecta anuncios BLE.").font(.caption) }
            }.navigationTitle("Project Remote") }.tabItem { Label("Escáner", systemImage: "antenna.radiowaves.left.and.right") }
            NavigationStack { Form {
                Section("Roku autorizado") {
                    TextField("192.168.1.20", text: $host).keyboardType(.decimalPad).onChange(of: host) { _ in verified = false }
                    Toggle("Es mi dispositivo o tengo permiso", isOn: $authorized).onChange(of: authorized) { _ in verified = false }
                    Button("Verificar dispositivo") { Task { await verify() } }.disabled(!authorized || base == nil)
                    Text(message).font(.caption)
                }
                Section("Control remoto") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3)) {
                        ForEach([("Inicio","Home"),("Arriba","Up"),("Atrás","Back"),("Izquierda","Left"),("OK","Select"),("Derecha","Right"),("Vol −","VolumeDown"),("Abajo","Down"),("Vol +","VolumeUp"),("Canal −","ChannelDown"),("Play","Play"),("Canal +","ChannelUp"),("Silencio","VolumeMute"),("Apagar","PowerOff"),("Encender","PowerOn")], id: \.1) { item in
                            Button(item.0) { Task { await send(item.1) } }.buttonStyle(.bordered).disabled(!verified || !authorized)
                        }
                    }
                }
                Section { Text("Volumen, canales y energía dependen del modelo y sus ajustes. Otros protocolos aún no tienen control implementado.").font(.caption) }
            }.navigationTitle("Control") }.tabItem { Label("Control", systemImage: "tv") }
        }.preferredColorScheme(.dark)
    }
    @MainActor func verify() async {
        guard authorized, let url = base else { return }; verified = false
        do { let (data, response) = try await URLSession.shared.data(from: url.appendingPathComponent("query/device-info")); guard (response as? HTTPURLResponse)?.statusCode == 200, String(data: data, encoding: .utf8)?.contains("<device-info>") == true, authorized, base == url else { message = "No se verificó un Roku"; return }; verified = true; message = "Roku verificado" } catch { message = error.localizedDescription }
    }
    @MainActor func send(_ key: String) async {
        guard authorized, verified, let url = base else { return }
        var request = URLRequest(url: url.appendingPathComponent("keypress/\(key)")); request.httpMethod = "POST"; request.timeoutInterval = 5
        do { let (_, response) = try await URLSession.shared.data(for: request); message = (response as? HTTPURLResponse)?.statusCode == 200 ? "Orden aceptada" : "Orden no aceptada" } catch { message = error.localizedDescription }
    }
}
