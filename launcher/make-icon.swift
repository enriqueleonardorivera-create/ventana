// Draws the default Ventana icon (an open window over a landscape) as a 1024 px PNG.
// Usage: swift make-icon.swift output.png
import AppKit

let size = 1024
let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8,
                           samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                           colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
func color(_ r: Int, _ g: Int, _ b: Int) -> NSColor {
    NSColor(deviceRed: CGFloat(r) / 255, green: CGFloat(g) / 255, blue: CGFloat(b) / 255, alpha: 1)
}

let tile = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
NSGradient(starting: color(255, 183, 94), ending: color(237, 96, 88))!.draw(in: tile, angle: -60)

// The view: sky, sun and two hills, clipped to the window opening.
let opening = NSBezierPath(roundedRect: NSRect(x: 262, y: 262, width: 500, height: 500), xRadius: 40, yRadius: 40)
NSGraphicsContext.saveGraphicsState()
opening.addClip()
NSGradient(starting: color(34, 60, 122), ending: color(120, 190, 226))!.draw(in: NSRect(x: 262, y: 262, width: 500, height: 500), angle: -90)
color(255, 226, 150).setFill()
NSBezierPath(ovalIn: NSRect(x: 560, y: 560, width: 120, height: 120)).fill()
color(38, 110, 108).setFill()
NSBezierPath(ovalIn: NSRect(x: 420, y: 60, width: 560, height: 400)).fill()
color(24, 78, 88).setFill()
NSBezierPath(ovalIn: NSRect(x: 80, y: 20, width: 560, height: 370)).fill()
NSGraphicsContext.restoreGraphicsState()

// The frame, with a single vertical bar and a sill.
NSColor.white.setStroke()
opening.lineWidth = 40
opening.stroke()
NSColor.white.setFill()
NSRect(x: 498, y: 262, width: 28, height: 500).fill()
NSBezierPath(roundedRect: NSRect(x: 208, y: 218, width: 608, height: 52), xRadius: 26, yRadius: 26).fill()

try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
