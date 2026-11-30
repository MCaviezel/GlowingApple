// Renders the app icon: a dark squircle showing a laptop lid from behind with a
// round emblem in its centre. The emblem is lit on the left half (with a soft
// glow) and dark on the right half – "on / off", like a moon phase.
// Everything is drawn from plain shapes; no third-party logos or symbols.
// Usage: swift scripts/make-icon.swift <output.png>
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> NSColor {
    NSColor(calibratedRed: r, green: g, blue: b, alpha: a)
}

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

// macOS icon grid: 824 px squircle centred in the 1024 canvas.
let inset: CGFloat = 100
let tile = CGRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: NSColor.black.withAlphaComponent(0.45).cgColor)
NSColor.black.setFill()
tilePath.fill()
ctx.restoreGState()

// Background: deep night blue
ctx.saveGState()
tilePath.addClip()
NSGradient(colors: [rgb(0.13, 0.14, 0.24), rgb(0.03, 0.03, 0.07)])!.draw(in: tile, angle: -90)
NSGradient(colors: [NSColor.white.withAlphaComponent(0.08), NSColor.white.withAlphaComponent(0)])!
    .draw(in: CGRect(x: tile.minX, y: tile.midY, width: tile.width, height: tile.height / 2), angle: -90)
ctx.restoreGState()

// Open laptop seen from behind: the lid is a trapezoid (narrower at the top,
// it leans away from us), the base a flat wider slab in front of it.
func roundedPolygon(_ pts: [CGPoint], radius: CGFloat) -> NSBezierPath {
    let path = NSBezierPath()
    let n = pts.count
    for i in 0..<n {
        let p0 = pts[(i + n - 1) % n], p1 = pts[i], p2 = pts[(i + 1) % n]
        func toward(_ a: CGPoint, _ b: CGPoint) -> CGPoint {
            let dx = b.x - a.x, dy = b.y - a.y, len = (dx * dx + dy * dy).squareRoot()
            return CGPoint(x: a.x + dx / len * radius, y: a.y + dy / len * radius)
        }
        let a = toward(p1, p0), b = toward(p1, p2)
        if i == 0 { path.move(to: a) } else { path.line(to: a) }
        path.curve(to: b, controlPoint1: p1, controlPoint2: p1)
    }
    path.close()
    return path
}

let lidPath = roundedPolygon([CGPoint(x: 236, y: 330), CGPoint(x: 788, y: 330),
                              CGPoint(x: 740, y: 748), CGPoint(x: 284, y: 748)], radius: 30)
let lid = lidPath.bounds
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: NSColor.black.withAlphaComponent(0.55).cgColor)
rgb(0.18, 0.19, 0.27).setFill()
lidPath.fill()
ctx.restoreGState()
ctx.saveGState()
lidPath.addClip()
NSGradient(colors: [rgb(0.25, 0.27, 0.37), rgb(0.14, 0.15, 0.22)])!.draw(in: lid, angle: -90)
ctx.restoreGState()
rgb(1, 1, 1, 0.16).setStroke()
lidPath.lineWidth = 3
lidPath.stroke()

let base = roundedPolygon([CGPoint(x: 180, y: 268), CGPoint(x: 844, y: 268),
                           CGPoint(x: 800, y: 318), CGPoint(x: 224, y: 318)], radius: 14)
ctx.saveGState()
base.addClip()
NSGradient(colors: [rgb(0.30, 0.32, 0.42), rgb(0.16, 0.17, 0.24)])!.draw(in: base.bounds, angle: -90)
ctx.restoreGState()
rgb(1, 1, 1, 0.12).setStroke()
base.lineWidth = 2
base.stroke()

// Emblem: circle, left half lit with glow, right half dark.
let r: CGFloat = 108
let c = CGPoint(x: lid.midX, y: lid.midY + 4)
let disc = NSBezierPath(ovalIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
let litHalf = NSBezierPath()
litHalf.move(to: CGPoint(x: c.x, y: c.y + r))
litHalf.appendArc(withCenter: c, radius: r, startAngle: 90, endAngle: 270)
litHalf.close()

// Soft light spill on the lid
ctx.saveGState()
lidPath.addClip()
NSGradient(colors: [rgb(0.55, 0.78, 1.0, 0.28), rgb(0.4, 0.6, 1.0, 0)])!
    .draw(fromCenter: CGPoint(x: c.x - 50, y: c.y), radius: 0,
          toCenter: CGPoint(x: c.x - 50, y: c.y), radius: 280, options: [])
ctx.restoreGState()

// Dark half (full disc underneath, the lit half covers the left side)
rgb(0.10, 0.11, 0.16).setFill()
disc.fill()
rgb(1, 1, 1, 0.20).setStroke()
disc.lineWidth = 3
disc.stroke()

// Lit half with layered glow; the glow comes from the half-disc shape itself
for (blur, alpha) in [(80.0, 0.85), (34.0, 0.9), (10.0, 1.0)] {
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: blur, color: rgb(0.55, 0.8, 1.0, alpha).cgColor)
    rgb(0.93, 0.97, 1.0).setFill()
    litHalf.fill()
    ctx.restoreGState()
}

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
