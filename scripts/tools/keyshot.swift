import Foundation
import CoreGraphics

// 向指定进程发送按键（keyCode + modifiers）— 需要辅助功能权限
// 用法: keyshot <pid> <keycode> [cmd] [shift] [option]
let args = CommandLine.arguments
guard args.count >= 3, let pid = Int32(args[1]), let keyCode = UInt16(args[2]) else {
    print("usage: keyshot <pid> <keycode> [cmd|shift|option|ctrl ...]")
    exit(2)
}
var flags: CGEventFlags = []
for m in args.dropFirst(3) {
    switch m {
    case "cmd": flags.insert(.maskCommand)
    case "shift": flags.insert(.maskShift)
    case "option": flags.insert(.maskAlternate)
    case "ctrl": flags.insert(.maskControl)
    default: break
    }
}
let src = CGEventSource(stateID: .hidSystemState)
guard let down = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: true),
      let up = CGEvent(keyboardEventSource: src, virtualKey: keyCode, keyDown: false) else {
    exit(3)
}
down.flags = flags
up.flags = flags
down.postToPid(pid)
usleep(50_000)
up.postToPid(pid)
print("sent key \(keyCode) flags=\(flags.rawValue) to pid \(pid)")
