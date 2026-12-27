import SwiftUI

struct ContentView: View {
    @EnvironmentObject var service: AlarmService
    @State private var showPairing = false

    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.015, green: 0.045, blue: 0.11),
                        Color(red: 0.03, green: 0.10, blue: 0.22),
                        Color(red: 0.01, green: 0.03, blue: 0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ).ignoresSafeArea()

                Circle()
                    .fill(Color.cyan.opacity(0.28))
                    .frame(width: 320, height: 320)
                    .blur(radius: 75)
                    .offset(x: -110, y: -220)

                Circle()
                    .fill(Color.blue.opacity(0.32))
                    .frame(width: 360, height: 360)
                    .blur(radius: 85)
                    .offset(x: 130, y: 240)

                VStack(spacing: 16) {
                    if service.activeAlarm {
                        VStack(spacing: 10) {
                            Text("BASE IN DANGER")
                                .font(.title2.bold())
                                .foregroundColor(.white)
                            Text(service.alerts.first?.message ?? "Activity detected near your base")
                                .font(.subheadline)
                                .foregroundColor(.white.opacity(0.9))
                                .multilineTextAlignment(.center)
                            Button("SILENCE ALARM") {
                                Task { await service.silenceAlarm() }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.white)
                            .foregroundColor(.black)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.red.opacity(0.85))
                        .cornerRadius(16)
                    }

                    HStack {
                        Circle()
                            .fill(service.connected ? Color.green : Color.orange)
                            .frame(width: 10, height: 10)
                        Text(service.connected ? "Connected to BlackIce.exe" : "Offline — Check Server IP")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Button(service.armed ? "Armed" : "Disarmed") {
                            Task { await service.toggleArm() }
                        }
                        .buttonStyle(.bordered)
                        .tint(service.armed ? .cyan : .gray)
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(14)

                    HStack(spacing: 12) {
                        Button("Test Siren") {
                            Task { await service.triggerTestAlert() }
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.borderedProminent)
                        .tint(.cyan)
                        .foregroundColor(.black)

                        Button("Pair / Settings") {
                            showPairing = true
                        }
                        .frame(maxWidth: .infinity)
                        .buttonStyle(.bordered)
                        .tint(.cyan)
                    }

                    List(service.alerts) { alert in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(alert.title).font(.headline).foregroundColor(alert.acknowledged ? .primary : .red)
                            Text(alert.message).font(.subheadline).foregroundColor(.secondary)
                            Text(alert.timestamp).font(.caption2).foregroundColor(.secondary)
                        }
                        .listRowBackground(Color.white.opacity(0.04))
                    }
                    .scrollContentBackground(.hidden)
                }
                .padding()
            }
            .navigationTitle("BLACK ICE")
            .sheet(isPresented: $showPairing) {
                PairingView()
                    .environmentObject(service)
            }
        }
    }
}
