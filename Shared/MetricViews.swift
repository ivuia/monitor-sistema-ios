import SwiftUI
import WidgetKit

enum Level {
    case normal, attention, critical

    /// Para medidas em que "mais" é pior. `limit` em %, o ponto em que começa a atenção.
    /// O crítico começa a 2/3 do caminho entre o limite e 100%.
    init(_ value: Double?, limit: Int) {
        guard let value else { self = .normal; return }
        let attention = Double(limit) / 100
        let critical = attention + (1 - attention) * 2 / 3
        self = value >= critical ? .critical : value >= attention ? .attention : .normal
    }
}

struct Metric: Identifiable {
    let kind: MetricKind
    let icon: String
    let fraction: Double?
    let detail: String?
    let color: Color

    var id: MetricKind { kind }
    var name: String { kind.name }

    var value: String {
        guard let fraction else { return "—" }
        return fraction.formatted(.percent.precision(.fractionLength(0)))
    }
}

extension SystemStats {
    /// As medidas que a pessoa escolheu, na ordem dela.
    func metrics(_ settings: AppSettings) -> [Metric] {
        settings.visibleKinds.map { kind in
            switch kind {
            case .cpu: cpuMetric(settings)
            case .memory: memoryMetric(settings)
            case .battery: batteryMetric(settings)
            case .storage: storageMetric(settings)
            }
        }
    }

    private func cpuMetric(_ settings: AppSettings) -> Metric {
        Metric(
            kind: .cpu,
            icon: MetricKind.cpu.icon,
            fraction: cpu,
            detail: nil,
            color: settings.color(for: Level(cpu, limit: settings.limits.cpu))
        )
    }

    private func memoryMetric(_ settings: AppSettings) -> Metric {
        var fraction: Double?
        var detail: String?
        if let memoryUsed {
            fraction = Double(memoryUsed) / Double(memoryTotal)
            detail = Self.sizes(Int64(memoryUsed), Int64(memoryTotal), .memory)
        }
        return Metric(
            kind: .memory,
            icon: MetricKind.memory.icon,
            fraction: fraction,
            detail: settings.showsSizes ? detail : nil,
            color: settings.color(for: Level(fraction, limit: settings.limits.memory))
        )
    }

    private func storageMetric(_ settings: AppSettings) -> Metric {
        var fraction: Double?
        var detail: String?
        if let storageUsed, let storageTotal {
            fraction = Double(storageUsed) / Double(storageTotal)
            detail = Self.sizes(storageUsed, storageTotal, .file)
        }
        return Metric(
            kind: .storage,
            icon: MetricKind.storage.icon,
            fraction: fraction,
            detail: settings.showsSizes ? detail : nil,
            color: settings.color(for: Level(fraction, limit: settings.limits.storage))
        )
    }

    private func batteryMetric(_ settings: AppSettings) -> Metric {
        let limit = Double(settings.limits.battery) / 100
        let level: Level
        if let battery, !isCharging, battery <= limit {
            level = battery <= limit / 2 ? .critical : .attention
        } else {
            level = .normal
        }
        return Metric(
            kind: .battery,
            icon: isCharging ? "battery.100percent.bolt" : MetricKind.battery.icon,
            fraction: battery,
            detail: isCharging ? "Na tomada" : nil,
            color: settings.color(for: level)
        )
    }

    private static func sizes(_ used: Int64, _ total: Int64, _ style: ByteCountFormatStyle.Style) -> String {
        "\(used.formatted(.byteCount(style: style))) de \(total.formatted(.byteCount(style: style)))"
    }

    var thermalName: String {
        switch thermal {
        case .nominal: "Normal"
        case .fair: "Morno"
        case .serious: "Quente"
        case .critical: "Crítico"
        @unknown default: "—"
        }
    }

    var thermalLevel: Level {
        switch thermal {
        case .serious: .attention
        case .critical: .critical
        default: .normal
        }
    }

    var thermalIcon: String {
        switch thermal {
        case .fair: "thermometer.medium"
        case .serious, .critical: "thermometer.high"
        default: "thermometer.low"
        }
    }
}

struct Bar: View {
    let metric: Metric

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(metric.color)
                    .frame(width: proxy.size.width * min(max(metric.fraction ?? 0, 0), 1))
                    .widgetAccentable()
            }
        }
        .frame(height: 6)
        .accessibilityHidden(true)
    }
}

struct Ring: View {
    let metric: Metric

    var body: some View {
        ZStack {
            Circle().stroke(.quaternary, lineWidth: 6)
            Circle()
                .trim(from: 0, to: min(max(metric.fraction ?? 0, 0), 1))
                .stroke(metric.color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
            Text(metric.value)
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 7)
        }
        .padding(3)
    }
}

/// Nome, valor, barra e, quando houver, o detalhe ("5,2 GB de 8 GB").
struct MetricRow: View {
    let metric: Metric

    var body: some View {
        VStack(spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Image(systemName: metric.icon)
                    .foregroundStyle(.secondary)
                    .frame(width: 22)
                    .accessibilityHidden(true)
                Text(metric.name)
                if let detail = metric.detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 4)
                Text(metric.value)
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
            .font(.subheadline)
            .lineLimit(1)
            Bar(metric: metric)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Os 4 níveis que o iOS informa, do normal ao crítico.
struct ThermalPanel: View {
    let stats: SystemStats
    let settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Temperatura: \(stats.thermalName)", systemImage: stats.thermalIcon)
                .font(.headline)
                .lineLimit(1)
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { step in
                    if step <= stats.thermal.rawValue {
                        Capsule().fill(settings.color(for: stats.thermalLevel)).widgetAccentable()
                    } else {
                        Capsule().fill(.quaternary)
                    }
                }
            }
            .frame(height: 6)
            .accessibilityHidden(true)
        }
    }
}
