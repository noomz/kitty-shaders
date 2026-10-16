// winfind <pid>: print "<window-id> <x> <y> <w> <h>" (bounds in screen points) for the first
// normal on-screen window owned by a process.  The window id is the CGWindowID, which
// screencapture -l and AeroSpace both use.
// winfind --at <x>,<y>: print the pid of the app that would receive a click at the point.
import ApplicationServices
import CoreGraphics
import Foundation

func usage() -> Never {
    FileHandle.standardError.write("usage: winfind <pid> | winfind --at <x>,<y>\n".data(using: .utf8)!)
    exit(2)
}
// Front to back, so the first match is the topmost window.
let info = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
func normal(_ w: [String: Any]) -> (Int, Int, [String: Double])? {
    guard w[kCGWindowLayer as String] as? Int == 0, let owner = w[kCGWindowOwnerPID as String] as? Int,
          let id = w[kCGWindowNumber as String] as? Int,
          let b = w[kCGWindowBounds as String] as? [String: Double] else { return nil }
    return (owner, id, b)
}
let args = CommandLine.arguments
if args.count == 3, args[1] == "--at" {
    let p = args[2].split(separator: ",").compactMap { Double($0) }
    guard p.count == 2 else { usage() }
    // Ask Accessibility, which hit-tests like event routing: CGWindowList cannot tell click-through
    // overlays (screencaptureui keeps a full-screen one) from windows that take the click.
    guard AXIsProcessTrusted() else {
        FileHandle.standardError.write("winfind: not trusted for Accessibility\n".data(using: .utf8)!)
        exit(3)
    }
    var el: AXUIElement?
    var pid: pid_t = 0
    guard AXUIElementCopyElementAtPosition(AXUIElementCreateSystemWide(), Float(p[0]), Float(p[1]), &el) == .success,
          let el, AXUIElementGetPid(el, &pid) == .success else { exit(1) }
    print(pid)
    exit(0)
}
guard args.count == 2, let pid = Int(args[1]) else { usage() }
for w in info {
    guard let (owner, id, b) = normal(w), owner == pid else { continue }
    print(id, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!))
    exit(0)
}
exit(1)
