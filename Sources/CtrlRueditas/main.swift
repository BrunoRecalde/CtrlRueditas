import AppKit
import ServiceManagement
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let menu = NSMenu()
  private var enabled: NSMenuItem!
  private var login: NSMenuItem!
  private var settingsWindow: NSWindow?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.setActivationPolicy(.accessory)
    let other = NSWorkspace.shared.runningApplications.contains {
      $0.processIdentifier != ProcessInfo.processInfo.processIdentifier
        && ($0.bundleIdentifier == Bundle.main.bundleIdentifier
          || ($0.localizedName ?? "").hasPrefix("CtrlRueditas"))
    }
    guard !other else {
      alert(
        "CtrlRueditas ya está en ejecución", "Cerrá las demás copias antes de abrir esta versión.")
      NSApp.terminate(nil)
      return
    }
    item.button?.toolTip = "CtrlRueditas · Control + rueda"
    menu.delegate = self
    enabled = add("Activado", #selector(toggle))
    enabled.state = .on
    let status = add("Control + rueda para cambiar de escritorio", nil)
    MonitorSwitch.shared.report = { [weak self] message, stop in
      status.title = message
      if stop && isEnabled { self?.toggle() }
    }
    menu.addItem(.separator())
    add("Configuración…", #selector(configure), ",")
    login = add("Abrir al iniciar sesión", #selector(toggleLogin))
    let diagnostics = NSMenu()
    Diagnostics.shared.install(diagnostics, item.button)
    let tools = add("Diagnóstico", nil)
    tools.submenu = diagnostics
    tools.isEnabled = true
    menu.addItem(.separator())
    add("Acerca de CtrlRueditas", #selector(about))
    add("Salir de CtrlRueditas", #selector(quit), "q")
    item.menu = menu
    guard AXIsProcessTrusted(), createEventTap() else {
      alert(
        "No se pudo activar CtrlRueditas",
        "Revisá Privacidad y seguridad → Accesibilidad para esta copia y volvé a abrirla. Si la captura sigue fallando, revisá Monitorización de entrada."
      )
      NSApp.terminate(nil)
      return
    }
    if isZoomScrollEnabled() {
      alert(
        "Posible conflicto con el zoom",
        "Si el zoom del sistema usa Control + rueda, puede interferir con los cambios de escritorio."
      )
    }
  }

  @discardableResult private func add(_ title: String, _ action: Selector?, _ key: String = "")
    -> NSMenuItem
  {
    menu.autoenablesItems = false
    let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: key)
    entry.target = self
    entry.isEnabled = action != nil
    return entry
  }

  func menuWillOpen(_ menu: NSMenu) {
    let status = SMAppService.mainApp.status
    login.state = status == .enabled ? .on : (status == .requiresApproval ? .mixed : .off)
    login.title =
      status == .requiresApproval
      ? "Inicio pendiente · revisar en Ajustes…" : "Abrir al iniciar sesión"
  }

  @objc private func toggleLogin() {
    let service = SMAppService.mainApp
    do {
      switch service.status {
      case .enabled: try service.unregister()
      case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
      default:
        try service.register()
        if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
      }
    } catch {
      alert("No se pudo cambiar el inicio automático", error.localizedDescription)
    }
  }

  private func alert(_ title: String, _ text: String) {
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = text
    alert.runModal()
  }

  @objc private func toggle() {
    isEnabled.toggle()
    if !isEnabled { MonitorSwitch.shared.interrupt() }
    wheel = Wheel()
    enabled.title = isEnabled ? "Activado" : "En pausa"
    enabled.state = isEnabled ? .on : .off
    item.button?.alphaValue = isEnabled ? 1 : 0.5
  }

  @objc private func configure() {
    if settingsWindow == nil {
      let view = SettingsView(settings: .shared) { [weak self] in self?.settingsWindow?.close() }
      let w = NSWindow(contentViewController: NSHostingController(rootView: view))
      w.styleMask = [.titled, .closable]
      w.isReleasedWhenClosed = false
      w.title = "Configuración"
      w.center()
      settingsWindow = w
    }
    NSApp.activate()
    settingsWindow?.makeKeyAndOrderFront(nil)
  }

  @objc private func about() {
    NSApp.activate()
    NSApp.orderFrontStandardAboutPanel(nil)
  }
  func applicationWillTerminate(_ notification: Notification) { MonitorSwitch.shared.interrupt() }
  @objc private func quit() { NSApp.terminate(nil) }
}

guard Bundle.main.bundleURL.pathExtension == "app" else {
  print("Abrí el paquete CtrlRueditas.app generado con make app.")
  exit(1)
}
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
