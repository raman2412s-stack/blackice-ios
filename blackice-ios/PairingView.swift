import SwiftUI

struct PairingView: View {
    @EnvironmentObject var service: AlarmService
    @Environment(\.dismiss) var dismiss
    @State private var deviceName = "My iPhone"
    @State private var statusText = ""
    @State private var showScanner = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Scan Website Barcode") {
                    Button {
                        showScanner = true
                    } label: {
                        Label("Scan QR / Barcode", systemImage: "qrcode.viewfinder")
                    }
                }

                Section("Black Ice Relay Server") {
                    TextField("http://192.168.1.X:3000", text: $service.serverUrl)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                }

                Section("Device Pairing") {
                    TextField("Device Name", text: $deviceName)
                    TextField("Pairing Code (Optional)", text: $service.pairingCode)
                        .autocapitalization(.allCharacters)
                    Button("Connect to BlackIce.exe") {
                        Task {
                            let ok = await service.pairDevice(name: deviceName)
                            statusText = ok ? "Paired successfully!" : "Could not reach server."
                            if ok { await service.fetchAlerts() }
                        }
                    }
                    if !statusText.isEmpty {
                        Text(statusText).font(.caption).foregroundColor(.cyan)
                    }
                }
            }
            .navigationTitle("Pair iPhone")
            .sheet(isPresented: $showScanner) {
                QRScannerView { scanned in
                    handleScannedCode(scanned)
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func handleScannedCode(_ raw: String) {
        if let url = URL(string: raw), url.scheme == "blackice",
           let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) {
            if let server = comps.queryItems?.first(where: { $0.name == "server" })?.value {
                service.serverUrl = server
            }
            if let code = comps.queryItems?.first(where: { $0.name == "code" })?.value {
                service.pairingCode = code
            }
        } else if raw.hasPrefix("http://") || raw.hasPrefix("https://") {
            service.serverUrl = raw.replacingOccurrences(of: "/ios", with: "")
        }
        Task {
            let ok = await service.pairDevice(name: deviceName)
            statusText = ok ? "Paired via barcode!" : "Scanned server, tap Connect to retry."
            if ok { await service.fetchAlerts() }
        }
    }
}
