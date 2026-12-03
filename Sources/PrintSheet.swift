import UIKit

/// Lays out copies of a passport photo on a standard 4 × 6 inch print (300 DPI),
/// with cutting guides and generous spacing so photos are not cut by accident.
enum PrintSheet {
    static let shortMM = 101.6   // 4 in
    static let longMM = 152.4    // 6 in
    /// Space between photos, so each one can be cut out cleanly.
    static let gapMM = 4.0
    /// Margin kept clear at the paper edge (printers and kiosks may trim it).
    static let marginMM = 3.0
    static let dpi = 300.0

    struct Layout: Equatable {
        let landscape: Bool
        let cols: Int
        let rows: Int
    }

    /// The largest grid that fits a sheet of the given size.
    private static func maxGrid(_ spec: PhotoSpec, sheetW: Double, sheetH: Double) -> (cols: Int, rows: Int) {
        let cols = Int((sheetW - 2 * marginMM + gapMM) / (spec.widthMM + gapMM))
        let rows = Int((sheetH - 2 * marginMM + gapMM) / (spec.heightMM + gapMM))
        return (max(cols, 0), max(rows, 0))
    }

    /// The most photos of this size that fit on one 4 × 6 sheet.
    static func maxCount(for spec: PhotoSpec) -> Int {
        let p = maxGrid(spec, sheetW: shortMM, sheetH: longMM)
        let l = maxGrid(spec, sheetW: longMM, sheetH: shortMM)
        return max(1, max(p.cols * p.rows, l.cols * l.rows))
    }

    /// Choices offered to the user: 1 up to the maximum that fits.
    static func countOptions(for spec: PhotoSpec) -> [Int] {
        Array(1...maxCount(for: spec))
    }

    /// Two per sheet by default: easy to cut, and what most passport offices ask for.
    static func defaultCount(for spec: PhotoSpec) -> Int {
        min(2, maxCount(for: spec))
    }

    /// The tightest grid holding `count` photos, portrait sheet preferred.
    static func layout(for spec: PhotoSpec, count: Int) -> Layout {
        let n = min(max(count, 1), maxCount(for: spec))
        var best: (Layout, Int)?
        for landscape in [false, true] {
            let (w, h) = landscape ? (longMM, shortMM) : (shortMM, longMM)
            let g = maxGrid(spec, sheetW: w, sheetH: h)
            guard g.cols > 0, g.rows > 0 else { continue }
            for cols in 1...g.cols {
                let rows = Int((Double(n) / Double(cols)).rounded(.up))
                guard rows <= g.rows else { continue }
                let cells = cols * rows
                if best == nil || cells < best!.1 {
                    best = (Layout(landscape: landscape, cols: cols, rows: rows), cells)
                }
            }
        }
        return best?.0 ?? Layout(landscape: false, cols: 1, rows: 1)
    }

    private static func px(_ mm: Double) -> CGFloat { CGFloat((mm / 25.4 * dpi).rounded()) }

    /// Renders a 1200 × 1800 px (or 1800 × 1200 px) sheet with `count` copies of `photo`.
    static func render(photo: UIImage, spec: PhotoSpec, count: Int) -> UIImage {
        let layout = layout(for: spec, count: count)
        let n = min(max(count, 1), layout.cols * layout.rows)
        let sheet = layout.landscape
            ? CGSize(width: px(longMM), height: px(shortMM))
            : CGSize(width: px(shortMM), height: px(longMM))
        let photoW = spec.pixelSize.width
        let photoH = spec.pixelSize.height
        let gap = px(gapMM)

        let blockW = CGFloat(layout.cols) * photoW + CGFloat(layout.cols - 1) * gap
        let blockH = CGFloat(layout.rows) * photoH + CGFloat(layout.rows - 1) * gap
        let originX = ((sheet.width - blockW) / 2).rounded()
        let originY = ((sheet.height - blockH) / 2).rounded()

        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: sheet, format: format).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: sheet))

            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor(white: 0.72, alpha: 1).cgColor)
            cg.setLineWidth(2)
            cg.setLineDash(phase: 0, lengths: [12, 8])

            for i in 0..<n {
                let col = i % layout.cols
                let row = i / layout.cols
                let rect = CGRect(
                    x: originX + CGFloat(col) * (photoW + gap),
                    y: originY + CGFloat(row) * (photoH + gap),
                    width: photoW, height: photoH
                )
                photo.draw(in: rect)
                // Dashed cutting guide just outside the photo edge.
                cg.stroke(rect.insetBy(dx: -3, dy: -3))
            }
        }
    }
}
