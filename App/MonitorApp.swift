import SwiftUI
import WidgetKit

@main
struct MonitorApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

/// O mesmo monitor do widget, mas ao vivo: com o app aberto, mede a cada 2 segundos.
struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var stats = SystemReader.read(cpu: nil)

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ThermalPanel(stats: stats).padding(.vertical, 4)
                } footer: {
                    Text("O iOS não informa a temperatura em graus aos apps, só estes 4 níveis: normal, morno, quente e crítico.")
                }
                Section {
                    ForEach(stats.metrics) { metric in
                        MetricRow(metric: metric).padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Monitor")
        }
        .task(id: scenePhase) {
            guard scenePhase == .active else { return }
            await monitor()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { WidgetCenter.shared.reloadAllTimelines() }
        }
    }

    private func monitor() async {
        while !Task.isCancelled {
            let cpu = await SystemReader.sampleCPU(seconds: 2)
            guard !Task.isCancelled else { return }
            withAnimation { stats = SystemReader.read(cpu: cpu) }
        }
    }
}
