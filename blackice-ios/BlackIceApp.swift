import SwiftUI
import UserNotifications

@main
struct BlackIceApp: App {
    @StateObject private var alarmService = AlarmService()

    init() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge, .criticalAlert]) { _, _ in }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(alarmService)
                .preferredColorScheme(.dark)
        }
    }
}
