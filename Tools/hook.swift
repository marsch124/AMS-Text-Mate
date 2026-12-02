// A small tool for checks and pictures.
//   hook <name> [text]     sends the app a note, e.g. `hook demo.stage "day|€79|0"` or `hook settings buttons`
//   hook --windows <pid>   lists that copy's windows: id, layer, x, y, width, height (top-left origin)
import Foundation
import CoreGraphics
let a = CommandLine.arguments
if a.count > 2, a[1] == "--windows", let pid = Int(a[2]) {
    let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    for w in list where (w[kCGWindowOwnerPID as String] as? Int) == pid {
        let b = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
        func n(_ k: String) -> Int { Int((b[k] as? Double) ?? Double((b[k] as? Int) ?? 0)) }
        print(w[kCGWindowNumber as String] ?? 0, w[kCGWindowLayer as String] ?? 0, n("X"), n("Y"), n("Width"), n("Height"))
    }
} else if a.count > 1 {
    DistributedNotificationCenter.default().postNotificationName(.init("com.schabbauer.AMSTextMate." + a[1]),
        object: a.count > 2 ? a[2] : nil, userInfo: nil, deliverImmediately: true)
    Thread.sleep(forTimeInterval: 0.2)
}
