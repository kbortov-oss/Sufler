import AppKit
// App icon: two voice waves on a dark tile. swift tests/icon.swift icon.png, then iconutil.
let n: CGFloat = 1024, img = NSImage(size: .init(width: n, height: n), flipped: false) { _ in
    let box = NSBezierPath(roundedRect: .init(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186); box.addClip()
    NSGradient(colors: [NSColor(red: 0.23, green: 0.17, blue: 0.11, alpha: 1), NSColor(red: 0.075, green: 0.062, blue: 0.058, alpha: 1)])!.draw(in: box, angle: -70)
    let up: [CGFloat] = [90, 190, 300, 210, 120, 60, 40], down: [CGFloat] = [36, 50, 60, 120, 220, 150, 80]
    for i in 0..<7 {
        let x = 236 + CGFloat(i) * 84
        NSColor(red: 1, green: 0.77, blue: 0.36, alpha: 1).setFill(); NSBezierPath(roundedRect: .init(x: x, y: 524, width: 48, height: up[i]), xRadius: 24, yRadius: 24).fill()
        NSColor(red: 0.62, green: 0.80, blue: 0.78, alpha: 1).setFill(); NSBezierPath(roundedRect: .init(x: x, y: 500 - down[i], width: 48, height: down[i]), xRadius: 24, yRadius: 24).fill()
    }
    return true
}
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep); img.draw(in: .init(x: 0, y: 0, width: n, height: n)); NSGraphicsContext.current!.flushGraphics()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
