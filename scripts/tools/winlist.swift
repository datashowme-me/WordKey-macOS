import Foundation
import CoreGraphics

// 列出指定进程名的屏幕窗口 id / 尺寸
let target = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Fountype"
let list = (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]) ?? []
for w in list {
    guard let owner = w[kCGWindowOwnerName as String] as? String, owner == target else { continue }
    let num = w[kCGWindowNumber as String] as? Int ?? 0
    let layer = w[kCGWindowLayer as String] as? Int ?? 0
    let bounds = w[kCGWindowBounds as String] as? [String: Any] ?? [:]
    let width = bounds["Width"] as? Double ?? 0
    let height = bounds["Height"] as? Double ?? 0
    let x = bounds["X"] as? Double ?? 0
    let y = bounds["Y"] as? Double ?? 0
    let title = w[kCGWindowName as String] as? String ?? ""
    print("\(num)\t\(Int(width))x\(Int(height))\t\(Int(x)),\(Int(y))\tlayer=\(layer)\t\(title)")
}
