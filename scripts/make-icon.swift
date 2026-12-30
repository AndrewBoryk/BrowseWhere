// Draws the app icon: a chain link with one half picked out in amber.
// Usage: swift scripts/make-icon.swift <output.iconset>
import AppKit

let output = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)

let navy = NSColor(srgbRed: 0.05, green: 0.27, blue: 0.42, alpha: 1)
let teal = NSColor(srgbRed: 0.10, green: 0.62, blue: 0.60, alpha: 1)
let amber = NSColor(srgbRed: 1, green: 0.76, blue: 0.25, alpha: 1)

func box(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, radius: CGFloat) -> NSBezierPath {
    NSBezierPath(roundedRect: NSRect(x: x, y: y, width: width, height: height), xRadius: radius, yRadius: radius)
}

/// Two chain links, each passing over the other once.
func drawChain(center: NSPoint, scale: CGFloat) {
    let context = NSGraphicsContext.current!.cgContext
    context.saveGState()
    context.translateBy(x: center.x, y: center.y)
    context.rotate(by: .pi / 4)
    context.scaleBy(x: scale, y: scale)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    let left = box(-250, -80, 310, 160, radius: 80)
    let right = box(-60, -80, 310, 160, radius: 80)
    let top = NSRect(x: -400, y: 0, width: 800, height: 300)
    let bottom = NSRect(x: -400, y: -300, width: 800, height: 300)
    for (half, under, underColor, over, overColor) in [
        (top, right, amber, left, NSColor.white), (bottom, left, NSColor.white, right, amber),
    ] {
        context.saveGState()
        // A hard edge, so no seam shows where the halves meet.
        context.setShouldAntialias(false)
        context.clip(to: half)
        context.setShouldAntialias(true)
        underColor.set()
        under.lineWidth = 60
        under.stroke()
        // Cut a gap around the link that passes over.
        context.setBlendMode(.destinationOut)
        over.lineWidth = 100
        over.stroke()
        context.setBlendMode(.normal)
        overColor.set()
        over.lineWidth = 60
        over.stroke()
        context.restoreGState()
    }
    context.endTransparencyLayer()
    context.restoreGState()
}

func draw() {
    NSGradient(starting: teal, ending: navy)!.draw(in: box(100, 100, 824, 824, radius: 185), angle: -90)
    drawChain(center: NSPoint(x: 512, y: 512), scale: 1.18)
}

for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let pixels = points * scale
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        let transform = NSAffineTransform()
        transform.scale(by: CGFloat(pixels) / 1024)
        transform.concat()
        draw()
        let name = "icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"
        try bitmap.representation(using: .png, properties: [:])!.write(to: output.appendingPathComponent(name))
    }
}
