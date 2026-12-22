import SwiftUI
import WidgetKit

@main
struct MonitorApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var settings = AppSettings.load()

    var body: some View {
        TabView {
            MonitorView(settings: settings)
                .tabItem { Label("Monitor", systemImage: "waveform.path.ecg") }
            SettingsView(settings: $settings)
                .tabItem { Label("Ajustes", systemImage: "gearshape") }
        }
        .tint(settings.accent.color)
        .preferredColorScheme(settings.appearance.colorScheme)
        .onChange(of: settings) { _, new in new.save() }
        .onChange(of: settings.keepsScreenOn, initial: true) { _, isOn in
            UIApplication.shared.isIdleTimerDisabled = isOn
        }
        .onChange(of: scenePhase) { _, phase in
            // É aqui que o widget recebe os ajustes novos.
            if phase == .background { WidgetCenter.shared.reloadAllTimelines() }
        }
    }
}

/// O mesmo monitor do widget, mas ao vivo enquanto o app está aberto.
struct MonitorView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var stats = SystemReader.read(cpu: nil)
    let settings: AppSettings

    var body: some View {
        NavigationStack {
            List {
                if settings.showsThermal {
                    Section {
                        ThermalPanel(stats: stats, settings: settings).padding(.vertical, 4)
                    } footer: {
                        Text("O iOS não informa a temperatura em graus aos apps, só estes 4 níveis: normal, morno, quente e crítico.")
                    }
                }
                Section {
                    ForEach(stats.metrics(settings)) { metric in
                        MetricRow(metric: metric).padding(.vertical, 4)
                    }
                }
            }
            .overlay {
                if settings.visibleKinds.isEmpty && !settings.showsThermal {
                    ContentUnavailableView(
                        "Nada para mostrar",
                        systemImage: "eye.slash",
                        description: Text("Escolha os dados na aba Ajustes.")
                    )
                }
            }
            .navigationTitle("Monitor")
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await monitor()
        }
    }

    private func monitor() async {
        while !Task.isCancelled {
            let cpu = await SystemReader.sampleCPU(seconds: Double(settings.appSeconds))
            guard !Task.isCancelled else { return }
            withAnimation { stats = SystemReader.read(cpu: cpu) }
        }
    }
}
