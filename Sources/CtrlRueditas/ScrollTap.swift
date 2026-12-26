import AppKit

func isNaturalScrollEnabled() -> Bool {
  if let v = CFPreferencesCopyAppValue(
    "com.apple.swipescrolldirection" as CFString, kCFPreferencesAnyApplication) as? Bool
  {
    return v
  }
  if let v = CFPreferencesCopyAppValue(
    "com.apple.swipescrolldirection" as CFString, kCFPreferencesAnyApplication) as? Int
  {
    return v != 0
  }
  if let v = CFPreferencesCopyAppValue(
    "com.apple.swipescrolldirection" as CFString, kCFPreferencesAnyApplication) as? NSNumber
  {
    return v.boolValue
  }
  return true
}

func adjustedDelta(_ raw: Double, natural: Bool) -> Double { natural ? -raw : raw }

func isZoomScrollEnabled() -> Bool {
  let domain = "com.apple.universalaccess" as CFString
  let key = "closeViewScrollWheelToggle" as CFString
  if let v = CFPreferencesCopyAppValue(key, domain) as? Bool { return v }
  if let v = CFPreferencesCopyAppValue(key, domain) as? Int { return v != 0 }
  if let v = CFPreferencesCopyAppValue(key, domain) as? NSNumber { return v.boolValue }
  return false
}

// Installed and accessed on the main run loop.

nonisolated(unsafe) var wheel = Wheel()
nonisolated(unsafe) var isEnabled = true
nonisolated(unsafe) var eventTap: CFMachPort?
nonisolated(unsafe) var runLoopSource: CFRunLoopSource?

// MARK: - Event tap callback

func eventTapCallback(
  proxy: CGEventTapProxy, type: CGEventType, event: CGEvent, refcon: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
  if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
    if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
    return Unmanaged.passUnretained(event)
  }
  guard type == .scrollWheel else { return Unmanaged.passUnretained(event) }
  guard isEnabled else { return Unmanaged.passUnretained(event) }
  guard Arrow.accepts(event.flags) else {
    wheel.resetGesture()
    return Unmanaged.passUnretained(event)
  }
  if event.getIntegerValueField(.scrollWheelEventMomentumPhase) != 0 { return nil }
  let continuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
  let point = event.location
  guard
    let sample = ScrollSample(
      lines: event.getDoubleValueField(.scrollWheelEventDeltaAxis1),
      pixels: event.getDoubleValueField(.scrollWheelEventPointDeltaAxis1),
      continuous: continuous, threshold: Settings.shared.threshold),
    let display = screenAt(point)
  else {

    return Unmanaged.passUnretained(event)
  }
  let delta = adjustedDelta(sample.delta, natural: isNaturalScrollEnabled())
  let settings = Settings.shared
  let time = ProcessInfo.processInfo.systemUptime
  let decision = wheel.step(
    display: display, delta: delta, at: time,
    threshold: sample.limit, delay: settings.interval, inverted: settings.inverted)
  DispatchQueue.main.async {
    guard isEnabled else { return }
    Diagnostics.shared.input(
      display, time: time, delta: delta, pixels: sample.pixelsUsed, limit: sample.limit,
      decision: decision)
    if let right = decision {
      MonitorSwitch.shared.start(display: display, right: right, time: time)
    }
  }
  return nil
}

// MARK: - Tap lifecycle

func createEventTap() -> Bool {
  if let old = eventTap {
    CGEvent.tapEnable(tap: old, enable: false)
    if let src = runLoopSource { CFRunLoopRemoveSource(CFRunLoopGetCurrent(), src, .commonModes) }
    eventTap = nil
    runLoopSource = nil
  }
  let mask = CGEventMask(1 << CGEventType.scrollWheel.rawValue)
  guard
    let tap = CGEvent.tapCreate(
      tap: .cgSessionEventTap,
      place: .headInsertEventTap,
      options: .defaultTap,
      eventsOfInterest: mask,
      callback: eventTapCallback,
      userInfo: nil
    )
  else {
    return false
  }
  eventTap = tap
  let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
  runLoopSource = src
  CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
  CGEvent.tapEnable(tap: tap, enable: true)
  return true
}
