// Renders the app icon: a dark squircle with an Apple logo that is lit on the
// left half (with a soft glow) and dark on the right half – "on / off".
// Usage: swift scripts/make-icon.swift <output.png>
import AppKit

let size: CGFloat = 1024
let out = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "icon.png"

let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                           bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
let ctx = NSGraphicsContext.current!.cgContext

// macOS icon grid: 824pt squircle centred in 1024 canvas.
let inset: CGFloat = 100
let tile = CGRect(x: inset, y: inset, width: size - 2 * inset, height: size - 2 * inset)
let tilePath = NSBezierPath(roundedRect: tile, xRadius: 185, yRadius: 185)

// Drop shadow under the tile
ctx.saveGState()
ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: NSColor.black.withAlphaComponent(0.45).cgColor)
NSColor.black.setFill()
tilePath.fill()
ctx.restoreGState()

// Background gradient: deep night blue
ctx.saveGState()
tilePath.addClip()
NSGradient(colors: [NSColor(calibratedRed: 0.13, green: 0.14, blue: 0.24, alpha: 1),
                    NSColor(calibratedRed: 0.03, green: 0.03, blue: 0.07, alpha: 1)])!
    .draw(in: tile, angle: -90)

// Halo behind the lit half
let center = CGPoint(x: size / 2, y: size / 2 - 10)
NSGradient(colors: [NSColor(calibratedRed: 0.75, green: 0.88, blue: 1.0, alpha: 0.55),
                    NSColor(calibratedRed: 0.35, green: 0.55, blue: 1.0, alpha: 0.12),
                    NSColor(calibratedRed: 0.2, green: 0.3, blue: 0.8, alpha: 0.0)])!
    .draw(fromCenter: CGPoint(x: center.x - 70, y: center.y), radius: 0,
          toCenter: CGPoint(x: center.x - 70, y: center.y), radius: 420, options: [])

// Subtle top sheen
NSGradient(colors: [NSColor.white.withAlphaComponent(0.10), NSColor.white.withAlphaComponent(0.0)])!
    .draw(in: CGRect(x: tile.minX, y: tile.midY, width: tile.width, height: tile.height / 2), angle: -90)
ctx.restoreGState()

// Apple logo as a mask image
let config = NSImage.SymbolConfiguration(pointSize: 470, weight: .regular)
let symbol = NSImage(systemSymbolName: "apple.logo", accessibilityDescription: nil)!.withSymbolConfiguration(config)!
let s = symbol.size
let logoRect = CGRect(x: center.x - s.width / 2, y: center.y - s.height / 2 + 10, width: s.width, height: s.height)

func tinted(_ color: NSColor) -> NSImage {
    NSImage(size: s, flipped: false) { r in
        symbol.draw(in: r)
        color.set()
        r.fill(using: .sourceAtop)
        return true
    }
}

let splitX = logoRect.midX
let leftHalf = CGRect(x: 0, y: 0, width: splitX, height: size)
let rightHalf = CGRect(x: splitX, y: 0, width: size - splitX, height: size)

// Right half: dark, with a faint rim so it still reads as an apple
ctx.saveGState()
ctx.clip(to: rightHalf)
ctx.setShadow(offset: .zero, blur: 3, color: NSColor.white.withAlphaComponent(0.25).cgColor)
tinted(NSColor(calibratedRed: 0.16, green: 0.17, blue: 0.24, alpha: 1)).draw(in: logoRect)
ctx.restoreGState()

// Left half: lit, layered glow
ctx.saveGState()
ctx.clip(to: leftHalf)
for (blur, alpha) in [(90.0, 0.9), (40.0, 0.9), (12.0, 1.0)] {
    ctx.saveGState()
    ctx.setShadow(offset: .zero, blur: blur,
                  color: NSColor(calibratedRed: 0.55, green: 0.8, blue: 1.0, alpha: alpha).cgColor)
    tinted(NSColor(calibratedRed: 0.93, green: 0.97, blue: 1.0, alpha: 1)).draw(in: logoRect)
    ctx.restoreGState()
}
ctx.restoreGState()

// Thin split line
ctx.saveGState()
tilePath.addClip()
NSGradient(colors: [NSColor.white.withAlphaComponent(0), NSColor.white.withAlphaComponent(0.35),
                    NSColor.white.withAlphaComponent(0)])!
    .draw(in: CGRect(x: splitX - 1.5, y: logoRect.minY - 30, width: 3, height: logoRect.height + 60), angle: 90)
ctx.restoreGState()

NSGraphicsContext.restoreGraphicsState()
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
print("Wrote \(out)")
