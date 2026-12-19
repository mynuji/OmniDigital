#!/usr/bin/env swift
import Foundation
import CoreGraphics
import CoreText
import ImageIO
import UniformTypeIdentifiers

// ============================================================================
// OmniDigital High-Precision Asset & BMFont Generator
// Generates 4x supersampled icons + 6 custom BMFonts across all 12 Garmin
// resolution packs (454x454 AMOLED down to 176x176 Instinct + rectangular).
// ============================================================================

struct TargetSpec {
    let folder: String
    let width: Int
    let height: Int
    let isMIP: Bool
    let isMonochrome: Bool
}

let targets: [TargetSpec] = [
    TargetSpec(folder: "resources/drawables", width: 454, height: 454, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-round-454x454/drawables", width: 454, height: 454, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-round-416x416/drawables", width: 416, height: 416, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-round-390x390/drawables", width: 390, height: 390, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-round-360x360/drawables", width: 360, height: 360, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-round-280x280/drawables", width: 280, height: 280, isMIP: true, isMonochrome: false),
    TargetSpec(folder: "resources-round-260x260/drawables", width: 260, height: 260, isMIP: true, isMonochrome: false),
    TargetSpec(folder: "resources-round-240x240/drawables", width: 240, height: 240, isMIP: true, isMonochrome: false),
    TargetSpec(folder: "resources-round-218x218/drawables", width: 218, height: 218, isMIP: true, isMonochrome: false),
    TargetSpec(folder: "resources-rectangle-320x360/drawables", width: 320, height: 360, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-rectangle-448x486/drawables", width: 448, height: 486, isMIP: false, isMonochrome: false),
    TargetSpec(folder: "resources-176x176/drawables", width: 176, height: 176, isMIP: true, isMonochrome: true),
]

let colorSpace = CGColorSpaceCreateDeviceRGB()

func rgba(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1.0) -> CGColor {
    return CGColor(colorSpace: colorSpace, components: [r / 255.0, g / 255.0, b / 255.0, a])!
}

func makeContext(width: Int, height: Int, flipped: Bool = true) -> CGContext {
    let ctx = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: width * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    if flipped {
        ctx.translateBy(x: 0, y: CGFloat(height))
        ctx.scaleBy(x: 1, y: -1)
    }
    return ctx
}

func downsample(_ img: CGImage, toWidth w: Int, height h: Int, isMonochrome: Bool = false) -> CGImage {
    let ctx = CGContext(
        data: nil,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: w * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.interpolationQuality = isMonochrome ? .medium : .high
    ctx.setAllowsAntialiasing(!isMonochrome)
    ctx.setShouldAntialias(!isMonochrome)
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    return ctx.makeImage()!
}

func savePNG(_ image: CGImage, to path: String) {
    let url = URL(fileURLWithPath: path)
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fatalError("Cannot create PNG destination: \(path)")
    }
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
}

// ============================================================================
// 1. LAUNCHER ICON (65x65)
// ============================================================================
func renderLauncherIcon() -> CGImage {
    let size = 65
    let ss = 4
    let S = CGFloat(size * ss)
    let ctx = makeContext(width: size * ss, height: size * ss)

    let bg = CGRect(x: 0, y: 0, width: S, height: S)
    let clip = CGPath(ellipseIn: bg.insetBy(dx: 4, dy: 4), transform: nil)
    ctx.addPath(clip)
    ctx.clip()

    let grad = CGGradient(colorsSpace: colorSpace, colors: [rgba(24, 30, 42), rgba(5, 7, 12)] as CFArray, locations: [0.0, 1.0])!
    ctx.drawRadialGradient(grad, startCenter: CGPoint(x: S * 0.5, y: S * 0.35), startRadius: 0, endCenter: CGPoint(x: S * 0.5, y: S * 0.5), endRadius: S * 0.55, options: [])

    // Outer orange ring accent
    ctx.setStrokeColor(rgba(255, 102, 0))
    ctx.setLineWidth(14)
    ctx.setLineCap(.round)
    ctx.addArc(center: CGPoint(x: S * 0.5, y: S * 0.5), radius: S * 0.43, startAngle: -2.4, endAngle: -0.75, clockwise: false)
    ctx.strokePath()

    // Crisp digital "22:20"
    let font = CTFontCreateWithName("HelveticaNeue-CondensedBold" as CFString, S * 0.34, nil)
    let attrs: [CFString: Any] = [kCTFontAttributeName: font, kCTForegroundColorAttributeName: rgba(255, 255, 255)]
    let line = CTLineCreateWithAttributedString(CFAttributedStringCreate(nil, "22:20" as CFString, attrs as CFDictionary)!)
    let bounds = CTLineGetTypographicBounds(line, nil, nil, nil)
    ctx.saveGState()
    ctx.translateBy(x: S * 0.5, y: S * 0.54)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textPosition = CGPoint(x: -CGFloat(bounds) / 2.0, y: -CTFontGetCapHeight(font) / 2.0)
    CTLineDraw(line, ctx)
    ctx.restoreGState()

    // Bottom cyan bar accent
    ctx.setFillColor(rgba(0, 191, 255))
    ctx.fill(CGRect(x: S * 0.28, y: S * 0.74, width: S * 0.44, height: 10))

    return downsample(ctx.makeImage()!, toWidth: size, height: size)
}

// ============================================================================
// 2. WEATHER ICONS (4x supersampled)
// ============================================================================
enum WeatherKind: String, CaseIterable {
    case sun = "wx_sun"
    case partly = "wx_partly"
    case cloud = "wx_cloud"
    case rain = "wx_rain"
    case snow = "wx_snow"
}

func drawCloud(_ ctx: CGContext, rect: CGRect, fill: CGColor, stroke: CGColor) {
    let x = rect.minX, y = rect.minY, w = rect.width, h = rect.height
    let p = CGMutablePath()
    p.move(to: CGPoint(x: x + w * 0.24, y: y + h * 0.88))
    p.addLine(to: CGPoint(x: x + w * 0.78, y: y + h * 0.88))
    p.addCurve(to: CGPoint(x: x + w * 0.80, y: y + h * 0.46),
               control1: CGPoint(x: x + w * 0.96, y: y + h * 0.88),
               control2: CGPoint(x: x + w * 0.98, y: y + h * 0.50))
    p.addCurve(to: CGPoint(x: x + w * 0.36, y: y + h * 0.26),
               control1: CGPoint(x: x + w * 0.76, y: y + h * 0.14),
               control2: CGPoint(x: x + w * 0.44, y: y + h * 0.08))
    p.addCurve(to: CGPoint(x: x + w * 0.24, y: y + h * 0.88),
               control1: CGPoint(x: x + w * 0.06, y: y + h * 0.34),
               control2: CGPoint(x: x + w * 0.04, y: y + h * 0.88))
    p.closeSubpath()
    ctx.setFillColor(fill)
    ctx.addPath(p)
    ctx.fillPath()
    ctx.setStrokeColor(stroke)
    ctx.setLineWidth(max(1.5, w * 0.05))
    ctx.addPath(p)
    ctx.strokePath()
}

func renderWeatherIcon(spec: TargetSpec, kind: WeatherKind) -> CGImage {
    let D = CGFloat(min(spec.width, spec.height))
    let w = max(14, Int(round(D * 0.064)))
    let h = max(12, Int(round(D * 0.052)))
    let ss = 4
    let sw = w * ss, sh = h * ss
    let fw = CGFloat(sw), fh = CGFloat(sh)
    let ctx = makeContext(width: sw, height: sh)

    let sunFill = spec.isMonochrome ? rgba(255, 255, 255) : rgba(255, 196, 36)
    let cloudFill = spec.isMonochrome ? rgba(255, 255, 255) : rgba(215, 224, 236)
    let cloudStroke = spec.isMonochrome ? rgba(255, 255, 255) : rgba(145, 158, 176)

    func drawSun(cx: CGFloat, cy: CGFloat, r: CGFloat) {
        ctx.setStrokeColor(sunFill)
        ctx.setLineWidth(r * 0.24)
        ctx.setLineCap(.round)
        for i in 0..<8 {
            let a = CGFloat(i) * .pi / 4.0
            ctx.move(to: CGPoint(x: cx + cos(a) * r * 1.32, y: cy + sin(a) * r * 1.32))
            ctx.addLine(to: CGPoint(x: cx + cos(a) * r * 1.72, y: cy + sin(a) * r * 1.72))
        }
        ctx.strokePath()
        ctx.setFillColor(sunFill)
        ctx.fillEllipse(in: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
    }

    switch kind {
    case .sun:
        drawSun(cx: fw * 0.50, cy: fh * 0.50, r: fh * 0.25)
    case .partly:
        drawSun(cx: fw * 0.36, cy: fh * 0.36, r: fh * 0.20)
        drawCloud(ctx, rect: CGRect(x: fw * 0.20, y: fh * 0.28, width: fw * 0.72, height: fh * 0.64), fill: cloudFill, stroke: cloudStroke)
    case .cloud:
        drawCloud(ctx, rect: CGRect(x: fw * 0.10, y: fh * 0.14, width: fw * 0.80, height: fh * 0.72), fill: cloudFill, stroke: cloudStroke)
    case .rain:
        drawCloud(ctx, rect: CGRect(x: fw * 0.12, y: fh * 0.06, width: fw * 0.76, height: fh * 0.60), fill: cloudFill, stroke: cloudStroke)
        ctx.setStrokeColor(spec.isMonochrome ? rgba(255, 255, 255) : rgba(56, 189, 248))
        ctx.setLineWidth(fw * 0.065)
        ctx.setLineCap(.round)
        for rx in [0.32, 0.52, 0.72] as [CGFloat] {
            ctx.move(to: CGPoint(x: fw * rx, y: fh * 0.68))
            ctx.addLine(to: CGPoint(x: fw * (rx - 0.07), y: fh * 0.92))
        }
        ctx.strokePath()
    case .snow:
        drawCloud(ctx, rect: CGRect(x: fw * 0.12, y: fh * 0.06, width: fw * 0.76, height: fh * 0.60), fill: cloudFill, stroke: cloudStroke)
        ctx.setFillColor(rgba(224, 242, 254))
        let dr = fw * 0.055
        for sx in [0.30, 0.50, 0.70] as [CGFloat] {
            ctx.fillEllipse(in: CGRect(x: fw * sx - dr, y: fh * 0.80 - dr, width: dr * 2, height: dr * 2))
        }
    }
    return downsample(ctx.makeImage()!, toWidth: w, height: h, isMonochrome: spec.isMonochrome)
}

// ============================================================================
// 3. TELEMETRY & STATUS ICONS
// ============================================================================
func renderSimpleIcon(spec: TargetSpec, wRatio: CGFloat, hRatio: CGFloat, draw: (CGContext, CGFloat, CGFloat, Bool) -> Void) -> CGImage {
    let D = CGFloat(min(spec.width, spec.height))
    let w = max(10, Int(round(D * wRatio)))
    let h = max(10, Int(round(D * hRatio)))
    let ss = 4
    let ctx = makeContext(width: w * ss, height: h * ss)
    draw(ctx, CGFloat(w * ss), CGFloat(h * ss), spec.isMonochrome)
    return downsample(ctx.makeImage()!, toWidth: w, height: h, isMonochrome: spec.isMonochrome)
}

func renderRunIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.044, hRatio: 0.044) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(255, 130, 40)
        ctx.setFillColor(col)
        ctx.fillEllipse(in: CGRect(x: fw * 0.54, y: fh * 0.08, width: fw * 0.20, height: fh * 0.20))
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.11)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        // Torso
        ctx.move(to: CGPoint(x: fw * 0.58, y: fh * 0.30))
        ctx.addLine(to: CGPoint(x: fw * 0.44, y: fh * 0.58))
        // Arms
        ctx.move(to: CGPoint(x: fw * 0.24, y: fh * 0.46))
        ctx.addLine(to: CGPoint(x: fw * 0.54, y: fh * 0.36))
        ctx.addLine(to: CGPoint(x: fw * 0.78, y: fh * 0.46))
        // Legs
        ctx.move(to: CGPoint(x: fw * 0.44, y: fh * 0.58))
        ctx.addLine(to: CGPoint(x: fw * 0.66, y: fh * 0.68))
        ctx.addLine(to: CGPoint(x: fw * 0.58, y: fh * 0.90))
        ctx.move(to: CGPoint(x: fw * 0.44, y: fh * 0.58))
        ctx.addLine(to: CGPoint(x: fw * 0.26, y: fh * 0.76))
        ctx.addLine(to: CGPoint(x: fw * 0.14, y: fh * 0.88))
        ctx.strokePath()
    }
}

func renderBoltIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.044) { ctx, fw, fh, mono in
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.62, y: fh * 0.06))
        p.addLine(to: CGPoint(x: fw * 0.18, y: fh * 0.54))
        p.addLine(to: CGPoint(x: fw * 0.48, y: fh * 0.54))
        p.addLine(to: CGPoint(x: fw * 0.36, y: fh * 0.94))
        p.addLine(to: CGPoint(x: fw * 0.84, y: fh * 0.42))
        p.addLine(to: CGPoint(x: fw * 0.54, y: fh * 0.42))
        p.closeSubpath()
        ctx.setFillColor(mono ? rgba(255, 255, 255) : rgba(56, 189, 248))
        ctx.addPath(p)
        ctx.fillPath()
    }
}

func renderHeartIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.040, hRatio: 0.038) { ctx, fw, fh, mono in
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.50, y: fh * 0.90))
        p.addCurve(to: CGPoint(x: fw * 0.08, y: fh * 0.36),
                   control1: CGPoint(x: fw * 0.16, y: fh * 0.68),
                   control2: CGPoint(x: fw * 0.06, y: fh * 0.52))
        p.addCurve(to: CGPoint(x: fw * 0.50, y: fh * 0.26),
                   control1: CGPoint(x: fw * 0.10, y: fh * 0.08),
                   control2: CGPoint(x: fw * 0.44, y: fh * 0.08))
        p.addCurve(to: CGPoint(x: fw * 0.92, y: fh * 0.36),
                   control1: CGPoint(x: fw * 0.56, y: fh * 0.08),
                   control2: CGPoint(x: fw * 0.90, y: fh * 0.08))
        p.addCurve(to: CGPoint(x: fw * 0.50, y: fh * 0.90),
                   control1: CGPoint(x: fw * 0.94, y: fh * 0.52),
                   control2: CGPoint(x: fw * 0.84, y: fh * 0.68))
        p.closeSubpath()
        ctx.setFillColor(mono ? rgba(255, 255, 255) : rgba(255, 69, 58))
        ctx.addPath(p)
        ctx.fillPath()
    }
}

func renderStepsIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.042, hRatio: 0.042) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(16, 185, 129)
        ctx.setFillColor(col)
        func drawFoot(cx: CGFloat, cy: CGFloat, tilt: CGFloat) {
            ctx.saveGState()
            ctx.translateBy(x: cx, y: cy)
            ctx.rotate(by: tilt)
            ctx.fillEllipse(in: CGRect(x: -fw * 0.12, y: -fh * 0.24, width: fw * 0.24, height: fh * 0.30))
            ctx.fillEllipse(in: CGRect(x: -fw * 0.09, y: fh * 0.10, width: fw * 0.18, height: fh * 0.18))
            ctx.restoreGState()
        }
        drawFoot(cx: fw * 0.30, cy: fh * 0.40, tilt: -0.10)
        drawFoot(cx: fw * 0.70, cy: fh * 0.60, tilt: 0.10)
    }
}

func renderRecovIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.032, hRatio: 0.038) { ctx, fw, fh, mono in
        ctx.setStrokeColor(mono ? rgba(255, 255, 255) : rgba(160, 174, 192))
        ctx.setLineWidth(fw * 0.11)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: fw * 0.18, y: fh * 0.12)); ctx.addLine(to: CGPoint(x: fw * 0.82, y: fh * 0.12))
        ctx.move(to: CGPoint(x: fw * 0.18, y: fh * 0.88)); ctx.addLine(to: CGPoint(x: fw * 0.82, y: fh * 0.88))
        ctx.strokePath()
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.24, y: fh * 0.14))
        p.addLine(to: CGPoint(x: fw * 0.76, y: fh * 0.14))
        p.addLine(to: CGPoint(x: fw * 0.54, y: fh * 0.50))
        p.addLine(to: CGPoint(x: fw * 0.76, y: fh * 0.86))
        p.addLine(to: CGPoint(x: fw * 0.24, y: fh * 0.86))
        p.addLine(to: CGPoint(x: fw * 0.46, y: fh * 0.50))
        p.closeSubpath()
        ctx.setLineWidth(fw * 0.08)
        ctx.addPath(p)
        ctx.strokePath()
    }
}

func renderBellIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.038) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(56, 189, 248)
        ctx.setFillColor(col)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.16, y: fh * 0.74))
        p.addLine(to: CGPoint(x: fw * 0.84, y: fh * 0.74))
        p.addLine(to: CGPoint(x: fw * 0.76, y: fh * 0.58))
        p.addLine(to: CGPoint(x: fw * 0.76, y: fh * 0.40))
        p.addCurve(to: CGPoint(x: fw * 0.24, y: fh * 0.40),
                   control1: CGPoint(x: fw * 0.76, y: fh * 0.12),
                   control2: CGPoint(x: fw * 0.24, y: fh * 0.12))
        p.addLine(to: CGPoint(x: fw * 0.24, y: fh * 0.58))
        p.closeSubpath()
        ctx.addPath(p)
        ctx.fillPath()
        ctx.fillEllipse(in: CGRect(x: fw * 0.39, y: fh * 0.78, width: fw * 0.22, height: fh * 0.16))
    }
}

func renderFlameIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.034, hRatio: 0.040) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(251, 146, 60)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.52, y: fh * 0.08))
        p.addCurve(to: CGPoint(x: fw * 0.84, y: fh * 0.62),
                   control1: CGPoint(x: fw * 0.76, y: fh * 0.26),
                   control2: CGPoint(x: fw * 0.88, y: fh * 0.44))
        p.addCurve(to: CGPoint(x: fw * 0.50, y: fh * 0.92),
                   control1: CGPoint(x: fw * 0.82, y: fh * 0.82),
                   control2: CGPoint(x: fw * 0.68, y: fh * 0.92))
        p.addCurve(to: CGPoint(x: fw * 0.16, y: fh * 0.62),
                   control1: CGPoint(x: fw * 0.30, y: fh * 0.92),
                   control2: CGPoint(x: fw * 0.16, y: fh * 0.80))
        p.addCurve(to: CGPoint(x: fw * 0.52, y: fh * 0.08),
                   control1: CGPoint(x: fw * 0.16, y: fh * 0.38),
                   control2: CGPoint(x: fw * 0.40, y: fh * 0.26))
        p.closeSubpath()
        ctx.setFillColor(col)
        ctx.addPath(p)
        ctx.fillPath()
    }
}

func renderAlarmIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(167, 243, 208)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.10)
        ctx.setLineCap(.round)
        ctx.strokeEllipse(in: CGRect(x: fw * 0.18, y: fh * 0.22, width: fw * 0.64, height: fh * 0.64))
        ctx.move(to: CGPoint(x: fw * 0.14, y: fh * 0.24)); ctx.addLine(to: CGPoint(x: fw * 0.30, y: fh * 0.10))
        ctx.move(to: CGPoint(x: fw * 0.86, y: fh * 0.24)); ctx.addLine(to: CGPoint(x: fw * 0.70, y: fh * 0.10))
        ctx.move(to: CGPoint(x: fw * 0.50, y: fh * 0.36)); ctx.addLine(to: CGPoint(x: fw * 0.50, y: fh * 0.54)); ctx.addLine(to: CGPoint(x: fw * 0.64, y: fh * 0.60))
        ctx.strokePath()
    }
}

func renderDndIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(167, 139, 250)
        ctx.setFillColor(col)
        ctx.fillEllipse(in: CGRect(x: fw * 0.16, y: fh * 0.16, width: fw * 0.68, height: fh * 0.68))
        ctx.setBlendMode(.clear)
        ctx.fillEllipse(in: CGRect(x: fw * 0.38, y: fh * 0.08, width: fw * 0.56, height: fh * 0.56))
    }
}

func renderBtOffIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.038) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(248, 113, 113)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.10)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: fw * 0.50, y: fh * 0.12))
        ctx.addLine(to: CGPoint(x: fw * 0.50, y: fh * 0.88))
        ctx.addLine(to: CGPoint(x: fw * 0.76, y: fh * 0.68))
        ctx.addLine(to: CGPoint(x: fw * 0.24, y: fh * 0.32))
        ctx.move(to: CGPoint(x: fw * 0.24, y: fh * 0.68))
        ctx.addLine(to: CGPoint(x: fw * 0.76, y: fh * 0.32))
        ctx.addLine(to: CGPoint(x: fw * 0.50, y: fh * 0.12))
        ctx.strokePath()
        // Slash
        ctx.setStrokeColor(mono ? rgba(255, 255, 255) : rgba(255, 69, 58))
        ctx.setLineWidth(fw * 0.11)
        ctx.move(to: CGPoint(x: fw * 0.14, y: fh * 0.16))
        ctx.addLine(to: CGPoint(x: fw * 0.86, y: fh * 0.84))
        ctx.strokePath()
    }
}

func renderDropIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.032, hRatio: 0.038) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(56, 189, 248)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.50, y: fh * 0.10))
        p.addCurve(to: CGPoint(x: fw * 0.84, y: fh * 0.64),
                   control1: CGPoint(x: fw * 0.70, y: fh * 0.36),
                   control2: CGPoint(x: fw * 0.86, y: fh * 0.50))
        p.addCurve(to: CGPoint(x: fw * 0.50, y: fh * 0.92),
                   control1: CGPoint(x: fw * 0.82, y: fh * 0.82),
                   control2: CGPoint(x: fw * 0.68, y: fh * 0.92))
        p.addCurve(to: CGPoint(x: fw * 0.16, y: fh * 0.64),
                   control1: CGPoint(x: fw * 0.32, y: fh * 0.92),
                   control2: CGPoint(x: fw * 0.18, y: fh * 0.82))
        p.addCurve(to: CGPoint(x: fw * 0.50, y: fh * 0.10),
                   control1: CGPoint(x: fw * 0.14, y: fh * 0.50),
                   control2: CGPoint(x: fw * 0.30, y: fh * 0.36))
        p.closeSubpath()
        ctx.setFillColor(col)
        ctx.addPath(p)
        ctx.fillPath()
    }
}

func renderWindIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.042, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(148, 163, 184)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.10)
        ctx.setLineCap(.round)
        // Upper breeze curl
        ctx.move(to: CGPoint(x: fw * 0.10, y: fh * 0.36))
        ctx.addLine(to: CGPoint(x: fw * 0.72, y: fh * 0.36))
        ctx.addArc(center: CGPoint(x: fw * 0.72, y: fh * 0.24), radius: fh * 0.12, startAngle: .pi * 0.5, endAngle: -.pi * 0.75, clockwise: true)
        // Lower breeze curl
        ctx.move(to: CGPoint(x: fw * 0.16, y: fh * 0.64))
        ctx.addLine(to: CGPoint(x: fw * 0.80, y: fh * 0.64))
        ctx.addArc(center: CGPoint(x: fw * 0.80, y: fh * 0.76), radius: fh * 0.12, startAngle: -.pi * 0.5, endAngle: .pi * 0.75, clockwise: false)
        ctx.strokePath()
    }
}

func renderStressIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.038, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(245, 158, 11)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.11)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: fw * 0.08, y: fh * 0.56))
        ctx.addLine(to: CGPoint(x: fw * 0.26, y: fh * 0.56))
        ctx.addLine(to: CGPoint(x: fw * 0.38, y: fh * 0.20))
        ctx.addLine(to: CGPoint(x: fw * 0.54, y: fh * 0.82))
        ctx.addLine(to: CGPoint(x: fw * 0.68, y: fh * 0.34))
        ctx.addLine(to: CGPoint(x: fw * 0.78, y: fh * 0.56))
        ctx.addLine(to: CGPoint(x: fw * 0.92, y: fh * 0.56))
        ctx.strokePath()
    }
}

func renderGlobeIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(147, 197, 253)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.09)
        ctx.strokeEllipse(in: CGRect(x: fw * 0.12, y: fh * 0.12, width: fw * 0.76, height: fh * 0.76))
        ctx.strokeEllipse(in: CGRect(x: fw * 0.32, y: fh * 0.12, width: fw * 0.36, height: fh * 0.76))
        ctx.move(to: CGPoint(x: fw * 0.12, y: fh * 0.50)); ctx.addLine(to: CGPoint(x: fw * 0.88, y: fh * 0.50))
        ctx.strokePath()
    }
}

func renderDistIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(52, 211, 153)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.10)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        // Route S-curve between two pins
        ctx.move(to: CGPoint(x: fw * 0.24, y: fh * 0.76))
        ctx.addCurve(to: CGPoint(x: fw * 0.76, y: fh * 0.24),
                     control1: CGPoint(x: fw * 0.68, y: fh * 0.76),
                     control2: CGPoint(x: fw * 0.32, y: fh * 0.24))
        ctx.strokePath()
        ctx.setFillColor(col)
        ctx.fillEllipse(in: CGRect(x: fw * 0.12, y: fh * 0.64, width: fw * 0.24, height: fh * 0.24))
        ctx.fillEllipse(in: CGRect(x: fw * 0.64, y: fh * 0.12, width: fw * 0.24, height: fh * 0.24))
    }
}

func renderAltIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.040, hRatio: 0.034) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(148, 163, 184)
        let p = CGMutablePath()
        p.move(to: CGPoint(x: fw * 0.08, y: fh * 0.86))
        p.addLine(to: CGPoint(x: fw * 0.44, y: fh * 0.16))
        p.addLine(to: CGPoint(x: fw * 0.64, y: fh * 0.54))
        p.addLine(to: CGPoint(x: fw * 0.74, y: fh * 0.38))
        p.addLine(to: CGPoint(x: fw * 0.94, y: fh * 0.86))
        p.closeSubpath()
        ctx.setFillColor(col)
        ctx.addPath(p)
        ctx.fillPath()
    }
}

func renderPressIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.036) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(148, 163, 184)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.10)
        ctx.setLineCap(.round)
        ctx.addArc(center: CGPoint(x: fw * 0.50, y: fh * 0.56), radius: fw * 0.36, startAngle: .pi * 0.85, endAngle: .pi * 0.15, clockwise: false)
        ctx.strokePath()
        // Needle
        ctx.setStrokeColor(mono ? rgba(255, 255, 255) : rgba(56, 189, 248))
        ctx.move(to: CGPoint(x: fw * 0.50, y: fh * 0.58))
        ctx.addLine(to: CGPoint(x: fw * 0.70, y: fh * 0.34))
        ctx.strokePath()
        ctx.setFillColor(col)
        ctx.fillEllipse(in: CGRect(x: fw * 0.42, y: fh * 0.50, width: fw * 0.16, height: fh * 0.16))
    }
}

func renderStairsIcon(spec: TargetSpec) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.036, hRatio: 0.034) { ctx, fw, fh, mono in
        let col = mono ? rgba(255, 255, 255) : rgba(148, 163, 184)
        ctx.setStrokeColor(col)
        ctx.setLineWidth(fw * 0.11)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        ctx.move(to: CGPoint(x: fw * 0.12, y: fh * 0.84))
        ctx.addLine(to: CGPoint(x: fw * 0.36, y: fh * 0.84))
        ctx.addLine(to: CGPoint(x: fw * 0.36, y: fh * 0.58))
        ctx.addLine(to: CGPoint(x: fw * 0.62, y: fh * 0.58))
        ctx.addLine(to: CGPoint(x: fw * 0.62, y: fh * 0.32))
        ctx.addLine(to: CGPoint(x: fw * 0.88, y: fh * 0.32))
        ctx.strokePath()
    }
}

func renderSunEventIcon(spec: TargetSpec, isSunrise: Bool) -> CGImage {
    return renderSimpleIcon(spec: spec, wRatio: 0.050, hRatio: 0.044) { ctx, fw, fh, mono in
        let sunCol   = mono ? rgba(255, 255, 255) : (isSunrise ? rgba(251, 191, 36) : rgba(251, 146, 60))
        let arrowCol = mono ? rgba(255, 255, 255) : (isSunrise ? rgba(254, 240, 138) : rgba(249, 115, 22))
        let horizY   = fh * 0.82
        let sunR     = fw * 0.24

        // Half-sun dome sitting cleanly on the horizon
        ctx.setFillColor(sunCol)
        ctx.move(to: CGPoint(x: fw * 0.50 - sunR, y: horizY))
        ctx.addArc(center: CGPoint(x: fw * 0.50, y: horizY), radius: sunR, startAngle: .pi, endAngle: 0, clockwise: false)
        ctx.closePath()
        ctx.fillPath()

        // Horizon baseline
        ctx.setStrokeColor(sunCol)
        ctx.setLineWidth(fw * 0.095)
        ctx.setLineCap(.round)
        ctx.move(to: CGPoint(x: fw * 0.08, y: horizY))
        ctx.addLine(to: CGPoint(x: fw * 0.92, y: horizY))
        ctx.strokePath()

        // Left & right diagonal sun rays
        ctx.setLineWidth(fw * 0.08)
        let rIn = sunR * 1.28
        let rOut = sunR * 1.62
        for deg in [-150.0, -30.0] {
            let rad = CGFloat(deg) * .pi / 180.0
            ctx.move(to: CGPoint(x: fw * 0.50 + cos(rad) * rIn, y: horizY + sin(rad) * rIn))
            ctx.addLine(to: CGPoint(x: fw * 0.50 + cos(rad) * rOut, y: horizY + sin(rad) * rOut))
        }
        ctx.strokePath()

        // Clear directional arrow (Up = Sunrise, Down = Sunset) centered above the sun
        ctx.setStrokeColor(arrowCol)
        ctx.setLineWidth(fw * 0.095)
        ctx.setLineCap(.round)
        ctx.setLineJoin(.round)
        let ax = fw * 0.50
        let aTop = fh * 0.10
        let aBot = fh * 0.42
        let head = fw * 0.15
        ctx.move(to: CGPoint(x: ax, y: aTop))
        ctx.addLine(to: CGPoint(x: ax, y: aBot))
        if isSunrise {
            ctx.move(to: CGPoint(x: ax - head, y: aTop + head))
            ctx.addLine(to: CGPoint(x: ax, y: aTop))
            ctx.addLine(to: CGPoint(x: ax + head, y: aTop + head))
        } else {
            ctx.move(to: CGPoint(x: ax - head, y: aBot - head))
            ctx.addLine(to: CGPoint(x: ax, y: aBot))
            ctx.addLine(to: CGPoint(x: ax + head, y: aBot - head))
        }
        ctx.strokePath()
    }
}

func writeDrawablesXML(spec: TargetSpec, includeLauncherIcon: Bool) {
    let dith = spec.isMIP ? "" : " dithering=\"none\""
    var lines = ["<drawables>"]
    if includeLauncherIcon {
        lines.append("    <bitmap id=\"LauncherIcon\" filename=\"launcher_icon.png\" />")
    }
    for (id, file) in [
        ("WxSun", "wx_sun.png"),
        ("WxPartly", "wx_partly.png"),
        ("WxCloud", "wx_cloud.png"),
        ("WxRain", "wx_rain.png"),
        ("WxSnow", "wx_snow.png"),
        ("BtOff", "bt_off.png"),
        ("IcRun", "ic_run.png"),
        ("IcBolt", "ic_bolt.png"),
        ("IcHeart", "ic_heart.png"),
        ("IcSteps", "ic_steps.png"),
        ("IcRecov", "ic_recov.png"),
        ("IcBell", "ic_bell.png"),
        ("IcFlame", "ic_flame.png"),
        ("IcAlarm", "ic_alarm.png"),
        ("IcDnd", "ic_dnd.png"),
        ("IcDrop", "ic_drop.png"),
        ("IcWind", "ic_wind.png"),
        ("IcStress", "ic_stress.png"),
        ("IcGlobe", "ic_globe.png"),
        ("IcDist", "ic_dist.png"),
        ("IcAlt", "ic_alt.png"),
        ("IcPress", "ic_press.png"),
        ("IcStairs", "ic_stairs.png"),
        ("IcSunrise", "ic_sunrise.png"),
        ("IcSunset", "ic_sunset.png"),
    ] {
        let extra = (!spec.isMIP && id == "IcRun") ? " automaticPalette=\"false\"" : ""
        lines.append("    <bitmap id=\"\(id)\" filename=\"\(file)\"\(dith)\(extra) />")
    }
    lines.append("</drawables>\n")
    try! lines.joined(separator: "\n").write(toFile: "\(spec.folder)/drawables.xml", atomically: false, encoding: .utf8)
}

// ============================================================================
// 4. PRECISION BMFONT GENERATOR (6 FONTS INCLUDING GIANT HERO + AOD OUTLINE)
// ============================================================================
struct FontSpec {
    let id: String
    let fileBase: String
    let sizeRatio: CGFloat
    let minPx: CGFloat
    let latinFont: String
    let koreanFont: String
    let charset: [Unicode.Scalar]
    let tabularDigits: Bool
    let outlineWidth: CGFloat
}

func buildCharset(baseASCII: Bool = true, extra: String) -> [Unicode.Scalar] {
    var set = Set<UInt32>()
    if baseASCII {
        for v in 32...126 { set.insert(UInt32(v)) }
        set.insert(0x00B0) // °
    }
    for c in extra.unicodeScalars { set.insert(c.value) }
    return set.sorted().compactMap { Unicode.Scalar($0) }
}

let cjkFullExtra = "바디배터리회복시간스트레스칼로리체감습풍고도일월화수목금토ボディ電池回復身体电量恢复서울도쿄오사카타이베이홍콩베이징상하이싱가포르쿠알라마닐라발리자카르타방콕하노이호치민델리두바이도하이스탄불카이로요하네스아테네베를린파리로마마드리드취리히프라하빈암스텔런던리스본상파울루뉴욕토론토시카고멕시코샌프란밴쿠버하와이괌시드니멜버른오클랜드日月火水木金土·"

let fontSpecs: [FontSpec] = [
    FontSpec(
        id: "FontHero", fileBase: "font_hero",
        sizeRatio: 0.46, minPx: 42,
        latinFont: "HelveticaNeue-CondensedBold", koreanFont: "HelveticaNeue-CondensedBold",
        charset: buildCharset(baseASCII: false, extra: "0123456789:"),
        tabularDigits: true, outlineWidth: 0
    ),
    FontSpec(
        id: "FontHeroAod", fileBase: "font_hero_aod",
        sizeRatio: 0.46, minPx: 42,
        latinFont: "HelveticaNeue-CondensedBold", koreanFont: "HelveticaNeue-CondensedBold",
        charset: buildCharset(baseASCII: false, extra: "0123456789:"),
        tabularDigits: true, outlineWidth: 2.2
    ),
    FontSpec(
        id: "FontSec", fileBase: "font_sec",
        sizeRatio: 0.165, minPx: 16,
        latinFont: "HelveticaNeue-CondensedBold", koreanFont: "HelveticaNeue-CondensedBold",
        charset: buildCharset(baseASCII: false, extra: "0123456789:"),
        tabularDigits: true, outlineWidth: 0
    ),
    FontSpec(
        id: "FontLarge", fileBase: "font_large",
        sizeRatio: 0.128, minPx: 15,
        latinFont: "HelveticaNeue-Bold", koreanFont: "AppleSDGothicNeo-Bold",
        charset: buildCharset(extra: "일월화수목금토日月火水木金土·"),
        tabularDigits: false, outlineWidth: 0
    ),
    FontSpec(
        id: "FontMedium", fileBase: "font_medium",
        sizeRatio: 0.108, minPx: 14,
        latinFont: "HelveticaNeue-Bold", koreanFont: "AppleSDGothicNeo-Bold",
        charset: buildCharset(extra: cjkFullExtra),
        tabularDigits: false, outlineWidth: 0
    ),
    FontSpec(
        id: "FontSmall", fileBase: "font_small",
        sizeRatio: 0.092, minPx: 13,
        latinFont: "HelveticaNeue-Medium", koreanFont: "AppleSDGothicNeo-Medium",
        charset: buildCharset(extra: cjkFullExtra),
        tabularDigits: false, outlineWidth: 0
    )
]

struct GlyphInfo {
    let scalar: Unicode.Scalar
    let line: CTLine
    var xadvance: Int
    var x: Int = 0
    var y: Int = 0
    var w: Int = 0
    var h: Int = 0
    var xoffset: Int = 0
    var yoffset: Int = 0
}

func selectFontForScalar(_ scalar: Unicode.Scalar, candidates: [CTFont]) -> CTFont {
    var utf16 = Array(String(scalar).utf16)
    var glyphs = Array(repeating: CGGlyph(0), count: utf16.count)
    for f in candidates {
        if CTFontGetGlyphsForCharacters(f, &utf16, &glyphs, utf16.count) && glyphs[0] != 0 {
            return f
        }
    }
    return candidates.last!
}

func generateBMFont(spec: TargetSpec, fspec: FontSpec, fontFolder: String) {
    let R = CGFloat(min(spec.width, spec.height)) / 2.0
    let pxSize = max(fspec.minPx, (R * fspec.sizeRatio).rounded())

    let primaryFont  = CTFontCreateWithName(fspec.latinFont as CFString, pxSize, nil)
    let koreanFont   = CTFontCreateWithName(fspec.koreanFont as CFString, pxSize, nil)
    let japaneseFont = CTFontCreateWithName("HiraginoSans-W5" as CFString, pxSize, nil)
    let chineseFont  = CTFontCreateWithName("PingFangSC-Medium" as CFString, pxSize, nil)
    let fontChain    = [primaryFont, koreanFont, japaneseFont, chineseFont]

    let asc = ceil(max(CTFontGetAscent(primaryFont), CTFontGetAscent(koreanFont)))
    let desc = ceil(max(CTFontGetDescent(primaryFont), CTFontGetDescent(koreanFont)))
    let strokePad = fspec.outlineWidth > 0 ? Int(ceil(fspec.outlineWidth)) : 0
    let base = Int(asc) + 1 + strokePad
    let lineHeight = Int(asc + desc) + 2 + strokePad * 2

    let measureCtx = CGContext(
        data: nil, width: 1, height: 1,
        bitsPerComponent: 8, bytesPerRow: 4,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!

    var glyphs: [GlyphInfo] = []
    let pad = 1 + strokePad

    for sc in fspec.charset {
        let f = selectFontForScalar(sc, candidates: fontChain)
        var attrs: [CFString: Any] = [
            kCTFontAttributeName: f,
            kCTForegroundColorAttributeName: rgba(255, 255, 255)
        ]
        if fspec.outlineWidth > 0 {
            // Positive stroke width in CoreText draws hollow outline only!
            let strokePct = max(2.2, (fspec.outlineWidth / pxSize) * 100.0)
            attrs[kCTStrokeWidthAttributeName] = NSNumber(value: Double(strokePct))
            attrs[kCTStrokeColorAttributeName] = rgba(255, 255, 255)
        }
        let astr = CFAttributedStringCreate(nil, String(sc) as CFString, attrs as CFDictionary)!
        let ctLine = CTLineCreateWithAttributedString(astr)
        let adv = CGFloat(CTLineGetTypographicBounds(ctLine, nil, nil, nil))
        let bounds = CTLineGetImageBounds(ctLine, measureCtx)

        var gi = GlyphInfo(
            scalar: sc,
            line: ctLine,
            xadvance: max(1, Int(adv.rounded()))
        )

        if bounds.width > 0.01 && bounds.height > 0.01 {
            let minX = Int(floor(bounds.minX)) - pad
            let maxX = Int(ceil(bounds.maxX)) + pad
            let minY = Int(floor(bounds.minY)) - pad
            let maxY = Int(ceil(bounds.maxY)) + pad
            gi.w = maxX - minX
            gi.h = maxY - minY
            gi.xoffset = minX
            gi.yoffset = base - maxY
        }
        glyphs.append(gi)
    }

    // Enforce tabular fixed advance for digits 0-9 on hero/sec numeric fonts
    if fspec.tabularDigits {
        var maxDigitAdv = 0
        for g in glyphs {
            if g.scalar.value >= 48 && g.scalar.value <= 57 {
                maxDigitAdv = max(maxDigitAdv, g.xadvance)
            }
        }
        if maxDigitAdv > 0 {
            for i in 0..<glyphs.count {
                if glyphs[i].scalar.value >= 48 && glyphs[i].scalar.value <= 57 {
                    let delta = maxDigitAdv - glyphs[i].xadvance
                    glyphs[i].xoffset += delta / 2
                    glyphs[i].xadvance = maxDigitAdv
                }
            }
        }
    }

    let atlasW = pxSize >= 40 ? 512 : (pxSize >= 20 ? 512 : 256)
    let spacing = 2
    var curX = spacing
    var curY = spacing
    var rowH = 0

    for i in 0..<glyphs.count {
        if glyphs[i].w == 0 || glyphs[i].h == 0 { continue }
        if curX + glyphs[i].w + spacing > atlasW {
            curX = spacing
            curY += rowH + spacing
            rowH = 0
        }
        glyphs[i].x = curX
        glyphs[i].y = curY
        curX += glyphs[i].w + spacing
        rowH = max(rowH, glyphs[i].h)
    }
    let rawH = max(16, curY + rowH + spacing)
    let atlasH = ((rawH + 3) / 4) * 4

    let ctx = CGContext(
        data: nil,
        width: atlasW,
        height: atlasH,
        bitsPerComponent: 8,
        bytesPerRow: atlasW * 4,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    ctx.setFillColor(rgba(0, 0, 0, 1.0))
    ctx.fill(CGRect(x: 0, y: 0, width: atlasW, height: atlasH))
    ctx.setAllowsAntialiasing(!spec.isMonochrome)
    ctx.setShouldAntialias(!spec.isMonochrome)
    ctx.setAllowsFontSmoothing(false)
    ctx.setShouldSmoothFonts(false)

    for g in glyphs {
        if g.w == 0 || g.h == 0 { continue }
        let baselineFromTop = CGFloat(g.y + base - g.yoffset)
        let drawX = CGFloat(g.x - g.xoffset)
        let drawY = CGFloat(atlasH) - baselineFromTop
        ctx.textPosition = CGPoint(x: drawX, y: drawY)
        CTLineDraw(g.line, ctx)
    }

    let pngName = "\(fspec.fileBase).png"
    let fntName = "\(fspec.fileBase).fnt"
    savePNG(ctx.makeImage()!, to: "\(fontFolder)/\(pngName)")

    var fntLines: [String] = []
    fntLines.append("info face=\"\(fspec.id)\" size=\(Int(pxSize)) bold=0 italic=0 charset=\"\" unicode=1 stretchH=100 smooth=1 aa=\(spec.isMonochrome ? 0 : 1) padding=0,0,0,0 spacing=2,2 outline=0")
    fntLines.append("common lineHeight=\(lineHeight) base=\(base) scaleW=\(atlasW) scaleH=\(atlasH) pages=1 packed=0 alphaChnl=0 redChnl=4 greenChnl=4 blueChnl=4")
    fntLines.append("page id=0 file=\"\(pngName)\"")
    fntLines.append("chars count=\(glyphs.count)")
    for g in glyphs {
        fntLines.append("char id=\(g.scalar.value) x=\(g.x) y=\(g.y) width=\(g.w) height=\(g.h) xoffset=\(g.xoffset) yoffset=\(g.yoffset) xadvance=\(g.xadvance) page=0 chnl=15")
    }
    try! (fntLines.joined(separator: "\n") + "\n").write(toFile: "\(fontFolder)/\(fntName)", atomically: false, encoding: .utf8)
}

func generateFontsForTarget(spec: TargetSpec) {
    let fontFolder = spec.folder.replacingOccurrences(of: "/drawables", with: "/fonts")
    try? FileManager.default.createDirectory(atPath: fontFolder, withIntermediateDirectories: true)
    let aaAttr = spec.isMonochrome ? "" : " antialias=\"true\""
    var xmlLines = ["<fonts>"]
    for fs in fontSpecs {
        generateBMFont(spec: spec, fspec: fs, fontFolder: fontFolder)
        xmlLines.append("    <font id=\"\(fs.id)\" filename=\"\(fs.fileBase).fnt\"\(aaAttr) />")
    }
    xmlLines.append("</fonts>\n")
    try! xmlLines.joined(separator: "\n").write(toFile: "\(fontFolder)/fonts.xml", atomically: false, encoding: .utf8)
}

// ============================================================================
// MAIN
// ============================================================================
let cwd = FileManager.default.currentDirectoryPath
print("Generating OmniDigital assets in: \(cwd)")

savePNG(renderLauncherIcon(), to: "resources/drawables/launcher_icon.png")

for spec in targets {
    for kind in WeatherKind.allCases {
        savePNG(renderWeatherIcon(spec: spec, kind: kind), to: "\(spec.folder)/\(kind.rawValue).png")
    }
    savePNG(renderBtOffIcon(spec: spec), to: "\(spec.folder)/bt_off.png")
    savePNG(renderRunIcon(spec: spec), to: "\(spec.folder)/ic_run.png")
    savePNG(renderBoltIcon(spec: spec), to: "\(spec.folder)/ic_bolt.png")
    savePNG(renderHeartIcon(spec: spec), to: "\(spec.folder)/ic_heart.png")
    savePNG(renderStepsIcon(spec: spec), to: "\(spec.folder)/ic_steps.png")
    savePNG(renderRecovIcon(spec: spec), to: "\(spec.folder)/ic_recov.png")
    savePNG(renderBellIcon(spec: spec), to: "\(spec.folder)/ic_bell.png")
    savePNG(renderFlameIcon(spec: spec), to: "\(spec.folder)/ic_flame.png")
    savePNG(renderAlarmIcon(spec: spec), to: "\(spec.folder)/ic_alarm.png")
    savePNG(renderDndIcon(spec: spec), to: "\(spec.folder)/ic_dnd.png")
    savePNG(renderDropIcon(spec: spec), to: "\(spec.folder)/ic_drop.png")
    savePNG(renderWindIcon(spec: spec), to: "\(spec.folder)/ic_wind.png")
    savePNG(renderStressIcon(spec: spec), to: "\(spec.folder)/ic_stress.png")
    savePNG(renderGlobeIcon(spec: spec), to: "\(spec.folder)/ic_globe.png")
    savePNG(renderDistIcon(spec: spec), to: "\(spec.folder)/ic_dist.png")
    savePNG(renderAltIcon(spec: spec), to: "\(spec.folder)/ic_alt.png")
    savePNG(renderPressIcon(spec: spec), to: "\(spec.folder)/ic_press.png")
    savePNG(renderStairsIcon(spec: spec), to: "\(spec.folder)/ic_stairs.png")
    savePNG(renderSunEventIcon(spec: spec, isSunrise: true), to: "\(spec.folder)/ic_sunrise.png")
    savePNG(renderSunEventIcon(spec: spec, isSunrise: false), to: "\(spec.folder)/ic_sunset.png")

    writeDrawablesXML(spec: spec, includeLauncherIcon: spec.folder == "resources/drawables")
    generateFontsForTarget(spec: spec)
    print("  ✓ \(spec.folder) (\(spec.width)x\(spec.height)) — 25 icons + 6 custom fonts generated")
}
print("Done!")
