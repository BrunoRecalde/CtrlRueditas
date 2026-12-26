import SwiftUI

final class Settings: ObservableObject {
  static let shared = Settings()
  private let defaults: UserDefaults
  @Published var threshold: Double { didSet { defaults.set(threshold, forKey: "threshold") } }
  @Published var interval: Double { didSet { defaults.set(interval, forKey: "interval") } }
  @Published var inverted: Bool { didSet { defaults.set(inverted, forKey: "inverted") } }

  init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
    threshold = min(12, max(1, defaults.object(forKey: "threshold") as? Double ?? 4))
    interval = min(0.24, max(0.04, defaults.object(forKey: "interval") as? Double ?? 0.09))
    inverted = defaults.bool(forKey: "inverted")
  }

  func reset() {
    threshold = 4
    interval = 0.09
    inverted = false
  }
}

struct SettingsView: View {
  @ObservedObject var settings: Settings
  let close: () -> Void

  var body: some View {
    VStack(spacing: 0) {
      HStack(spacing: 14) {
        Image(nsImage: NSApplication.shared.applicationIconImage).resizable().frame(
          width: 56, height: 56)
        VStack(alignment: .leading, spacing: 4) {
          Text("CtrlRueditas").font(.title2.bold())
          Text("Control + rueda cambia el escritorio bajo el cursor.").foregroundStyle(.secondary)
        }
        Spacer()
      }.padding(.horizontal, 20).padding(.top, 12)
      Form {
        Section("Al girar hacia abajo") {
          Picker("Dirección", selection: $settings.inverted) {
            Text("Avanzar →").tag(false)
            Text("← Retroceder").tag(true)
          }.pickerStyle(.segmented)
        }
        Section {
          LabeledContent("Umbral de giro", value: "\(Int(settings.threshold)) de 12")
          Slider(value: $settings.threshold, in: 1...12, step: 1).accessibilityLabel(
            "Umbral de giro")
        } footer: {
          Text(
            "Un umbral menor requiere menos recorrido. Con una rueda por pasos, probá 4 para empezar."
          )
        }
        Section {
          LabeledContent(
            "Intervalo de repetición", value: "\(Int((settings.interval * 1000).rounded())) ms")
          Slider(value: $settings.interval, in: 0.04...0.24, step: 0.01).accessibilityLabel(
            "Intervalo de repetición")
        } footer: {
          Text(
            "Solo limita giros seguidos en el mismo sentido. Al invertir la rueda, el cambio se pide de inmediato."
          )
        }
      }.formStyle(.grouped)
      HStack {
        Button("Restaurar valores", action: settings.reset)
        Spacer()
        Button("Listo", action: close).keyboardShortcut(.defaultAction)
      }.padding(.horizontal, 20).padding(.bottom, 18)
    }.frame(width: 460, height: 505)
  }
}
