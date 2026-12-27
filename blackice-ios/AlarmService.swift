import Foundation
import AVFoundation
import UserNotifications

struct RaidAlert: Identifiable, Codable, Equatable {
    let id: String
    let title: String
    let message: String
    let severity: String
    let source: String
    let timestamp: String
    var acknowledged: Bool
}

struct AlertsResponse: Codable {
    let armed: Bool
    let activeAlarm: Bool
    let alerts: [RaidAlert]
}

@MainActor
final class AlarmService: ObservableObject {
    @Published var serverUrl: String {
        didSet { UserDefaults.standard.set(serverUrl, forKey: "blackice_server_url") }
    }
    @Published var armed: Bool = true
    @Published var activeAlarm: Bool = false
    @Published var alerts: [RaidAlert] = []
    @Published var connected: Bool = false
    @Published var pairingCode: String = ""

    private var timer: Timer?
    private var lastAlertId: String?
    private var audioEngine: AVAudioEngine?
    private var sirenTimer: Timer?

    init() {
        self.serverUrl = UserDefaults.standard.string(forKey: "blackice_server_url") ?? "http://192.168.1.100:3000"
        configureAudioSession()
        startPolling()
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.duckOthers])
        try? session.setActive(true)
    }

    func startPolling() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            Task { await self?.fetchAlerts() }
        }
        Task { await fetchAlerts() }
    }

    func fetchAlerts() async {
        guard let url = URL(string: "\(serverUrl)/api/alerts") else { return }
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let decoded = try JSONDecoder().decode(AlertsResponse.self, from: data)
            self.connected = true
            self.armed = decoded.armed
            self.activeAlarm = decoded.activeAlarm
            self.alerts = decoded.alerts

            if let newest = decoded.alerts.first, !newest.acknowledged, newest.id != lastAlertId {
                lastAlertId = newest.id
                triggerLocalNotification(alert: newest)
                if armed { startSiren() }
            } else if !decoded.activeAlarm {
                stopSiren()
            }
        } catch {
            self.connected = false
        }
    }

    func triggerTestAlert() async {
        guard let url = URL(string: "\(serverUrl)/api/test") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try? await URLSession.shared.data(for: req)
        await fetchAlerts()
    }

    func silenceAlarm() async {
        stopSiren()
        guard let url = URL(string: "\(serverUrl)/api/alerts/clear") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try? await URLSession.shared.data(for: req)
        await fetchAlerts()
    }

    func toggleArm() async {
        guard let url = URL(string: "\(serverUrl)/api/arm") else { return }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        _ = try? await URLSession.shared.data(for: req)
        await fetchAlerts()
    }

    func pairDevice(name: String) async -> Bool {
        guard let url = URL(string: "\(serverUrl)/api/pair") else { return false }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let payload = ["code": pairingCode.isEmpty ? "IOS-APP" : pairingCode, "name": name]
        req.httpBody = try? JSONEncoder().encode(payload)
        do {
            let (_, resp) = try await URLSession.shared.data(for: req)
            return (resp as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }

    private func triggerLocalNotification(alert: RaidAlert) {
        let content = UNMutableNotificationContent()
        content.title = "BLACK ICE: \(alert.title)"
        content.body = alert.message
        content.sound = .defaultCritical
        content.interruptionLevel = .critical
        let req = UNNotificationRequest(identifier: alert.id, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(req)
    }

    func startSiren() {
        guard sirenTimer == nil else { return }
        sirenTimer = Timer.scheduledTimer(withTimeInterval: 0.9, repeats: true) { _ in
            AudioServicesPlaySystemSound(1005)
        }
        AudioServicesPlaySystemSound(1005)
    }

    func stopSiren() {
        sirenTimer?.invalidate()
        sirenTimer = nil
    }
}
