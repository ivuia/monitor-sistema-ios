import AppIntents
import SwiftUI
import WidgetKit

/// O botão de atualizar. Ao terminar um intent, o WidgetKit recarrega o widget sozinho.
struct RefreshIntent: AppIntent {
    static let title: LocalizedStringResource = "Atualizar monitor"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult { .result() }
}

/// O widget da Tela de Início. Fica em Shared porque a aba Ajustes mostra uma prévia dele.
struct HomeWidgetView: View {
    let family: WidgetFamily
    let stats: SystemStats
    let settings: AppSettings

    private var metrics: [Metric] { stats.metrics(settings) }

    var body: some View {
        Group {
            if metrics.isEmpty && !settings.showsThermal {
                Text("Escolha o que mostrar na aba Ajustes do app.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
                switch family {
                case .systemMedium: medium
                case .systemLarge: large
                default: small
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .invalidatableContent()
        .appearance(settings.appearance)
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(showsTime: false) {
                thermalTitle(stats.thermalName).font(.footnote.weight(.semibold))
            }
            ForEach(metrics.prefix(3)) { metric in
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
    }

    private var medium: some View {
        VStack(spacing: 10) {
            header(showsTime: settings.showsTime) {
                thermalTitle("Temperatura: \(stats.thermalName)").font(.subheadline.weight(.semibold))
            }
            HStack(spacing: 8) {
                ForEach(metrics) { metric in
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
    }

    private var large: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(showsTime: settings.showsTime) {
                Text("Monitor").font(.headline)
            }
            if settings.showsThermal {
                Spacer(minLength: 8)
                ThermalPanel(stats: stats, settings: settings)
            }
            ForEach(metrics) { metric in
                Spacer(minLength: 8)
                MetricRow(metric: metric)
            }
        }
    }

    /// A temperatura ou, se ela estiver oculta, o nome do app.
    @ViewBuilder
    private func thermalTitle(_ text: String) -> some View {
        if settings.showsThermal {
            Label(text, systemImage: stats.thermalIcon)
                .labelStyle(.titleAndIcon)
                .foregroundStyle(stats.thermalLevel == .normal ? .primary : settings.color(for: stats.thermalLevel))
                .accessibilityLabel("Temperatura: \(stats.thermalName)")
        } else {
            Text("Monitor")
        }
    }

    private func header(showsTime: Bool, @ViewBuilder title: () -> some View) -> some View {
        HStack(spacing: 6) {
            title()
            Spacer(minLength: 0)
            if showsTime {
                // A leitura é de um instante, por isso a hora dela fica à vista.
                Text(stats.date, style: .time)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if settings.showsRefreshButton { refreshButton }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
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
}

private extension View {
    @ViewBuilder
    func appearance(_ appearance: Appearance) -> some View {
        if let scheme = appearance.colorScheme {
            environment(\.colorScheme, scheme)
        } else {
            self
        }
    }
}
