// Print "<x> <y> <w> <h>" in screen points for a CGWindowID.
import CoreGraphics
import Foundation

guard CommandLine.arguments.count == 2, let wid = Int(CommandLine.arguments[1]) else {
    FileHandle.standardError.write("usage: winfind <window-id>\n".data(using: .utf8)!)
    exit(2)
}
let info = CGWindowListCopyWindowInfo([.optionIncludingWindow], CGWindowID(wid)) as? [[String: Any]] ?? []
guard let b = info.first?[kCGWindowBounds as String] as? [String: Double] else { exit(1) }
print(Int(b["X"]!), Int(b["Y"]!), Int(b["Width"]!), Int(b["Height"]!))
