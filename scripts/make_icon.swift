import Foundation
import AppKit

let args = CommandLine.arguments
guard args.count >= 3 else {
    fputs("Usage: swift make_icon.swift <source.jpg> <output.icns>\n", stderr)
    exit(1)
}

let srcURL = URL(fileURLWithPath: args[1])
let outICNS = URL(fileURLWithPath: args[2])

guard let srcImage = NSImage(contentsOf: srcURL),
      let cgImage = srcImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    fputs("Failed to load source image at \(srcURL.path)\n", stderr)
    exit(1)
}

// Tight crop of inner emerald keycap square (zero white edge bleed)
let srcW = CGFloat(cgImage.width)
let margin = floor(srcW * 0.220)
let cropRect = CGRect(x: margin, y: margin, width: srcW - margin * 2, height: srcW - margin * 2)
guard let cropped = cgImage.cropping(to: cropRect) else {
    fputs("Failed to crop icon image\n", stderr)
    exit(1)
}

func renderPNG(size: Int) -> Data {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    guard let ctx = NSGraphicsContext.current?.cgContext else { exit(1) }

    ctx.clear(CGRect(x: 0, y: 0, width: size, height: size))

    let pad = CGFloat(size) * 0.095
    let inner = CGFloat(size) - pad * 2
    let rect = CGRect(x: pad, y: pad, width: inner, height: inner)
    let radius = inner * 0.225

    // Subtle macOS Dock drop shadow
    ctx.saveGState()
    ctx.setShadow(
        offset: CGSize(width: 0, height: -CGFloat(size) * 0.018),
        blur: CGFloat(size) * 0.032,
        color: NSColor.black.withAlphaComponent(0.28).cgColor
    )
    let bgPath = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.addPath(bgPath)
    ctx.setFillColor(NSColor(red: 0.03, green: 0.35, blue: 0.25, alpha: 1.0).cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    // Clipped emerald keycap artwork
    ctx.saveGState()
    let clipPath = CGPath(roundedRect: rect, cornerWidth: radius, cornerHeight: radius, transform: nil)
    ctx.addPath(clipPath)
    ctx.clip()
    ctx.interpolationQuality = .high
    ctx.draw(cropped, in: rect)
    ctx.restoreGState()

    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fputs("Failed to encode PNG for size \(size)\n", stderr)
        exit(1)
    }
    return png
}

var renderedBySize: [Int: Data] = [:]
for sz in [16, 32, 64, 128, 256, 512, 1024] {
    renderedBySize[sz] = renderPNG(size: sz)
}

let chunks: [(fourCC: String, size: Int)] = [
    ("icp4", 16),
    ("icp5", 32),
    ("icp6", 64),
    ("ic07", 128),
    ("ic08", 256),
    ("ic09", 512),
    ("ic10", 1024),
    ("ic11", 32),
    ("ic12", 64),
    ("ic13", 256),
    ("ic14", 512),
]

var body = Data()
for item in chunks {
    guard let png = renderedBySize[item.size] else { continue }
    body.append(contentsOf: item.fourCC.utf8)
    var chunkLen = UInt32(8 + png.count).bigEndian
    body.append(Data(bytes: &chunkLen, count: 4))
    body.append(png)
}

var icns = Data()
icns.append(contentsOf: "icns".utf8)
var totalLen = UInt32(8 + body.count).bigEndian
icns.append(Data(bytes: &totalLen, count: 4))
icns.append(body)

try FileManager.default.createDirectory(at: outICNS.deletingLastPathComponent(), withIntermediateDirectories: true)
try icns.write(to: outICNS, options: .atomic)
print("Generated valid Apple ICNS at \(outICNS.path) (\(icns.count) bytes)")
