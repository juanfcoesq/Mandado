import AppKit

// Mandado app icon: a grocery tote with a tomato, fresh greens and a check, on the app's green.
// Writes icon.png (opaque, light), icon-dark.png and icon-tinted.png for the asset catalog.
// usage: swift tools/make-app-icon.swift Mandado/Assets.xcassets/AppIcon.appiconset
let out = CommandLine.arguments[1]
let S: CGFloat = 1024

func rgb(_ h: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((h >> 16) & 255) / 255, green: CGFloat((h >> 8) & 255) / 255, blue: CGFloat(h & 255) / 255, alpha: a)
}

enum Look { case light, dark, tinted }

func leaf(_ tip: CGPoint, _ base: CGPoint, width w: CGFloat) -> NSBezierPath {
    let dx = tip.x - base.x, dy = tip.y - base.y, len = hypot(dx, dy)
    let nx = -dy / len * w, ny = dx / len * w
    let m1 = CGPoint(x: base.x + dx * 0.45 + nx, y: base.y + dy * 0.45 + ny)
    let m2 = CGPoint(x: base.x + dx * 0.45 - nx, y: base.y + dy * 0.45 - ny)
    let p = NSBezierPath(); p.move(to: base)
    p.curve(to: tip, controlPoint1: m1, controlPoint2: CGPoint(x: tip.x - dx * 0.2 + nx * 0.4, y: tip.y - dy * 0.2 + ny * 0.4))
    p.curve(to: base, controlPoint1: CGPoint(x: tip.x - dx * 0.2 - nx * 0.4, y: tip.y - dy * 0.2 - ny * 0.4), controlPoint2: m2)
    p.close(); return p
}

func draw(_ look: Look) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(S), pixelsHigh: Int(S), bitsPerSample: 8, samplesPerPixel: 4,
                               hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let full = NSRect(x: 0, y: 0, width: S, height: S)

    // Background
    switch look {
    case .light:
        NSGradient(colors: [rgb(0x3DDC68), rgb(0x1F8A3C), rgb(0x16692D)], atLocations: [0, 0.6, 1], colorSpace: .sRGB)!.draw(in: full, angle: -65)
        NSGradient(colors: [rgb(0xFFFFFF, 0.22), rgb(0xFFFFFF, 0)])!.draw(in: NSRect(x: 0, y: S * 0.55, width: S, height: S * 0.45), angle: -90)
    case .dark:
        NSGradient(colors: [rgb(0x1C1C1E), rgb(0x0B0B0C)])!.draw(in: full, angle: -90)
    case .tinted:
        NSColor.black.setFill(); full.fill()
    }

    let paper: NSColor = look == .tinted ? rgb(0xE6E6E6) : look == .dark ? rgb(0x2C2C2E) : rgb(0xFFF8EC)
    let paperShade: NSColor = look == .tinted ? rgb(0xBDBDBD) : look == .dark ? rgb(0x232325) : rgb(0xF1E4CC)
    let green: NSColor = look == .tinted ? rgb(0xFFFFFF) : rgb(0x34C759)
    let greenDeep: NSColor = look == .tinted ? rgb(0xCFCFCF) : rgb(0x1F8A3C)
    let check: NSColor = look == .tinted ? rgb(0x8A8A8A) : look == .dark ? rgb(0x30D158) : rgb(0x1F8A3C)

    // Tote handle (behind everything in the bag)
    let handle = NSBezierPath()
    handle.move(to: CGPoint(x: 380, y: 560))
    handle.curve(to: CGPoint(x: 644, y: 560), controlPoint1: CGPoint(x: 380, y: 840), controlPoint2: CGPoint(x: 644, y: 840))
    handle.lineWidth = 42; handle.lineCapStyle = .round
    paperShade.setStroke(); handle.stroke()

    // Produce peeking out: a tomato and fresh greens
    let tomato: NSColor = look == .tinted ? rgb(0xB0B0B0) : rgb(0xFF5E3A)
    tomato.setFill(); NSBezierPath(ovalIn: NSRect(x: 296, y: 520, width: 190, height: 180)).fill()
    if look != .tinted { rgb(0xFFFFFF, 0.35).setFill(); NSBezierPath(ovalIn: NSRect(x: 336, y: 630, width: 50, height: 30)).fill() }
    greenDeep.setFill(); leaf(CGPoint(x: 410, y: 735), CGPoint(x: 385, y: 690), width: 16).fill()
    let leaves: [(CGPoint, CGPoint, CGFloat, NSColor)] = [
        (CGPoint(x: 600, y: 900), CGPoint(x: 560, y: 580), 62, green),
        (CGPoint(x: 740, y: 830), CGPoint(x: 600, y: 580), 54, greenDeep),
    ]
    for (tip, base, w, c) in leaves {
        c.setFill(); leaf(tip, base, width: w).fill()
        let rib = NSBezierPath(); rib.move(to: base); rib.line(to: CGPoint(x: base.x + (tip.x - base.x) * 0.8, y: base.y + (tip.y - base.y) * 0.8))
        rib.lineWidth = 10; rib.lineCapStyle = .round
        (look == .tinted ? rgb(0x9A9A9A) : rgb(0x0F5A22, 0.45)).setStroke(); rib.stroke()
    }

    // Tote body with a soft shadow
    let body = NSBezierPath(roundedRect: NSRect(x: 252, y: 150, width: 520, height: 470), xRadius: 72, yRadius: 72)
    if look != .tinted {
        let sh = NSShadow(); sh.shadowColor = rgb(0x000000, look == .dark ? 0.6 : 0.25); sh.shadowBlurRadius = 44; sh.shadowOffset = NSSize(width: 0, height: -20)
        NSGraphicsContext.saveGraphicsState(); sh.set(); paper.setFill(); body.fill(); NSGraphicsContext.restoreGraphicsState()
    }
    paper.setFill(); body.fill()
    // Top hem of the tote
    NSGraphicsContext.saveGraphicsState(); body.addClip()
    paperShade.setFill(); NSRect(x: 252, y: 560, width: 520, height: 60).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Check mark on the bag
    let ck = NSBezierPath()
    ck.move(to: CGPoint(x: 412, y: 380)); ck.line(to: CGPoint(x: 490, y: 302)); ck.line(to: CGPoint(x: 632, y: 462))
    ck.lineWidth = 64; ck.lineCapStyle = .round; ck.lineJoinStyle = .round
    check.setStroke(); ck.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

for (look, name) in [(Look.light, "icon.png"), (.dark, "icon-dark.png"), (.tinted, "icon-tinted.png")] {
    var rep = draw(look)
    if look == .light { // App Store icons must be opaque: flatten to RGB without alpha
        let ctx = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
        ctx.draw(rep.cgImage!, in: CGRect(x: 0, y: 0, width: 1024, height: 1024))
        rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
    }
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/" + name))
}
