import AppKit

struct Wheel {
  private var last: [UInt32: (time: Double, right: Bool)] = [:]
  private var previous: UInt32?
  private var time = 0.0
  private var sum = 0.0

  mutating func resetGesture() { previous = nil }

  mutating func step(
    display: UInt32, delta: Double, at now: Double,
    threshold: Double, delay: Double, inverted: Bool
  ) -> Bool? {
    if previous != display || now - time > 0.25 || delta * sum < 0 { sum = 0 }
    previous = display
    time = now
    let right = (delta < 0) != inverted
    if let fired = last[display], fired.right == right, now - fired.time < delay { return nil }
    sum += delta
    guard abs(sum) >= threshold else { return nil }
    last[display] = (now, right)
    sum = 0
    return right
  }
}

struct Desktop: Equatable {
  let current: Int
  let count: Int
  let ids: [UInt64]

  init(current: Int, count: Int, ids: [UInt64] = []) {
    self.current = current
    self.count = count
    self.ids = ids
  }

  func allows(right: Bool) -> Bool {
    (0..<count).contains(current + (right ? 1 : -1))
  }

  static func read(_ display: CGDirectDisplayID) -> Desktop? {
    // Read-only WindowServer snapshot. Resolve dynamically for OS compatibility.
    typealias Connection = @convention(c) () -> Int32
    typealias Snapshot = @convention(c) (Int32) -> Unmanaged<CFArray>?
    guard let handle = dlopen(nil, RTLD_LAZY) else { return nil }
    defer { dlclose(handle) }
    guard let c = dlsym(handle, "CGSMainConnectionID"),
      let s = dlsym(handle, "CGSCopyManagedDisplaySpaces"),
      let uuid = CGDisplayCreateUUIDFromDisplayID(display)?.takeRetainedValue(),
      let monitors = unsafeBitCast(s, to: Snapshot.self)(unsafeBitCast(c, to: Connection.self)())?
        .takeRetainedValue() as? [[String: Any]]
    else { return nil }
    let name = CFUUIDCreateString(nil, uuid) as String
    guard
      let monitor = monitors.first(where: {
        let id = $0["Display Identifier"] as? String
        return id == name || (id == "Main" && display == CGMainDisplayID())
      }), let active = monitor["Current Space"] as? [String: Any],
      let id = active["ManagedSpaceID"] as? NSNumber,
      let spaces = monitor["Spaces"] as? [[String: Any]],
      let index = spaces.firstIndex(where: { $0["ManagedSpaceID"] as? NSNumber == id })
    else { return nil }
    let ids = spaces.compactMap { ($0["ManagedSpaceID"] as? NSNumber)?.uint64Value }
    guard ids.count == spaces.count else { return nil }
    return Desktop(current: index, count: spaces.count, ids: ids)
  }
}

func screenAt(_ point: CGPoint) -> CGDirectDisplayID? {
  var id: CGDirectDisplayID = 0
  var count: UInt32 = 0
  guard CGGetDisplaysWithPoint(point, 1, &id, &count) == .success, count == 1 else { return nil }
  return id
}
