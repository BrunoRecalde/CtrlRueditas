import AppKit
import ApplicationServices

struct ScrollSample {
  let delta: Double
  let limit: Double
  let pixelsUsed: Bool

  init?(lines: Double, pixels: Double, continuous: Bool, threshold: Double) {
    guard lines != 0 || pixels != 0 else { return nil }
    let usePixels = pixels != 0 && (continuous || lines == 0)
    pixelsUsed = usePixels
    delta = usePixels ? pixels : lines
    limit = usePixels ? threshold * 8 : ceil(threshold / 4)
  }
}

struct MonitorPlan {
  let display: UInt32
  let before: [UInt32: Desktop]
  let target: Int

  init?(display: UInt32, before: [UInt32: Desktop], right: Bool) {
    guard let desktop = before[display], desktop.allows(right: right),
      before.values.allSatisfy({
        $0.ids.count == $0.count && $0.ids.indices.contains($0.current)
          && Set($0.ids).count == $0.count
      })
    else { return nil }
    self.display = display
    self.before = before
    target = desktop.current + (right ? 1 : -1)
  }

  var projected: [UInt32: Desktop] {
    guard let original = before[display] else { return before }
    var expected = before
    expected[display] = Desktop(current: target, count: original.count, ids: original.ids)
    return expected
  }

  func verified(_ after: [UInt32: Desktop]) -> Bool {
    after == projected
  }
}

typealias Screens = [UInt32: Desktop]

struct Arrow {
  let right: Bool
  var code: CGKeyCode { right ? 124 : 123 }
  var label: String { right ? "Ctrl →" : "Ctrl ←" }
  var script: String {
    "tell application \"System Events\" to key code \(code) using {control down}"
  }
  static func accepts(_ flags: CGEventFlags) -> Bool {
    flags.intersection([.maskControl, .maskCommand, .maskShift, .maskAlternate]) == .maskControl
  }
}

// Project each new shortcut from the previous destination even when the Dock
// still reports the old desktop. An inversion at an edge must be accepted.
struct Burst {
  let initial: Screens
  private(set) var expected: Screens
  private(set) var touched: Set<UInt32> = []
  private(set) var count = 0
  init(_ initial: Screens) {
    self.initial = initial
    expected = initial
  }
  mutating func add(_ id: UInt32, right: Bool) -> Int? {
    guard let plan = MonitorPlan(display: id, before: expected, right: right) else { return nil }
    expected = plan.projected
    touched.insert(id)
    count += 1
    return plan.target
  }
  func consistent(_ actual: Screens) -> Bool {
    guard actual.keys == initial.keys else { return false }
    return initial.allSatisfy { id, old in
      guard let new = actual[id], old.ids == new.ids else { return false }
      return touched.contains(id) || old == new
    }
  }
  func result(_ actual: Screens) -> String {
    if !consistent(actual) { return "En pausa · cambió otra pantalla o la lista" }
    if actual == expected {
      if expected == initial { return "En origen · recorrido sin confirmar" }
      return count == 1 ? "Cambio verificado" : "Destino final verificado · \(count) envíos"
    }
    return actual == initial ? "Sin cambio detectado" : "Destino final distinto al previsto"
  }
}

final class MonitorSwitch {
  static let shared = MonitorSwitch()
  var report: ((String, Bool) -> Void)?
  private var batch: Burst?
  private var generation = 0
  private var lastID: UInt32 = 0
  private var sending = false
  private var scripts: [Bool: NSAppleScript] = [:]
  private func snapshot() -> Screens? {
    let screens = NSScreen.screens
    guard !screens.isEmpty, screens.count == 1 || NSScreen.screensHaveSeparateSpaces else {
      return nil
    }
    var map = Screens()
    for screen in screens {
      guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32,
        map[id] == nil, let desktop = Desktop.read(id)
      else { return nil }
      map[id] = desktop
    }
    return map
  }
  func interrupt() {
    generation += 1
    batch = nil
  }
  private func finish(_ title: String, stop: Bool = false) {
    interrupt()
    Diagnostics.shared.event(lastID, "resultado", title, final: true)
    report?(title, stop)
  }
  func start(display: UInt32, right: Bool, time: Double) {
    guard !sending else { return }
    func skip(_ text: String) { Diagnostics.shared.event(display, "omitido", text) }
    guard let actual = snapshot(), actual[display] != nil else {
      skip("Sin datos de escritorios")
      return
    }
    var candidate = batch ?? Burst(actual)
    guard candidate.consistent(actual) else {
      finish("En pausa · cambió otra pantalla o la lista", stop: true)
      return
    }
    guard let target = candidate.add(display, right: right) else {
      skip("Sin escritorio vecino")
      return
    }
    guard let cursor = CGEvent(source: nil)?.location, screenAt(cursor) == display,
      Arrow.accepts(CGEventSource.flagsState(.combinedSessionState)),
      ProcessInfo.processInfo.systemUptime - time < 0.15
    else {
      skip("Cursor, tiempo o modificadores cambiaron")
      return
    }
    let arrow = Arrow(right: right)
    let title = "\(arrow.label) · escritorio \(target+1)"
    lastID = display
    generation += 1
    let token = generation
    sending = true
    defer { sending = false }
    Diagnostics.shared.event(display, "inicio", "\(title) · System Events")
    guard let point = CGEvent(source: nil)?.location, screenAt(point) == display else {
      finish("Cancelado · cursor fuera del monitor")
      return
    }
    if scripts[right] == nil { scripts[right] = NSAppleScript(source: arrow.script) }
    guard let script = scripts[right] else {
      finish("Error al preparar el atajo")
      return
    }
    var err: NSDictionary?
    script.executeAndReturnError(&err)
    if let err {
      let denied = (err[NSAppleScript.errorNumber] as? NSNumber)?.intValue == -1743
      finish(
        denied ? "En pausa · revisá Automatización" : "En pausa · error de System Events",
        stop: true)
      return
    }
    guard generation == token else { return }
    batch = candidate
    Diagnostics.shared.event(display, "envio", title, progress: 1)
    // Coalesce observations only. No timer gates the next keystroke.
    observe(token, remaining: 10)
  }
  private func observe(_ token: Int, remaining: Int) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.10) {
      guard self.generation == token, let b = self.batch else { return }
      if let actual = self.snapshot() {
        let matches = b.expected == actual && actual != b.initial
        if !b.consistent(actual) || remaining == 0 || (matches && remaining <= 8) {
          self.finish(b.result(actual), stop: !b.consistent(actual))
          return
        }
      } else if remaining == 0 {
        self.finish("En pausa · sin verificación", stop: true)
        return
      }
      self.observe(token, remaining: remaining - 1)
    }
  }
}
