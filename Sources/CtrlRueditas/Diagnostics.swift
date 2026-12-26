import AppKit

struct SessionLog {
  private(set) var rows: [String] = []
  private(set) var start: Double?
  var recording: Bool { start != nil }
  var csv: String {
    "ms,pantalla,evento,ctrl_al_girar,delta,unidad,umbral,sentido,envio_pct,ms_desde_inicio,detalle\n"
      + rows.joined(separator: "\n") + "\n"
  }
  mutating func begin(_ time: Double) {
    rows.removeAll()
    start = time
  }
  mutating func stop() { start = nil }
  mutating func add(_ time: Double, _ display: UInt32, _ kind: String, _ fields: [String]) {
    guard let start else { return }
    let ms = String(Int(((time - start) * 1000).rounded()))
    rows.append(
      ([ms, String(display), kind] + fields).map {
        "\"" + $0.replacingOccurrences(of: "\"", with: "\"\"") + "\""
      }.joined(separator: ","))
    if rows.count >= 5000 { stop() }
  }
}

private final class Gauge: NSView {
  var input = ""
  var status = ""
  var clock = ""
  var percent = 0
  var recording = false
  override var isFlipped: Bool { true }
  override func draw(_ dirtyRect: NSRect) {
    let base = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 17, yRadius: 17)
    NSColor(calibratedRed: 0.06, green: 0.09, blue: 0.14, alpha: 0.96).setFill()
    base.fill()
    NSColor.white.withAlphaComponent(0.18).setStroke()
    base.stroke()
    let mint = NSColor(calibratedRed: 0.38, green: 0.94, blue: 0.80, alpha: 1)
    let pale = NSColor.white.withAlphaComponent(0.78)
    func label(
      _ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: NSColor,
      _ weight: NSFont.Weight = .medium
    ) {
      (s as NSString).draw(
        at: NSPoint(x: x, y: y),
        withAttributes: [
          .font: NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight),
          .foregroundColor: color,
        ])
    }
    label("⌃  CTRL  +  RUEDA", 18, 13, 11, mint, .bold)
    if recording { label("● REC", 145, 13, 11, .systemRed, .bold) }
    label(clock, 292, 12, 12, pale)
    label(input, 18, 32, 18, .white, .semibold)
    label("Envío del atajo", 18, 64, 12, pale)
    label("\(percent) %", 310, 63, 13, mint, .bold)
    NSColor.white.withAlphaComponent(0.15).setFill()
    NSBezierPath(roundedRect: NSRect(x: 18, y: 86, width: 334, height: 6), xRadius: 3, yRadius: 3)
      .fill()
    mint.setFill()
    NSBezierPath(
      roundedRect: NSRect(x: 18, y: 86, width: 334 * CGFloat(percent) / 100, height: 6), xRadius: 3,
      yRadius: 3
    ).fill()
    label(status, 18, 104, 13, .white)
  }
}

final class Diagnostics: NSObject {
  static let shared = Diagnostics()
  private let gauge = Gauge(frame: NSRect(x: 0, y: 0, width: 370, height: 136))
  private lazy var panel: NSPanel = {
    let p = NSPanel(
      contentRect: gauge.bounds, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    p.contentView = gauge
    p.level = .statusBar
    p.backgroundColor = .clear
    p.isOpaque = false
    p.ignoresMouseEvents = true
    p.hidesOnDeactivate = false
    p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    p.animationBehavior = .none
    return p
  }()
  private var log = SessionLog()
  private var show = false
  private var start: Double?
  private var screenID: UInt32?
  private var hide: DispatchWorkItem?
  private var rec: NSMenuItem!
  private var save: NSMenuItem!
  private var clear: NSMenuItem!
  private weak var button: NSStatusBarButton?
  private var now: Double { ProcessInfo.processInfo.systemUptime }
  func install(_ menu: NSMenu, _ button: NSStatusBarButton?) {
    self.button = button
    menu.autoenablesItems = false
    func item(_ name: String, _ action: Selector) -> NSMenuItem {
      let i = menu.addItem(withTitle: name, action: action, keyEquivalent: "")
      i.target = self
      return i
    }
    item("Mostrar indicador", #selector(toggle(_:))).state = .off
    rec = item("", #selector(record))
    save = item("Exportar CSV…", #selector(exportCSV))
    clear = item("Borrar registro en memoria", #selector(discard))
    update()
  }
  private func update() {
    gauge.recording = log.recording
    gauge.needsDisplay = true
    button?.title = log.recording ? "⇆ REC" : "⇆"
    rec.title =
      log.recording
      ? "Detener registro"
      : (log.rows.isEmpty ? "Iniciar registro" : "Registro detenido · \(log.rows.count) filas")
    rec.isEnabled = log.recording || log.rows.isEmpty
    save.isEnabled = !log.recording && !log.rows.isEmpty
    clear.isEnabled = save.isEnabled
  }
  @objc private func toggle(_ item: NSMenuItem) {
    show.toggle()
    item.state = show ? .on : .off
    if !show { panel.orderOut(nil) }
  }
  @objc private func record() {
    if log.recording { log.stop() } else { log.begin(now) }
    update()
  }
  @objc private func discard() {
    log = SessionLog()
    update()
  }
  @objc private func exportCSV() {
    let dialog = NSSavePanel()
    dialog.nameFieldStringValue = "CtrlRueditas-\(Int(Date().timeIntervalSince1970)).csv"
    guard dialog.runModal() == .OK, let url = dialog.url else { return }
    do { try log.csv.write(to: url, atomically: true, encoding: .utf8) } catch {
      NSAlert(error: error).runModal()
    }
  }
  private func present(_ id: UInt32) {
    guard show else { return }
    if screenID != id || !panel.isVisible {
      guard
        let screen = NSScreen.screens.first(where: {
          ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32) == id
        })
      else { return }
      screenID = id
      let area = screen.visibleFrame
      panel.setFrameOrigin(NSPoint(x: area.midX - 185, y: area.minY + 48))
      panel.orderFrontRegardless()
    }
    gauge.needsDisplay = true
    hide?.cancel()
    let job = DispatchWorkItem { [weak self] in self?.panel.orderOut(nil) }
    hide = job
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.65, execute: job)
  }
  func input(
    _ id: UInt32, time: Double, delta: Double, pixels: Bool, limit: Double, decision: Bool?
  ) {
    guard show || log.recording else { return }
    let unit = pixels ? "px" : "líneas"
    let sense = decision.map { $0 ? "derecha" : "izquierda" } ?? ""
    let text = decision.map { $0 ? "→" : "←" } ?? "·"
    gauge.input = String(format: "%@   Δ %+.1f %@   /   umbral %.1f", text, delta, unit, limit)
    gauge.percent = 0
    gauge.clock = ""
    gauge.status = decision == nil ? "Sin disparo · umbral o pausa" : "Giro recibido"
    append(time, id, "rueda", ["1", String(delta), unit, String(limit), sense, "", "", ""])
    present(id)
  }
  private func append(_ t: Double, _ id: UInt32, _ kind: String, _ fields: [String]) {
    guard log.recording else { return }
    log.add(t, id, kind, fields)
    if !log.recording { update() }
  }
  func event(
    _ id: UInt32, _ kind: String, _ detail: String, progress: Double? = nil, final: Bool = false
  ) {
    guard show || log.recording else { return }
    let t = now
    if kind == "inicio" {
      start = t
      gauge.percent = 0
    }
    if let progress { gauge.percent = Int((abs(progress) * 100).rounded()) }
    let ms = start.map { String(Int((t - $0) * 1000)) } ?? ""
    gauge.clock = ms.isEmpty ? "" : ms + " ms"
    gauge.status = detail
    append(t, id, kind, ["", "", "", "", "", String(gauge.percent), ms, detail])
    if final { start = nil }
    present(id)
  }
}
