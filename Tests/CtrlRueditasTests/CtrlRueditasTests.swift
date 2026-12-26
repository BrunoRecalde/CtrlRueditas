import CoreGraphics
import Testing

@testable import CtrlRueditas

extension Wheel {
  fileprivate mutating func turn(
    _ screen: UInt32, _ delta: Double, _ time: Double, invert: Bool = false
  ) -> Bool? {
    step(display: screen, delta: delta, at: time, threshold: 4, delay: 0.4, inverted: invert)
  }
}

@Test func independentDisplays() {
  var w = Wheel()
  #expect(w.turn(1, -3, 0) == nil)
  #expect(w.turn(2, -1, 0.01) == nil)
  #expect(w.turn(2, -3, 0.02) == true)
  #expect(w.turn(1, 4, 0.03) == false)
  #expect(w.turn(2, -20, 0.04) == nil)
  #expect(w.turn(2, 1, 0.43) == nil)
}

@Test func directionAndPause() {
  var w = Wheel()
  #expect(w.turn(1, 3, 0) == nil)
  #expect(w.turn(1, -4, 0.1) == true)
  #expect(w.turn(1, 3, 1) == nil)
  #expect(w.turn(1, 1, 2) == nil)
  #expect(w.turn(1, 3, 2.1, invert: true) == true)
  #expect(adjustedDelta(1, natural: true) == -1)
  #expect(adjustedDelta(1, natural: false) == 1)
}

@Test func edges() {
  let single = Desktop(current: 0, count: 1)
  #expect(!single.allows(right: true))
  #expect(!single.allows(right: false))
  #expect(Desktop(current: 0, count: 5).allows(right: true))
  #expect(!Desktop(current: 4, count: 5).allows(right: true))
}

@Test func scrollUnits() {
  let line = ScrollSample(lines: -1, pixels: 0, continuous: true, threshold: 4)
  #expect(line?.delta == -1)
  #expect(line?.limit == 1)
  let pixel = ScrollSample(lines: 0, pixels: 12, continuous: false, threshold: 4)
  #expect(pixel?.delta == 12)
  #expect(pixel?.limit == 32)
  #expect(ScrollSample(lines: 0, pixels: 0, continuous: false, threshold: 4) == nil)
  #expect(ScrollSample(lines: 1, pixels: 10, continuous: false, threshold: 4)?.delta == 1)
}

@Test func onlyTargetMoves() throws {
  let a = Desktop(current: 1, count: 3, ids: [8, 5, 6])
  let b = Desktop(current: 0, count: 2, ids: [40, 41])
  let before: [UInt32: Desktop] = [11: a, 22: b]
  let plan = try #require(MonitorPlan(display: 22, before: before, right: true))
  let next = Desktop(current: 1, count: 2, ids: b.ids)
  #expect(plan.verified([11: a, 22: next]))
  #expect(!plan.verified(before))
  #expect(!plan.verified([22: next]))
  #expect(!plan.verified([11: Desktop(current: 2, count: 3, ids: a.ids), 22: next]))
  #expect(!plan.verified([11: a, 22: Desktop(current: 1, count: 2, ids: [41, 40])]))
  #expect(MonitorPlan(display: 22, before: before, right: false) == nil)
  #expect(MonitorPlan(display: 99, before: before, right: true) == nil)
  #expect(MonitorPlan(display: 11, before: before, right: false)?.target == 0)
}

@Test func directionOverridesDelay() {
  var w = Wheel()
  #expect(w.turn(1, -4, 0) == true)
  #expect(w.turn(1, 4, 0.01) == false)
  #expect(w.turn(1, 4, 0.02) == nil)
  #expect(w.turn(1, -4, 0.03) == true)
}

@Test func explicitRecordingAndStop() {
  var s = SessionLog()
  let f = ["1", "-1.0", "líneas", "1", "derecha", "", "", ""]
  s.add(1, 11, "rueda", f)
  #expect(s.rows.isEmpty)
  s.begin(10)
  s.add(10.125, 11, "rueda", f)
  s.stop()
  s.add(11, 22, "rueda", f)
  #expect(s.rows.count == 1)
  #expect(s.csv.contains("\"125\",\"11\",\"rueda\",\"1\",\"-1.0\""))
  #expect(s.rows.first?.split(separator: ",").count == 11)
}

@Test func boundedRecording() {
  var s = SessionLog()
  s.begin(1)
  for _ in 0..<5010 { s.add(1, 1, "gesto", Array(repeating: "", count: 8)) }
  #expect(s.rows.count == 5000)
  #expect(!s.recording)
}

@Test func unitsForGauge() {
  #expect(ScrollSample(lines: 1, pixels: 10, continuous: true, threshold: 4)?.pixelsUsed == true)
  #expect(ScrollSample(lines: 1, pixels: 10, continuous: false, threshold: 4)?.pixelsUsed == false)
}

private let setup: Screens = [
  11: Desktop(current: 0, count: 3, ids: [1, 2, 3]),
  22: Desktop(current: 0, count: 2, ids: [4, 5]),
]

@Test func systemEventsCommands() {
  for right in [true, false] {
    let a = Arrow(right: right)
    #expect(
      a.script
        == "tell application \"System Events\" to key code \(right ? 124 : 123) using {control down}"
    )
  }
}
@Test func modifierFilter() {
  #expect(Arrow.accepts(.maskControl))
  #expect(!Arrow.accepts([]))
  for flag: CGEventFlags in [.maskCommand, .maskShift, .maskAlternate] {
    #expect(!Arrow.accepts([.maskControl, flag]))
  }
}
@Test func reversalBeforeConfirmation() {
  var b = Burst(setup)
  #expect(b.add(11, right: true) == 1)
  #expect(b.add(11, right: false) == 0)
  #expect(b.expected == setup)
  #expect(b.result(setup).contains("sin confirmar"))
}
@Test func boundedSequence() {
  var b = Burst(setup)
  #expect(b.add(11, right: false) == nil)
  #expect(b.add(11, right: true) == 1)
  #expect(b.add(11, right: true) == 2)
  #expect(b.add(11, right: true) == nil)
  #expect(b.count == 2)
  #expect(b.result(setup) == "Sin cambio detectado")
}
@Test func interleavedDisplays() {
  var b = Burst(setup)
  _ = b.add(11, right: true)
  _ = b.add(22, right: true)
  _ = b.add(11, right: false)
  #expect(b.expected[11]?.current == 0)
  #expect(b.expected[22]?.current == 1)
  #expect(b.result(b.expected).contains("Destino final verificado"))
}
@Test func unexpectedDisplayOrReorder() {
  var b = Burst(setup)
  _ = b.add(11, right: true)
  var moved = b.expected
  moved[22] = Desktop(current: 1, count: 2, ids: [4, 5])
  #expect(!b.consistent(moved))
  moved = setup
  moved[11] = Desktop(current: 1, count: 3, ids: [3, 2, 1])
  #expect(!b.consistent(moved))
  #expect(!b.consistent([:]))
}
@Test func rapidInput() {
  var w = Wheel()
  func turn(_ t: Double, _ d: Double) -> Bool? {
    w.step(display: 11, delta: d, at: t, threshold: 1, delay: 0.09, inverted: false)
  }
  #expect(turn(0, -1) == true)
  #expect(turn(0.03, -1) == nil)
  #expect(turn(0.04, 1) == false)
  #expect(turn(0.05, -1) == true)
  #expect(turn(0.15, -1) == true)
}

@Test func noUnconfirmedRoundTripSuccess() {
  var burst = Burst(setup)
  _ = burst.add(11, right: true)
  _ = burst.add(11, right: false)
  #expect(burst.result(setup).contains("sin confirmar"))
  #expect(!burst.consistent([:]))
}

@Test func csvEscapesDelimitersAndQuotes() {
  var session = SessionLog()
  session.begin(1)
  session.add(1.1, 1, "resultado", ["", "", "", "", "", "", "", "dos, \"tres\""])
  #expect(session.csv.contains("\"dos, \"\"tres\"\"\""))
}

@Test func invalidSnapshotCannotProduceAShortcut() {
  let malformed: Screens = [1: Desktop(current: 0, count: 2, ids: [10, 10])]
  #expect(MonitorPlan(display: 1, before: malformed, right: true) == nil)
}
