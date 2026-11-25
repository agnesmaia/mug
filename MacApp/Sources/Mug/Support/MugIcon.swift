import AppKit

/// Desenha o ícone da caneca para a barra de menus (18×18, template).
/// Cacheado por (nível, vapor) para não redesenhar à toa.
@MainActor
enum MugIcon {
    private static var cache: [String: NSImage] = [:]

    static func image(level: Int, steam: Bool) -> NSImage {
        let clamped = max(0, min(4, level))
        let key = "\(clamped)-\(steam)"
        if let cached = cache[key] { return cached }
        let image = draw(level: clamped, steam: steam)
        cache[key] = image
        return image
    }

    private static func draw(level: Int, steam: Bool) -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            ctx.setLineJoin(.round)
            ctx.setLineCap(.round)
            NSColor.black.setStroke()
            NSColor.black.setFill()

            // Café (preenchido) conforme o nível, dentro do corpo.
            if level > 0 {
                let innerX: CGFloat = 4.3
                let innerW: CGFloat = 6.0
                let innerBottom: CGFloat = 4.2
                let innerMaxH: CGFloat = 8.2
                let h = innerMaxH * CGFloat(level) / 4.0
                NSBezierPath(rect: NSRect(x: innerX, y: innerBottom, width: innerW, height: h)).fill()
            }

            // Corpo da caneca.
            let body = NSBezierPath(roundedRect: NSRect(x: 3, y: 3, width: 9, height: 11), xRadius: 1.6, yRadius: 1.6)
            body.lineWidth = 1.3
            body.stroke()

            // Alça.
            let handle = NSBezierPath()
            handle.lineWidth = 1.3
            handle.appendArc(withCenter: NSPoint(x: 12, y: 8.5), radius: 3.2, startAngle: -72, endAngle: 72)
            handle.stroke()

            // Fumacinha.
            if steam {
                for dx in [CGFloat(5.5), CGFloat(8.3)] {
                    let path = NSBezierPath()
                    path.lineWidth = 1.0
                    path.move(to: NSPoint(x: dx, y: 14.4))
                    path.curve(to: NSPoint(x: dx, y: 17.4),
                               controlPoint1: NSPoint(x: dx - 1.4, y: 15.4),
                               controlPoint2: NSPoint(x: dx + 1.4, y: 16.4))
                    path.stroke()
                }
            }
            return true
        }
        image.isTemplate = true
        return image
    }
}
