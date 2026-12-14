import SwiftUI

/// Animation météo dessinée en Canvas (60 images/s max, 30 ici), légère et sans image.
struct WeatherAnimationView: View {
    let code: Int
    let isDay: Bool
    var sky: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Kind { case clear, partly, cloudy, fog, drizzle, rain, snow, storm }

    static func kind(_ code: Int) -> Kind {
        switch code {
        case 0, 1: return .clear
        case 2: return .partly
        case 3: return .cloudy
        case 45, 48: return .fog
        case 51, 53, 55, 56, 57: return .drizzle
        case 61, 63, 65, 66, 67, 80, 81, 82: return .rain
        case 71, 73, 75, 77, 85, 86: return .snow
        case 95, 96, 99: return .storm
        default: return .cloudy
        }
    }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { tl in
            Canvas { ctx, size in
                let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
                draw(&ctx, size, t)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: utils

    private func frac(_ x: Double) -> Double { x - floor(x) }
    private func rnd(_ i: Int, _ salt: Double) -> Double { frac(sin(Double(i) * 12.9898 + salt * 78.233) * 43758.5453) }

    private func draw(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let kind = WeatherAnimationView.kind(code)
        if sky {
            ctx.fill(Path(CGRect(origin: .zero, size: size)),
                     with: .linearGradient(Gradient(colors: skyColors(kind)),
                                           startPoint: .zero, endPoint: CGPoint(x: 0, y: size.height)))
        }
        switch kind {
        case .clear:
            sunOrMoon(&ctx, size, t)
        case .partly:
            sunOrMoon(&ctx, size, t)
            clouds(&ctx, size, t, count: 2, dark: false)
        case .cloudy:
            clouds(&ctx, size, t, count: 3, dark: false)
        case .fog:
            clouds(&ctx, size, t, count: 1, dark: false)
            fog(&ctx, size, t)
        case .drizzle:
            clouds(&ctx, size, t, count: 2, dark: true)
            rain(&ctx, size, t, count: 18, length: 9, speed: 0.55)
        case .rain:
            clouds(&ctx, size, t, count: 3, dark: true)
            rain(&ctx, size, t, count: 44, length: 15, speed: 1.1)
        case .snow:
            clouds(&ctx, size, t, count: 2, dark: false)
            snow(&ctx, size, t)
        case .storm:
            clouds(&ctx, size, t, count: 3, dark: true)
            rain(&ctx, size, t, count: 50, length: 16, speed: 1.4)
            let f = pow(max(0, sin(t * 1.7) * sin(t * 0.53 + 1)), 12)
            if f > 0.02 {
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white.opacity(0.28 * f)))
                var bolt = Path()
                let bx = size.width * (0.35 + 0.3 * rnd(Int(t / 3.7), 20))
                bolt.move(to: CGPoint(x: bx, y: 0))
                bolt.addLine(to: CGPoint(x: bx - 10, y: size.height * 0.35))
                bolt.addLine(to: CGPoint(x: bx + 4, y: size.height * 0.35))
                bolt.addLine(to: CGPoint(x: bx - 14, y: size.height * 0.75))
                ctx.stroke(bolt, with: .color(.white.opacity(min(1, f * 1.6))),
                           style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
            }
        }
        if !isDay && (kind == .clear || kind == .partly) { stars(&ctx, size, t) }
    }

    // MARK: ciel (dégradés façon app Météo)

    private func skyColors(_ k: Kind) -> [Color] {
        if isDay {
            switch k {
            case .clear:   return [Color(hex: 0x2E78D6), Color(hex: 0x8EC5FF)]
            case .partly:  return [Color(hex: 0x4A86C9), Color(hex: 0x9CC3E6)]
            case .cloudy:  return [Color(hex: 0x6F7F92), Color(hex: 0xA9B4C0)]
            case .fog:     return [Color(hex: 0x8C98A5), Color(hex: 0xB8C0C8)]
            case .drizzle, .rain: return [Color(hex: 0x4B5A6C), Color(hex: 0x7D8C9D)]
            case .storm:   return [Color(hex: 0x2B3340), Color(hex: 0x556070)]
            case .snow:    return [Color(hex: 0x7C8EA3), Color(hex: 0xC5D0DC)]
            }
        } else {
            switch k {
            case .clear, .partly: return [Color(hex: 0x0B1534), Color(hex: 0x27406E)]
            case .cloudy:  return [Color(hex: 0x1E2535), Color(hex: 0x3A4558)]
            case .fog:     return [Color(hex: 0x2B323D), Color(hex: 0x485160)]
            case .drizzle, .rain: return [Color(hex: 0x151B28), Color(hex: 0x2B3647)]
            case .storm:   return [Color(hex: 0x0E121B), Color(hex: 0x252C3A)]
            case .snow:    return [Color(hex: 0x2A3345), Color(hex: 0x4D5B72)]
            }
        }
    }

    // MARK: éléments

    private func sunOrMoon(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        let c = CGPoint(x: size.width * 0.84, y: size.height * 0.26)
        if isDay {
            let glow = 70 + 6 * sin(t * 1.2)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - glow, y: c.y - glow, width: glow * 2, height: glow * 2)),
                     with: .radialGradient(Gradient(colors: [Color.yellow.opacity(0.45), .clear]),
                                           center: c, startRadius: 0, endRadius: glow))
            let rot = t * 0.25
            for i in 0..<12 {
                let a = rot + Double(i) * .pi / 6
                var p = Path()
                p.move(to: CGPoint(x: c.x + cos(a) * 26, y: c.y + sin(a) * 26))
                p.addLine(to: CGPoint(x: c.x + cos(a) * (36 + (i % 2 == 0 ? 6 : 0)), y: c.y + sin(a) * (36 + (i % 2 == 0 ? 6 : 0))))
                ctx.stroke(p, with: .color(Color.yellow.opacity(0.85)), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 19, y: c.y - 19, width: 38, height: 38)),
                     with: .linearGradient(Gradient(colors: [Color(hex: 0xFFE066), Color(hex: 0xFF9F0A)]),
                                           startPoint: CGPoint(x: c.x - 19, y: c.y - 19),
                                           endPoint: CGPoint(x: c.x + 19, y: c.y + 19)))
        } else {
            let moon = CGRect(x: c.x - 20, y: c.y - 20, width: 40, height: 40)
            ctx.drawLayer { l in
                l.fill(Path(ellipseIn: moon), with: .color(Color(hex: 0xF2F2F7)))
                l.blendMode = .destinationOut
                l.fill(Path(ellipseIn: moon.offsetBy(dx: 12, dy: -7)), with: .color(.black))
            }
        }
    }

    private func stars(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        for i in 0..<14 {
            let x = rnd(i, 1) * size.width
            let y = rnd(i, 2) * size.height * 0.6
            let tw = 0.35 + 0.65 * abs(sin(t * (0.8 + rnd(i, 3)) + Double(i)))
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: 2, height: 2)), with: .color(.white.opacity(tw * 0.8)))
        }
    }

    private func cloud(_ ctx: inout GraphicsContext, x: Double, y: Double, scale s: Double, color: Color) {
        let parts: [CGRect] = [
            CGRect(x: 0, y: 14, width: 60, height: 26),
            CGRect(x: 10, y: 2, width: 30, height: 30),
            CGRect(x: 28, y: 8, width: 34, height: 30),
            CGRect(x: -10, y: 20, width: 40, height: 20)
        ]
        for r in parts {
            let rr = CGRect(x: x + r.minX * s, y: y + r.minY * s, width: r.width * s, height: r.height * s)
            ctx.fill(Path(ellipseIn: rr), with: .color(color))
        }
    }

    private func clouds(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, count: Int, dark: Bool) {
        let base: Color = dark ? Color(hex: 0x8E9AAF) : .white
        ctx.drawLayer { l in
            l.addFilter(.blur(radius: 5))
            for i in 0..<count {
                let speed = 5 + rnd(i, 4) * 7
                let span = size.width + 240
                let x = (frac((rnd(i, 5) * span + t * speed) / span)) * span - 120
                let y = size.height * (0.06 + 0.5 * rnd(i, 6))
                let s = 1.2 + rnd(i, 7) * 1.1
                cloud(&l, x: x, y: y, scale: s, color: base.opacity(dark ? 0.6 : 0.5))
            }
        }
    }

    private func rain(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double, count: Int, length: Double, speed: Double) {
        for i in 0..<count {
            let x = rnd(i, 8) * size.width
            let p = frac(rnd(i, 9) + t * speed * (0.55 + rnd(i, 10) * 0.6))
            let y = p * (size.height + length) - length
            var path = Path()
            path.move(to: CGPoint(x: x, y: y))
            path.addLine(to: CGPoint(x: x - 2.5, y: y + length))
            ctx.stroke(path, with: .color(Color(hex: 0xBFE6FF).opacity(0.55)), style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
        }
    }

    private func snow(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        for i in 0..<36 {
            let r = 1.5 + rnd(i, 11) * 2.2
            let p = frac(rnd(i, 12) + t * (0.05 + rnd(i, 13) * 0.07))
            let x = rnd(i, 14) * size.width + sin(t * 0.8 + Double(i)) * 8
            let y = p * (size.height + 10) - 5
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.85)))
        }
    }

    private func fog(_ ctx: inout GraphicsContext, _ size: CGSize, _ t: Double) {
        for i in 0..<4 {
            let w = size.width * 0.9
            let x = sin(t * 0.15 + Double(i) * 1.7) * 30 - 30 + Double(i) * 20
            let y = size.height * (0.25 + 0.17 * Double(i))
            ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: w, height: 26)),
                     with: .color(.white.opacity(0.16)))
        }
    }
}
