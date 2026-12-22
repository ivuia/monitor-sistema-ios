import AppIntents
import SwiftUI
import WidgetKit

@main
struct MonitorWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MonitorWidget", provider: StatsProvider()) { entry in
            MonitorWidgetView(stats: entry.stats)
                .containerBackground(for: .widget) { Color(.systemBackground) }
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
    var date: Date { stats.date }
}

struct StatsProvider: TimelineProvider {
    /// O iOS dá a cada widget umas 40 a 70 atualizações por dia. Pedir mais não adianta.
    private static let refreshInterval: TimeInterval = 20 * 60

    func placeholder(in context: Context) -> StatsEntry {
        StatsEntry(stats: .placeholder)
    }

    func getSnapshot(in context: Context, completion: @escaping (StatsEntry) -> Void) {
        Task { completion(await makeEntry()) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatsEntry>) -> Void) {
        Task {
            let entry = await makeEntry()
            let next = entry.date.addingTimeInterval(Self.refreshInterval)
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private func makeEntry() async -> StatsEntry {
        let cpu = await SystemReader.sampleCPU(seconds: 1)
        return StatsEntry(stats: await SystemReader.read(cpu: cpu))
    }
}

/// O botão de atualizar. Ao terminar um intent, o WidgetKit recarrega o widget sozinho.
struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Atualizar monitor"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult { .result() }
}

struct MonitorWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let stats: SystemStats

    var body: some View {
        switch family {
        case .systemMedium: medium
        case .systemLarge: large
        case .accessoryCircular: circular
        case .accessoryRectangular: rectangular
        case .accessoryInline: inline
        default: small
        }
    }

    // MARK: Tela de Início

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 4) {
                Label(stats.thermalName, systemImage: stats.thermalIcon)
                    .labelStyle(.titleAndIcon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(stats.thermalLevel == .normal ? .primary : stats.thermalLevel.color)
                    .accessibilityLabel("Temperatura: \(stats.thermalName)")
                Spacer(minLength: 0)
                refreshButton
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            ForEach([stats.cpuMetric, stats.memoryMetric, stats.batteryMetric]) { metric in
                Spacer(minLength: 4)
                VStack(spacing: 3) {
                    HStack {
                        Text(metric.name)
                        Spacer(minLength: 2)
                        Text(metric.value).fontWeight(.semibold).monospacedDigit()
                    }
                    .font(.caption)
                    .lineLimit(1)
                    Bar(metric: metric)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .invalidatableContent()
    }

    private var medium: some View {
        VStack(spacing: 10) {
            header {
                Label("Temperatura: \(stats.thermalName)", systemImage: stats.thermalIcon)
                    .font(.subheadline.weight(.semibold))
            }
            HStack(spacing: 8) {
                ForEach(stats.metrics) { metric in
                    VStack(spacing: 4) {
                        Ring(metric: metric)
                        Text(metric.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .invalidatableContent()
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            header {
                Text("Monitor").font(.headline)
            }
            Spacer(minLength: 8)
            ThermalPanel(stats: stats)
            ForEach(stats.metrics) { metric in
                Spacer(minLength: 8)
                MetricRow(metric: metric)
            }
        }
        .invalidatableContent()
    }

    private func header(@ViewBuilder title: () -> some View) -> some View {
        HStack(spacing: 6) {
            title()
            Spacer(minLength: 4)
            // A leitura é de um instante, por isso a hora dela fica à vista.
            Text(stats.date, style: .time)
                .font(.caption)
                .foregroundStyle(.secondary)
            refreshButton
        }
        .lineLimit(1)
    }

    private var refreshButton: some View {
        Button(intent: RefreshIntent()) {
            Image(systemName: "arrow.clockwise")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 28, height: 24, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Atualizar")
    }

    // MARK: Tela Bloqueada

    private var circular: some View {
        Gauge(value: stats.cpu ?? 0) {
            Text("CPU")
        } currentValueLabel: {
            Text(stats.cpuMetric.value)
        }
        .gaugeStyle(.accessoryCircular)
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label(stats.thermalName, systemImage: stats.thermalIcon)
                .font(.headline)
                .widgetAccentable()
                .accessibilityLabel("Temperatura: \(stats.thermalName)")
            Text("CPU \(stats.cpuMetric.value)")
            Text("Memória \(stats.memoryMetric.value)")
        }
        .monospacedDigit()
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var inline: some View {
        Text("CPU \(stats.cpuMetric.value) · RAM \(stats.memoryMetric.value)")
    }
}
