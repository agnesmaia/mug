#!/usr/bin/env bash
#
# Generates the app icon (Mug.icns) — a colored coffee mug.
# Produces MacApp/Mug.icns, embedded into the bundle by package-app.sh.
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK="$(mktemp -d)"
SRC="$WORK/render.swift"
MASTER="$WORK/icon_1024.png"
ICONSET="$WORK/Mug.iconset"
OUT="$SCRIPT_DIR/MacApp/Mug.icns"

cat > "$SRC" <<'SWIFT'
import AppKit

let S: CGFloat = 1024
let img = NSImage(size: NSSize(width: S, height: S))
img.lockFocus()
let ctx = NSGraphicsContext.current!.cgContext
ctx.setLineJoin(.round); ctx.setLineCap(.round)

// Background: squircle with a teal gradient.
let margin: CGFloat = 92
let bgRect = NSRect(x: margin, y: margin, width: S - 2*margin, height: S - 2*margin)
let bg = NSBezierPath(roundedRect: bgRect, xRadius: 196, yRadius: 196)
bg.addClip()
NSGradient(starting: NSColor(calibratedRed: 0.56, green: 0.82, blue: 0.80, alpha: 1),
           ending:   NSColor(calibratedRed: 0.29, green: 0.64, blue: 0.62, alpha: 1))!
    .draw(in: bgRect, angle: -90)

// Steam (behind the mug).
NSColor(calibratedWhite: 1, alpha: 0.55).setStroke()
for dx in [CGFloat(-70), 70] {
    let p = NSBezierPath()
    p.lineWidth = 26
    let x = 512 + dx
    p.move(to: NSPoint(x: CGFloat(x), y: 690))
    p.curve(to: NSPoint(x: CGFloat(x), y: 830),
            controlPoint1: NSPoint(x: CGFloat(x) - 60, y: 740),
            controlPoint2: NSPoint(x: CGFloat(x) + 60, y: 780))
    p.stroke()
}

// Handle (cream).
NSColor(calibratedRed: 0.98, green: 0.95, blue: 0.89, alpha: 1).setStroke()
let handle = NSBezierPath()
handle.lineWidth = 56
handle.appendArc(withCenter: NSPoint(x: 690, y: 470), radius: 96, startAngle: -74, endAngle: 74)
handle.stroke()

// Mug body (cream, with a subtle gradient).
let bodyRect = NSRect(x: 322, y: 300, width: 360, height: 360)
let body = NSBezierPath(roundedRect: bodyRect, xRadius: 46, yRadius: 46)
NSGraphicsContext.current!.saveGraphicsState()
body.addClip()
NSGradient(starting: NSColor(calibratedRed: 1.0, green: 0.98, blue: 0.94, alpha: 1),
           ending:   NSColor(calibratedRed: 0.90, green: 0.84, blue: 0.74, alpha: 1))!
    .draw(in: bodyRect, angle: -90)
NSGraphicsContext.current!.restoreGraphicsState()

// Coffee (top surface).
NSColor(calibratedRed: 0.42, green: 0.27, blue: 0.17, alpha: 1).setFill()
NSBezierPath(ovalIn: NSRect(x: 356, y: 596, width: 292, height: 72)).fill()

img.unlockFocus()

let rep = NSBitmapImageRep(data: img.tiffRepresentation!)!
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
SWIFT

echo "☕ Rendering the icon..."
swift "$SRC" "$MASTER"

mkdir -p "$ICONSET"
for spec in "16:16x16" "32:16x16@2x" "32:32x32" "64:32x32@2x" \
            "128:128x128" "256:128x128@2x" "256:256x256" "512:256x256@2x" \
            "512:512x512" "1024:512x512@2x"; do
  px="${spec%%:*}"; name="${spec##*:}"
  sips -z "$px" "$px" "$MASTER" --out "$ICONSET/icon_$name.png" >/dev/null
done

iconutil -c icns "$ICONSET" -o "$OUT"
rm -rf "$WORK"
echo "✅ Created: $OUT"
