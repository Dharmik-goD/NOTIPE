import AppKit

/// Generates a seamless sheet of paper texture: mottled colour (warm and cool patches),
/// fine grain, coloured fibres and dark specks, so the paper never reads as flat colour.
/// Each tone is made once and cached.
enum PaperGrain {
    /// Tile size in pixels; drawn at half that in points so it is sharp on Retina.
    private static let pixels = 1024
    private static var cache: [PaperTone: NSImage] = [:]
    private static let lock = NSLock()

    static func image(for tone: PaperTone) -> NSImage {
        lock.lock()
        defer { lock.unlock() }
        if let cached = cache[tone] { return cached }
        let made = make(tone: tone)
        cache[tone] = made
        return made
    }

    /// Builds every tone off the main thread so the first window opens without a pause.
    static func warmUp() {
        DispatchQueue.global(qos: .userInitiated).async {
            for tone in PaperTone.allCases { _ = image(for: tone) }
        }
    }

    private static func base(_ tone: PaperTone) -> (Float, Float, Float) {
        switch tone {
        case .cream: return (0.918, 0.894, 0.846)
        case .ivory: return (0.955, 0.940, 0.905)
        case .grey: return (0.862, 0.855, 0.835)
        case .kraft: return (0.78, 0.66, 0.5)
        case .airmail: return (0.88, 0.91, 0.94)
        }
    }

    private static func make(tone: PaperTone) -> NSImage {
        let size = pixels
        var rng = SeededGenerator(seed: 7 + UInt64(PaperTone.allCases.firstIndex(of: tone) ?? 0))

        // Tileable value noise: random lattices whose edges wrap around.
        func lattice(_ period: Int) -> [Float] {
            (0..<(period * period)).map { _ in Float.random(in: -1...1, using: &rng) }
        }
        func sample(_ grid: [Float], _ period: Int, _ x: Float, _ y: Float) -> Float {
            let fx = x * Float(period), fy = y * Float(period)
            let x0 = Int(fx), y0 = Int(fy)
            let tx = fx - Float(x0), ty = fy - Float(y0)
            let sx = tx * tx * (3 - 2 * tx), sy = ty * ty * (3 - 2 * ty)
            let x1 = (x0 + 1) % period, y1 = (y0 + 1) % period
            let a = grid[(y0 % period) * period + x0 % period], b = grid[(y0 % period) * period + x1]
            let c = grid[y1 * period + x0 % period], d = grid[y1 * period + x1]
            return (a + (b - a) * sx) + ((c + (d - c) * sx) - (a + (b - a) * sx)) * sy
        }

        let mottleOctaves: [(period: Int, amp: Float)] = [(3, 0.45), (6, 0.28), (12, 0.16), (24, 0.08), (48, 0.05), (96, 0.03)]
        let mottle = mottleOctaves.map { (lattice($0.period), $0.period, $0.amp) }
        let hueOctaves: [(period: Int, amp: Float)] = [(2, 0.6), (5, 0.3), (11, 0.15)]
        let hue = hueOctaves.map { (lattice($0.period), $0.period, $0.amp) }

        let (r0, g0, b0) = base(tone)
        var data = [UInt8](repeating: 255, count: size * size * 4)
        for py in 0..<size {
            let y = Float(py) / Float(size)
            for px in 0..<size {
                let x = Float(px) / Float(size)
                var m: Float = 0
                for (grid, period, amp) in mottle { m += sample(grid, period, x, y) * amp }
                var h: Float = 0
                for (grid, period, amp) in hue { h += sample(grid, period, x, y) * amp }
                let grain = Float.random(in: -1...1, using: &rng)
                // Light and dark patches, plus a warm/cool drift across the sheet.
                let light = 1 + m * 0.055 + grain * 0.016
                let r = (r0 + h * 0.018) * light
                let g = (g0 + h * 0.004) * light
                let b = (b0 - h * 0.026) * light
                let i = (py * size + px) * 4
                data[i] = UInt8(max(0, min(255, r * 255)))
                data[i + 1] = UInt8(max(0, min(255, g * 255)))
                data[i + 2] = UInt8(max(0, min(255, b * 255)))
            }
        }

        guard let context = CGContext(
            data: &data, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return NSImage(size: NSSize(width: size / 2, height: size / 2)) }

        let S = CGFloat(size)
        /// Draws a mark at its place and, near an edge, again on the far side so the tile wraps.
        func wrapped(_ x: CGFloat, _ y: CGFloat, reach: CGFloat, draw: (CGFloat, CGFloat) -> Void) {
            for dx in [-S, 0, S] where x + dx > -reach && x + dx < S + reach {
                for dy in [-S, 0, S] where y + dy > -reach && y + dy < S + reach {
                    draw(x + dx, y + dy)
                }
            }
        }

        // Fibres: short curved hairs in brown, pale and the odd blue or red thread.
        let fibreColours: [(CGFloat, CGFloat, CGFloat, ClosedRange<CGFloat>)] = [
            (0.35, 0.27, 0.18, 0.06...0.16),
            (0.35, 0.27, 0.18, 0.06...0.16),
            (1, 1, 1, 0.18...0.35),
            (1, 1, 1, 0.18...0.35),
            (0.3, 0.38, 0.6, 0.06...0.12),
            (0.6, 0.3, 0.28, 0.05...0.1),
        ]
        context.setLineCap(.round)
        for _ in 0..<1400 {
            let x = CGFloat.random(in: 0..<S, using: &rng), y = CGFloat.random(in: 0..<S, using: &rng)
            let length = CGFloat.random(in: 5...26, using: &rng)
            let angle = CGFloat.random(in: 0...(2 * .pi), using: &rng)
            let bend = CGFloat.random(in: -0.9...0.9, using: &rng)
            let colour = fibreColours[Int.random(in: 0..<fibreColours.count, using: &rng)]
            let alpha = CGFloat.random(in: colour.3, using: &rng)
            let width = CGFloat.random(in: 0.5...1.4, using: &rng)
            wrapped(x, y, reach: length) { ox, oy in
                context.setStrokeColor(red: colour.0, green: colour.1, blue: colour.2, alpha: alpha)
                context.setLineWidth(width)
                context.move(to: CGPoint(x: ox, y: oy))
                context.addQuadCurve(
                    to: CGPoint(x: ox + cos(angle) * length, y: oy + sin(angle) * length),
                    control: CGPoint(x: ox + cos(angle + bend) * length / 2, y: oy + sin(angle + bend) * length / 2)
                )
                context.strokePath()
            }
        }

        // Dark specks and a few pale inclusions.
        for _ in 0..<420 {
            let x = CGFloat.random(in: 0..<S, using: &rng), y = CGFloat.random(in: 0..<S, using: &rng)
            let dark = Double.random(in: 0...1, using: &rng) < 0.8
            let r = CGFloat.random(in: dark ? 0.8...2.6 : 1.5...4, using: &rng)
            let alpha = CGFloat.random(in: dark ? 0.25...0.75 : 0.25...0.5, using: &rng)
            let squash = CGFloat.random(in: 0.55...1, using: &rng)
            wrapped(x, y, reach: r * 2) { ox, oy in
                if dark {
                    context.setFillColor(red: 0.2, green: 0.16, blue: 0.12, alpha: alpha)
                } else {
                    context.setFillColor(red: 1, green: 0.99, blue: 0.96, alpha: alpha)
                }
                context.fillEllipse(in: CGRect(x: ox - r, y: oy - r * squash, width: r * 2, height: r * 2 * squash))
            }
        }

        guard let cgImage = context.makeImage() else { return NSImage() }
        return NSImage(cgImage: cgImage, size: NSSize(width: size / 2, height: size / 2))
    }
}
