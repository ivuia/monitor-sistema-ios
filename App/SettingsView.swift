import SwiftUI
import WidgetKit

struct SettingsView: View {
    @Binding var settings: AppSettings
    @State private var stats = SystemReader.read(cpu: nil)
    @State private var previewFamily = WidgetFamily.systemMedium

    var body: some View {
        NavigationStack {
            List {
                if !SharedStore.isShared { sharingWarning }
                preview
                theme
                content
                widget
                Section {
                    NavigationLink("Avançado") { AdvancedSettingsView(settings: $settings) }
                }
            }
            .navigationTitle("Ajustes")
        }
        .task {
            let cpu = await SystemReader.sampleCPU(seconds: 1)
            stats = SystemReader.read(cpu: cpu)
        }
    }

    private var sharingWarning: some View {
        Section {
            Label("O widget não recebe estes ajustes", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
        } footer: {
            Text("A assinatura usada na instalação não liberou o grupo que liga o app ao widget. Os ajustes valem só no app, e o widget fica com os padrões.")
        }
    }

    private var preview: some View {
        Section("Prévia do widget") {
            Picker("Tamanho", selection: $previewFamily) {
                Text("Pequeno").tag(WidgetFamily.systemSmall)
                Text("Médio").tag(WidgetFamily.systemMedium)
                Text("Grande").tag(WidgetFamily.systemLarge)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            HomeWidgetView(family: previewFamily, stats: stats, settings: settings)
                .padding(16)
                .frame(maxWidth: previewFamily == .systemSmall ? 160 : .infinity)
                .frame(height: previewFamily == .systemLarge ? 350 : 160)
                .background(settings.appearance.widgetBackground, in: RoundedRectangle(cornerRadius: 24))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .frame(maxWidth: .infinity)
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
    }

    private var theme: some View {
        Section("Tema") {
            Picker("Aparência", selection: $settings.appearance) {
                ForEach(Appearance.allCases) { Text($0.name).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            HStack(spacing: 0) {
                ForEach(Accent.allCases) { accent in
                    Button { settings.accent = accent } label: { swatch(accent) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(accent.name)
                        .accessibilityAddTraits(settings.accent == accent ? .isSelected : [])
                }
            }
        }
    }

    private func swatch(_ accent: Accent) -> some View {
        Circle()
            .fill(accent.color)
            .frame(width: 30, height: 30)
            .overlay {
                if settings.accent == accent {
                    Image(systemName: "checkmark").font(.footnote.bold()).foregroundStyle(.white)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .contentShape(Rectangle())
    }

    private var content: some View {
        Section {
            Toggle(isOn: $settings.showsThermal) {
                Label("Temperatura", systemImage: "thermometer.medium")
            }
            ForEach($settings.metrics) { $item in
                Toggle(isOn: $item.isVisible) {
                    Label(item.kind.name, systemImage: item.kind.icon)
                }
            }
            .onMove { settings.metrics.move(fromOffsets: $0, toOffset: $1) }
        } header: {
            Text("O que aparece")
        } footer: {
            Text("Para mudar a ordem, segure um item e arraste. O widget pequeno mostra os 3 primeiros. Na Tela Bloqueada, o circular mostra só o primeiro.")
        }
    }

    private var widget: some View {
        Section("Detalhes") {
            Toggle("Tamanhos em GB", isOn: $settings.showsSizes)
            Toggle("Hora da leitura no widget", isOn: $settings.showsTime)
            Toggle("Botão de atualizar no widget", isOn: $settings.showsRefreshButton)
        }
    }
}

struct AdvancedSettingsView: View {
    @Binding var settings: AppSettings
    @State private var confirmsReset = false

    var body: some View {
        List {
            Section {
                Picker("Widget", selection: $settings.widgetMinutes) {
                    ForEach([15, 20, 30, 60], id: \.self) { Text("A cada \($0) min").tag($0) }
                }
                Picker("App aberto", selection: $settings.appSeconds) {
                    ForEach([1, 2, 5, 10], id: \.self) { Text("A cada \($0) s").tag($0) }
                }
                Toggle("Manter a tela ligada no app", isOn: $settings.keepsScreenOn)
            } header: {
                Text("Atualização")
            } footer: {
                Text("O iOS decide quando atualizar o widget e pode demorar mais que o tempo escolhido.")
            }
            Section {
                limit(.cpu, $settings.limits.cpu, 30...95)
                limit(.memory, $settings.limits.memory, 50...95)
                limit(.storage, $settings.limits.storage, 50...95)
                limit(.battery, $settings.limits.battery, 10...50)
            } header: {
                Text("Limites de aviso")
            } footer: {
                Text("A partir do limite, a cor vira laranja e, mais perto do extremo, vermelha. Na bateria, o aviso vale abaixo do limite e fora da tomada.")
            }
            Section {
                Button("Restaurar ajustes padrão", role: .destructive) { confirmsReset = true }
                    .confirmationDialog(
                        "Restaurar todos os ajustes padrão?",
                        isPresented: $confirmsReset,
                        titleVisibility: .visible
                    ) {
                        Button("Restaurar", role: .destructive) { settings = AppSettings() }
                        Button("Cancelar", role: .cancel) {}
                    }
            }
        }
        .navigationTitle("Avançado")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func limit(_ kind: MetricKind, _ value: Binding<Int>, _ range: ClosedRange<Int>) -> some View {
        Stepper(value: value, in: range, step: 5) {
            LabeledContent(kind.name, value: "\(value.wrappedValue)%")
        }
    }
}
