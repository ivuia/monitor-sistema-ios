import SwiftUI

enum Appearance: String, Codable, CaseIterable, Identifiable {
    case system, light, dark

    var id: Self { self }

    var name: String {
        switch self {
        case .system: "Automático"
        case .light: "Claro"
        case .dark: "Escuro"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }

    var widgetBackground: Color {
        switch self {
        case .system: Color(.secondarySystemGroupedBackground)
        case .light: .white
        case .dark: Color(white: 0.11)
        }
    }
}

/// Laranja e vermelho ficam de fora: são as cores dos avisos.
enum Accent: String, Codable, CaseIterable, Identifiable {
    case teal, blue, green, indigo, pink, gray

    var id: Self { self }

    var name: String {
        switch self {
        case .teal: "Verde-água"
        case .blue: "Azul"
        case .green: "Verde"
        case .indigo: "Índigo"
        case .pink: "Rosa"
        case .gray: "Cinza"
        }
    }

    var color: Color {
        switch self {
        case .teal: .teal
        case .blue: .blue
        case .green: .green
        case .indigo: .indigo
        // O `.pink` do sistema se confunde com o vermelho dos avisos.
        case .pink: Color(red: 0.88, green: 0.44, blue: 0.84)
        case .gray: .gray
        }
    }
}

enum MetricKind: String, Codable, CaseIterable, Identifiable {
    case cpu, memory, battery, storage

    var id: Self { self }

    var name: String {
        switch self {
        case .cpu: "CPU"
        case .memory: "Memória"
        case .battery: "Bateria"
        case .storage: "Disco"
        }
    }

    var icon: String {
        switch self {
        case .cpu: "cpu"
        case .memory: "memorychip"
        case .battery: "battery.75percent"
        case .storage: "internaldrive"
        }
    }
}

struct AppSettings: Codable, Equatable {
    struct MetricItem: Codable, Equatable, Identifiable {
        let kind: MetricKind
        var isVisible = true
        var id: MetricKind { kind }
    }

    /// Em %, o ponto em que a cor vira laranja.
    struct Limits: Codable, Equatable {
        var cpu = 70
        // O iOS usa quase toda a memória de propósito, por isso o limite é alto.
        var memory = 90
        var storage = 85
        var battery = 20
    }

    var appearance = Appearance.system
    var accent = Accent.teal

    var showsThermal = true
    /// A ordem daqui é a ordem na tela.
    var metrics = MetricKind.allCases.map { MetricItem(kind: $0) }
    var showsSizes = true
    var showsTime = true
    var showsRefreshButton = true

    var widgetMinutes = 20
    var appSeconds = 2
    var keepsScreenOn = false
    var limits = Limits()

    var visibleKinds: [MetricKind] { metrics.filter(\.isVisible).map(\.kind) }

    func color(for level: Level) -> Color {
        switch level {
        case .normal: accent.color
        case .attention: .orange
        case .critical: .red
        }
    }

    private static let key = "ajustes"

    static func load() -> AppSettings {
        guard let data = SharedStore.defaults.data(forKey: key),
              let settings = try? JSONDecoder().decode(AppSettings.self, from: data)
        else { return AppSettings() }
        return settings
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        SharedStore.defaults.set(data, forKey: Self.key)
    }
}

/// Onde o app grava os ajustes e o widget os lê.
enum SharedStore {
    private static let declaredGroup = "group.com.example.monitorsistema"

    private static let groupDefaults: UserDefaults? = {
        let groups = [declaredGroup] + provisionedGroups().sorted()
        let available = groups.first {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        }
        return available.flatMap { UserDefaults(suiteName: $0) }
    }()

    /// `false` quando a assinatura do app não liberou o grupo. Aí o widget usa os ajustes padrão.
    static var isShared: Bool { groupDefaults != nil }

    static var defaults: UserDefaults { groupDefaults ?? .standard }

    /// Programas como o AltStore trocam o nome do grupo ao assinar (põem o time no final).
    /// O nome que vale está no perfil que eles gravam no app e no widget.
    private static func provisionedGroups() -> [String] {
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let start = data.range(of: Data("<?xml".utf8)),
              let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex)
        else { return [] }

        let xml = Data(data[start.lowerBound..<end.upperBound])
        let profile = try? PropertyListSerialization.propertyList(from: xml, format: nil) as? [String: Any]
        let entitlements = profile?["Entitlements"] as? [String: Any]
        return entitlements?["com.apple.security.application-groups"] as? [String] ?? []
    }
}
