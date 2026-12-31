import UIKit

/// Draws every icon in the app with Core Graphics and UIBezierPath, so the app ships with
/// zero image assets. Icons are template images: set `tintColor` on the image view or
/// button that shows them. `artworkPlaceholder` is returned already colored.
enum IconRenderer {

    // MARK: - Playback icons (template images)

    /// Right-pointing play triangle.
    static func play(size: CGFloat) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setFill()
            UIColor.white.setStroke()
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0.33 * s, y: 0.20 * s))
            path.addLine(to: CGPoint(x: 0.33 * s, y: 0.80 * s))
            path.addLine(to: CGPoint(x: 0.81 * s, y: 0.50 * s))
            path.close()
            path.lineJoinStyle = .round
            path.lineWidth = 0.08 * s
            path.fill()
            path.stroke()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Two rounded pause bars.
    static func pause(size: CGFloat) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setFill()
            let barWidth = 0.17 * s
            let barHeight = 0.60 * s
            let corner = 0.055 * s
            let left = UIBezierPath(roundedRect: CGRect(x: 0.27 * s, y: 0.20 * s, width: barWidth, height: barHeight),
                                    cornerRadius: corner)
            let right = UIBezierPath(roundedRect: CGRect(x: 0.56 * s, y: 0.20 * s, width: barWidth, height: barHeight),
                                     cornerRadius: corner)
            left.fill()
            right.fill()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Skip-forward icon: triangle pointing right plus a bar on the right.
    static func next(size: CGFloat) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setFill()
            UIColor.white.setStroke()
            let bar = UIBezierPath(roundedRect: CGRect(x: 0.69 * s, y: 0.22 * s, width: 0.11 * s, height: 0.56 * s),
                                   cornerRadius: 0.04 * s)
            bar.fill()
            let triangle = UIBezierPath()
            triangle.move(to: CGPoint(x: 0.18 * s, y: 0.22 * s))
            triangle.addLine(to: CGPoint(x: 0.62 * s, y: 0.50 * s))
            triangle.addLine(to: CGPoint(x: 0.18 * s, y: 0.78 * s))
            triangle.close()
            triangle.lineJoinStyle = .round
            triangle.lineWidth = 0.07 * s
            triangle.fill()
            triangle.stroke()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Skip-back icon: bar on the left plus a triangle pointing left.
    static func previous(size: CGFloat) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setFill()
            UIColor.white.setStroke()
            let bar = UIBezierPath(roundedRect: CGRect(x: 0.20 * s, y: 0.22 * s, width: 0.11 * s, height: 0.56 * s),
                                   cornerRadius: 0.04 * s)
            bar.fill()
            let triangle = UIBezierPath()
            triangle.move(to: CGPoint(x: 0.82 * s, y: 0.22 * s))
            triangle.addLine(to: CGPoint(x: 0.82 * s, y: 0.78 * s))
            triangle.addLine(to: CGPoint(x: 0.38 * s, y: 0.50 * s))
            triangle.close()
            triangle.lineJoinStyle = .round
            triangle.lineWidth = 0.07 * s
            triangle.fill()
            triangle.stroke()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Two crossing arrows.
    static func shuffle(size: CGFloat) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setStroke()
            UIColor.white.setFill()

            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0.14 * s, y: 0.31 * s))
            path.addLine(to: CGPoint(x: 0.32 * s, y: 0.31 * s))
            path.addCurve(to: CGPoint(x: 0.66 * s, y: 0.69 * s),
                          controlPoint1: CGPoint(x: 0.46 * s, y: 0.31 * s),
                          controlPoint2: CGPoint(x: 0.52 * s, y: 0.69 * s))
            path.addLine(to: CGPoint(x: 0.78 * s, y: 0.69 * s))

            path.move(to: CGPoint(x: 0.14 * s, y: 0.69 * s))
            path.addLine(to: CGPoint(x: 0.32 * s, y: 0.69 * s))
            path.addCurve(to: CGPoint(x: 0.66 * s, y: 0.31 * s),
                          controlPoint1: CGPoint(x: 0.46 * s, y: 0.69 * s),
                          controlPoint2: CGPoint(x: 0.52 * s, y: 0.31 * s))
            path.addLine(to: CGPoint(x: 0.78 * s, y: 0.31 * s))

            path.lineWidth = 0.075 * s
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.stroke()

            drawArrowHead(tipX: 0.90, y: 0.69, scale: s)
            drawArrowHead(tipX: 0.90, y: 0.31, scale: s)
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    /// Repeat loop (Repeat All).
    static func repeatAll(size: CGFloat) -> UIImage {
        return repeatImage(size: size, showsOne: false)
    }

    /// Repeat loop with a "1" in the middle (Repeat One).
    static func repeatOne(size: CGFloat) -> UIImage {
        return repeatImage(size: size, showsOne: true)
    }

    /// Downward chevron used to close the Now Playing sheet.
    static func chevronDown(size: CGFloat) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setStroke()
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0.22 * s, y: 0.36 * s))
            path.addLine(to: CGPoint(x: 0.50 * s, y: 0.64 * s))
            path.addLine(to: CGPoint(x: 0.78 * s, y: 0.36 * s))
            path.lineWidth = 0.085 * s
            path.lineCapStyle = .round
            path.lineJoinStyle = .round
            path.stroke()
        }
        return image.withRenderingMode(.alwaysTemplate)
    }

    // MARK: - Artwork placeholder (colored image)

    /// A music-note placeholder shown when a track has no embedded artwork.
    /// Returned as a normal colored image, not a template image.
    static func artworkPlaceholder(size: CGFloat, color: UIColor) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: format)
        return renderer.image { _ in
            color.setFill()
            // Note heads.
            UIBezierPath(ovalIn: CGRect(x: 0.18 * size, y: 0.60 * size, width: 0.24 * size, height: 0.20 * size)).fill()
            UIBezierPath(ovalIn: CGRect(x: 0.56 * size, y: 0.52 * size, width: 0.24 * size, height: 0.20 * size)).fill()
            // Stems.
            UIBezierPath(rect: CGRect(x: 0.37 * size, y: 0.24 * size, width: 0.055 * size, height: 0.44 * size)).fill()
            UIBezierPath(rect: CGRect(x: 0.75 * size, y: 0.16 * size, width: 0.055 * size, height: 0.44 * size)).fill()
            // Beam.
            let beam = UIBezierPath()
            beam.move(to: CGPoint(x: 0.37 * size, y: 0.24 * size))
            beam.addLine(to: CGPoint(x: 0.805 * size, y: 0.14 * size))
            beam.addLine(to: CGPoint(x: 0.805 * size, y: 0.26 * size))
            beam.addLine(to: CGPoint(x: 0.37 * size, y: 0.36 * size))
            beam.close()
            beam.fill()
        }
    }

    // MARK: - Private drawing helpers

    private static func render(size: CGFloat, draw: (CGFloat) -> Void) -> UIImage {
        let format = UIGraphicsImageRendererFormat.default()
        format.opaque = false
        format.scale = UIScreen.main.scale
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size), format: format)
        return renderer.image { _ in
            draw(size)
        }
    }

    private static func drawArrowHead(tipX: CGFloat, y: CGFloat, scale s: CGFloat) {
        UIColor.white.setFill()
        UIColor.white.setStroke()
        let head = UIBezierPath()
        head.move(to: CGPoint(x: (tipX - 0.16) * s, y: (y - 0.105) * s))
        head.addLine(to: CGPoint(x: tipX * s, y: y * s))
        head.addLine(to: CGPoint(x: (tipX - 0.16) * s, y: (y + 0.105) * s))
        head.close()
        head.lineJoinStyle = .round
        head.lineWidth = 0.03 * s
        head.fill()
        head.stroke()
    }

    /// Draws an open rounded-rectangle loop with an arrowhead on the top edge,
    /// optionally with a centered "1" for Repeat One.
    private static func repeatImage(size: CGFloat, showsOne: Bool) -> UIImage {
        let image = render(size: size) { s in
            UIColor.white.setStroke()
            UIColor.white.setFill()

            let left = 0.17 * s
            let right = 0.83 * s
            let top = 0.27 * s
            let bottom = 0.73 * s
            let radius = 0.15 * s
            let halfPi = CGFloat.pi / 2

            // The loop starts after a gap in the top edge and runs clockwise,
            // ending at the top-left corner arc feeding the arrowhead.
            let path = UIBezierPath()
            path.move(to: CGPoint(x: 0.56 * s, y: top))
            path.addLine(to: CGPoint(x: right - radius, y: top))
            path.addArc(withCenter: CGPoint(x: right - radius, y: top + radius),
                        radius: radius, startAngle: -halfPi, endAngle: 0, clockwise: true)
            path.addLine(to: CGPoint(x: right, y: bottom - radius))
            path.addArc(withCenter: CGPoint(x: right - radius, y: bottom - radius),
                        radius: radius, startAngle: 0, endAngle: halfPi, clockwise: true)
            path.addLine(to: CGPoint(x: left + radius, y: bottom))
            path.addArc(withCenter: CGPoint(x: left + radius, y: bottom - radius),
                        radius: radius, startAngle: halfPi, endAngle: CGFloat.pi, clockwise: true)
            path.addLine(to: CGPoint(x: left, y: top + radius))
            path.addArc(withCenter: CGPoint(x: left + radius, y: top + radius),
                        radius: radius, startAngle: CGFloat.pi, endAngle: 3 * halfPi, clockwise: true)
            path.lineWidth = 0.075 * s
            path.lineJoinStyle = .round
            path.lineCapStyle = .butt
            path.stroke()

            // Arrowhead pointing right, sitting in the gap of the top edge.
            let head = UIBezierPath()
            head.move(to: CGPoint(x: 0.30 * s, y: top - 0.105 * s))
            head.addLine(to: CGPoint(x: 0.50 * s, y: top))
            head.addLine(to: CGPoint(x: 0.30 * s, y: top + 0.105 * s))
            head.close()
            head.lineJoinStyle = .round
            head.lineWidth = 0.02 * s
            head.fill()
            head.stroke()

            if showsOne {
                let attributes: [NSAttributedStringKey: Any] = [
                    .font: UIFont.systemFont(ofSize: 0.34 * s, weight: .bold),
                    .foregroundColor: UIColor.white
                ]
                let text = "1" as NSString
                let textSize = text.size(withAttributes: attributes)
                let origin = CGPoint(x: (s - textSize.width) / 2, y: (s - textSize.height) / 2)
                text.draw(at: origin, withAttributes: attributes)
            }
        }
        return image.withRenderingMode(.alwaysTemplate)
    }
}
