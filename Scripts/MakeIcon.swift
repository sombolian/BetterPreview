// BetterPreview · Run from the repository root with swift Scripts/MakeIcon.swift Assets/AppIcon.png
import AppKit

let canvas = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 1024, pixelsHigh: 1024, bitsPerSample: 8,
                             samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                             bytesPerRow: 0, bitsPerPixel: 0)!
let graphics = NSGraphicsContext(bitmapImageRep: canvas)!
NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = graphics
let context = graphics.cgContext

func rgb(_ hex: Int, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255,
            blue: CGFloat(hex & 255) / 255, alpha: alpha)
}

func glow(_ center: CGPoint, _ radius: CGFloat, _ color: NSColor) {
    NSGradient(colors: [color, color.withAlphaComponent(0)])!
        .draw(fromCenter: center, radius: 0, toCenter: center, radius: radius, options: [])
}

func edge(_ path: NSBezierPath, width: CGFloat, color: NSColor) {
    path.lineWidth = width
    path.lineJoinStyle = .round
    path.lineCapStyle = .round
    color.setStroke()
    path.stroke()
}

func lifted(_ draw: () -> Void) {
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -12), blur: 30, color: rgb(0x10093A, 0.32).cgColor)
    context.beginTransparencyLayer(auxiliaryInfo: nil)
    draw()
    context.endTransparencyLayer()
    context.restoreGState()
}

// Keep the same grid, corner radius and night-to-day lighting as LidAwake.
func tile(_ colors: [Int], light: Int) {
    let square = CGRect(x: 100, y: 100, width: 824, height: 824)
    let outline = NSBezierPath(roundedRect: square, xRadius: 185, yRadius: 185)
    context.saveGState()
    context.setShadow(offset: CGSize(width: 0, height: -11), blur: 20, color: rgb(0x08112D, 0.26).cgColor)
    rgb(colors[0]).setFill()
    outline.fill()
    context.restoreGState()
    outline.addClip()
    NSGradient(colors: colors.map { rgb($0) })!.draw(in: outline, angle: 270)
    glow(CGPoint(x: 160, y: 210), 580, rgb(light, 0.43))
    glow(CGPoint(x: 800, y: 785), 640, rgb(0xA3AFFF, 0.14))
    edge(outline, width: 7, color: rgb(0xFFFFFF, 0.12))
}

tile([0x410D2F, 0x8F1742, 0xD9365A, 0xFF7A71], light: 0xFF995E)

// A single lifted preview and a row of Dock tiles.
lifted {
    // Tuck the bottom-right corner under the pointer so the preview rim
    // never peeks through the small notches at Dock sizes.
    context.saveGState()
    let visible = NSBezierPath(rect: CGRect(x: 210, y: 356, width: 425, height: 434))
    visible.append(NSBezierPath(rect: CGRect(x: 635, y: 500, width: 165, height: 290)))
    visible.addClip()
    let preview = NSBezierPath(roundedRect: CGRect(x: 244, y: 409, width: 500, height: 334),
                               xRadius: 55, yRadius: 55)
    NSGradient(colors: [rgb(0xFFB6C9, 0.42), rgb(0xFFB4B9, 0.32)])!.draw(in: preview, angle: 270)
    edge(preview, width: 42, color: .white)
    context.restoreGState()
    NSColor.white.setFill()
    for i in 0..<3 {
        NSBezierPath(ovalIn: CGRect(x: 290 + i * 44, y: 666, width: 27, height: 27)).fill()
    }
    for i in 0..<3 {
        let icon = CGRect(x: 252 + i * 126, y: 256, width: 87, height: 87)
        NSBezierPath(roundedRect: icon, xRadius: 24, yRadius: 24).fill()
    }
}

// Draw the cursor independently so its shadow falls on the glass.
glow(CGPoint(x: 658, y: 472), 219, rgb(0xFFE98F, 0.32))
lifted {
    let arrow = NSBezierPath()
    arrow.move(to: CGPoint(x: 556, y: 584))
    arrow.line(to: CGPoint(x: 805, y: 494))
    arrow.line(to: CGPoint(x: 718, y: 457))
    arrow.line(to: CGPoint(x: 813, y: 362))
    arrow.line(to: CGPoint(x: 773, y: 322))
    arrow.line(to: CGPoint(x: 678, y: 417))
    arrow.line(to: CGPoint(x: 641, y: 330))
    arrow.close()
    edge(arrow, width: 22, color: rgb(0xFFDC55))
    rgb(0xFFDC55).setFill()
    arrow.fill()
}

NSGraphicsContext.restoreGraphicsState()
let output = CommandLine.arguments.dropFirst().first ?? "Assets/AppIcon.png"
try canvas.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: output), options: .atomic)
