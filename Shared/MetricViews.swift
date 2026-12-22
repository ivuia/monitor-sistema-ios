import SwiftUI
import WidgetKit

enum Level {
    case normal, attention, critical

    var color: Color {
        switch self {
        case .normal: .teal
        case .attention: .orange
        case .critical: .red
        }
    }

    /// Para medidas em que "mais" é pior.
    init(_ value: Double?, attention: Double, critical: Double) {
        guard let value else { self = .normal; return }
        self = value >= critical ? .critical : value >= attention ? .attention : .normal
    }
}

struct Metric: Identifiable {
    let name: String
    let icon: String
    let fraction: Double?
    let detail: String?
    let level: Level

    var id: String { name }

    var value: String {
        guard let fraction else { return "—" }
        return fraction.formatted(.percent.precision(.fractionLength(0)))
    }
}

extension SystemStats {
    var cpuMetric: Metric {
        Metric(
            name: "CPU",
            icon: "cpu",
            fraction: cpu,
            detail: nil,
            level: Level(cpu, attention: 0.7, critical: 0.9)
        )
    }

    var memoryMetric: Metric {
        let fraction = memoryUsed.map { Double($0) / Double(memoryTotal) }
        // O iOS usa quase toda a memória de propósito, por isso os limites são altos.
        return Metric(
            name: "Memória",
            icon: "memorychip",
            fraction: fraction,
            detail: memoryUsed.map {
                "\(Self.size(Int64($0), .memory)) de \(Self.size(Int64(memoryTotal), .memory))"
            },
            level: Level(fraction, attention: 0.9, critical: 0.97)
        )
    }

    var storageMetric: Metric {
        guard let storageUsed, let storageTotal else {
            return Metric(name: "Disco", icon: "internaldrive", fraction: nil, detail: nil, level: .normal)
        }
        let fraction = Double(storageUsed) / Double(storageTotal)
        return Metric(
            name: "Disco",
            icon: "internaldrive",
            fraction: fraction,
            detail: "\(Self.size(storageUsed, .file)) de \(Self.size(storageTotal, .file))",
            level: Level(fraction, attention: 0.85, critical: 0.95)
        )
    }

    var batteryMetric: Metric {
        let level: Level
        if let battery, !isCharging, battery <= 0.2 {
            level = battery <= 0.1 ? .critical : .attention
        } else {
            level = .normal
        }
        return Metric(
            name: "Bateria",
            icon: isCharging ? "battery.100percent.bolt" : "battery.75percent",
            fraction: battery,
            detail: isCharging ? "Na tomada" : nil,
            level: level
        )
    }

    var metrics: [Metric] { [cpuMetric, memoryMetric, batteryMetric, storageMetric] }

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

    private static func size(_ bytes: Int64, _ style: ByteCountFormatStyle.Style) -> String {
        bytes.formatted(.byteCount(style: style))
    }
}

struct Bar: View {
    let metric: Metric

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.quaternary)
                Capsule()
                    .fill(metric.level.color)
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
                .stroke(metric.level.color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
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

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Temperatura: \(stats.thermalName)", systemImage: stats.thermalIcon)
                .font(.headline)
                .lineLimit(1)
            HStack(spacing: 4) {
                ForEach(0..<4, id: \.self) { step in
                    if step <= stats.thermal.rawValue {
                        Capsule().fill(stats.thermalLevel.color).widgetAccentable()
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
