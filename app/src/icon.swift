import AppKit
let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
let rect = NSRect(x: 100, y: 100, width: 824, height: 824)
let path = NSBezierPath(roundedRect: rect, xRadius: 185, yRadius: 185)
ctx.saveGState()
let sh = NSShadow(); sh.shadowColor = NSColor.black.withAlphaComponent(0.45); sh.shadowBlurRadius = 30; sh.shadowOffset = NSSize(width: 0, height: -12); sh.set()
NSColor.black.setFill(); path.fill()
ctx.restoreGState()
path.addClip()
NSGradient(colors: [NSColor(red: 0.08, green: 0.05, blue: 0.20, alpha: 1), NSColor(red: 0.02, green: 0.02, blue: 0.06, alpha: 1)])!.draw(in: rect, angle: -90)
// glow
NSGradient(colors: [NSColor(red: 0.55, green: 0.35, blue: 1, alpha: 0.55), NSColor(red: 0.15, green: 0.75, blue: 1, alpha: 0.0)])!.draw(in: NSBezierPath(ovalIn: NSRect(x: 160, y: 160, width: 704, height: 704)), relativeCenterPosition: .zero)
// waveform bars
let heights: [CGFloat] = [0.22, 0.42, 0.66, 0.9, 0.62, 0.38, 0.75, 0.5, 0.28]
let barW: CGFloat = 46, gap: CGFloat = 28
let total = CGFloat(heights.count) * barW + CGFloat(heights.count - 1) * gap
var x = (S - total) / 2
let grad = NSGradient(colors: [NSColor(red: 0.62, green: 0.42, blue: 1, alpha: 1), NSColor(red: 0.2, green: 0.82, blue: 1, alpha: 1)])!
for h in heights {
    let bh = 520 * h
    let r = NSRect(x: x, y: (S - bh) / 2, width: barW, height: bh)
    grad.draw(in: NSBezierPath(roundedRect: r, xRadius: barW / 2, yRadius: barW / 2), angle: 90)
    x += barW + gap
}
// glass highlight
NSGradient(colors: [NSColor.white.withAlphaComponent(0.16), NSColor.white.withAlphaComponent(0.0)])!.draw(in: NSRect(x: 100, y: 512, width: 824, height: 412), angle: -90)
NSColor.white.withAlphaComponent(0.18).setStroke(); path.lineWidth = 6; path.stroke()
img.unlockFocus()
let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
