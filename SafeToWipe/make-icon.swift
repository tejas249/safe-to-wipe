// Draws AppIcon.icns, or one PNG with: swift make-icon.swift out.png
import AppKit
import SwiftUI

/// The logo tick on a 100-unit grid, y down. It leaves through the top right corner.
let tick: [(CGFloat, CGFloat)] = [(39, 49.69), (27.66, 38.34), (16.34, 49.66), (39, 72.31), (120, -8.69), (97.38, -8.69)]

func draw(_ px: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let t = NSAffineTransform(); t.scale(by: CGFloat(px) / 1024); t.concat()
    // Apple's continuous corner curve, with the soft shadow Mac icons have.
    let tile = NSBezierPath(cgPath: RoundedRectangle(cornerRadius: 185, style: .continuous).path(in: CGRect(x: 100, y: 100, width: 824, height: 824)).cgPath)
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow(); shadow.shadowColor = NSColor(white: 0, alpha: 0.3)
    shadow.shadowOffset = NSSize(width: 0, height: -10 * CGFloat(px) / 1024); shadow.shadowBlurRadius = 20 * CGFloat(px) / 1024
    shadow.set(); NSColor.white.setFill(); tile.fill()
    NSGraphicsContext.restoreGraphicsState()
    let path = NSBezierPath()
    for (i, p) in tick.enumerated() {
        let q = NSPoint(x: 100 + p.0 * 8.24, y: 924 - p.1 * 8.24)
        i == 0 ? path.move(to: q) : path.line(to: q)
    }
    path.close()
    // The tile is already white: paint black everywhere except the tick.
    let around = NSBezierPath(rect: NSRect(x: 0, y: 0, width: 1124, height: 1124))
    around.append(path); around.windingRule = .evenOdd; around.addClip()
    NSGradient(starting: NSColor(srgbRed: 0.05, green: 0.05, blue: 0.05, alpha: 1), ending: NSColor(srgbRed: 0.17, green: 0.17, blue: 0.17, alpha: 1))!.draw(in: tile, angle: 90)
    // Glass: light falling from above and a bright rim.
    tile.addClip()
    NSGradient(colors: [NSColor(white: 1, alpha: 0), NSColor(white: 1, alpha: 0.13)])!.draw(in: NSRect(x: 100, y: 512, width: 824, height: 412), angle: 90)
    NSColor(white: 1, alpha: 0.28).setStroke(); tile.lineWidth = 9; tile.stroke()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

if CommandLine.arguments.count > 1 {
    try draw(1024).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
    exit(0)
}
let set = FileManager.default.temporaryDirectory.appendingPathComponent("AppIcon-\(ProcessInfo.processInfo.processIdentifier).iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for size in [16, 32, 128, 256, 512] {
    try draw(size).write(to: set.appendingPathComponent("icon_\(size)x\(size).png"))
    try draw(size * 2).write(to: set.appendingPathComponent("icon_\(size)x\(size)@2x.png"))
}
let p = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"), arguments: ["-c", "icns", set.path, "-o", "AppIcon.icns"])
p.waitUntilExit()
try FileManager.default.removeItem(at: set)
exit(p.terminationStatus)
