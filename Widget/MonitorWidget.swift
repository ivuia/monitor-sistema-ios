import SwiftUI
import WidgetKit

@main
struct MonitorWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MonitorWidget", provider: StatsProvider()) { entry in
            MonitorWidgetView(entry: entry)
                .containerBackground(for: .widget) { entry.settings.appearance.widgetBackground }
        }
        .configurationDisplayName("Monitor do sistema")
        .description("Temperatura, CPU, memória, bateria e disco.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryCircular, .accessoryRectangular, .accessoryInline,
        ])
    }
}

struct StatsEntry: TimelineEntry {
    let stats: SystemStats
    let settings: AppSettings
    var date: Date { stats.date }
}

struct StatsProvider: TimelineProvider {
    func placeholder(in context: Context) -> StatsEntry {
        StatsEntry(stats: .placeholder, settings: .load())
    }

    func getSnapshot(in context: Context, completion: @escaping (StatsEntry) -> Void) {
        Task { completion(await makeEntry()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatsEntry>) -> Void) {
        Task {
            let entry = await makeEntry()
            // O iOS dá a cada widget umas 40 a 70 atualizações por dia e decide a hora de cada uma.
            let next = entry.date.addingTimeInterval(Double(entry.settings.widgetMinutes) * 60)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private func makeEntry() async -> StatsEntry {
        let cpu = await SystemReader.sampleCPU(seconds: 1)
        return StatsEntry(stats: await SystemReader.read(cpu: cpu), settings: .load())
    }
}

struct MonitorWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StatsEntry

    private var stats: SystemStats { entry.stats }
    private var settings: AppSettings { entry.settings }
    private var metrics: [Metric] { stats.metrics(settings) }

    var body: some View {
        switch family {
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        default: HomeWidgetView(family: family, stats: stats, settings: settings)
        }
    }

    // MARK: Tela Bloqueada

    @ViewBuilder
    private var circular: some View {
        if let metric = metrics.first {
            Gauge(value: min(max(metric.fraction ?? 0, 0), 1)) {
                Image(systemName: metric.icon)
            } currentValueLabel: {
                Text(metric.value)
            }
            .gaugeStyle(.accessoryCircular)
            .accessibilityLabel(metric.name)
            .accessibilityValue(metric.value)
        } else {
            Image(systemName: stats.thermalIcon)
                .font(.title2)
                .accessibilityLabel("Temperatura: \(stats.thermalName)")
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            if settings.showsThermal {
                Label(stats.thermalName, systemImage: stats.thermalIcon)
                    .font(.headline)
                    .widgetAccentable()
                    .accessibilityLabel("Temperatura: \(stats.thermalName)")
            }
            ForEach(metrics.prefix(settings.showsThermal ? 2 : 3)) { metric in
                Text("\(metric.name) \(metric.value)")
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        let values = metrics.prefix(2).map { "\($0.name) \($0.value)" }
        return Text(values.isEmpty ? stats.thermalName : values.joined(separator: " · "))
    }
}
