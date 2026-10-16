// winfind <pid>: print "<window-id> <x> <y> <w> <h>" (bounds in screen points) for the first
// normal on-screen window owned by a process.  The window id is the CGWindowID, which
// screencapture -l and AeroSpace both use.
// winfind --at <x>,<y>: print the owner pid of the topmost visible window containing the point.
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
    // Any layer counts (menus, alerts and banners sit above layer 0); invisible windows do not.
    for w in info {
        guard let owner = w[kCGWindowOwnerPID as String] as? Int, (w[kCGWindowLayer as String] as? Int ?? 0) >= 0,
              (w[kCGWindowAlpha as String] as? Double ?? 1) > 0,
              let b = w[kCGWindowBounds as String] as? [String: Double], b["Width"]! > 1, b["Height"]! > 1 else { continue }
        if p[0] >= b["X"]! && p[0] < b["X"]! + b["Width"]! && p[1] >= b["Y"]! && p[1] < b["Y"]! + b["Height"]! {
            print(owner)
            exit(0)
        }
    }
    exit(1)
}
guard args.count == 2, let pid = Int(args[1]) else { usage() }
for w in info {
    guard let (owner, id, b) = normal(w), owner == pid else { continue }
    print(id, Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!))
    exit(0)
}
exit(1)
