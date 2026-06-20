import CoreGraphics
import Foundation

/// A passport / ID photo specification.
///
/// Output pixel size is computed from the physical size at 300 DPI, which is the
/// standard print resolution accepted by passport / visa authorities.
struct PhotoSpec: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    /// Physical width in millimetres.
    let widthMM: Double
    /// Physical height in millimetres.
    let heightMM: Double
    /// Target fraction of the photo height that the head (chin → crown) should fill.
    let headHeightFraction: Double
    /// Vertical position of the eye line measured from the bottom, as a fraction of height.
    let eyeLineFromBottom: Double

    private static let dpi: Double = 300
    private static let mmPerInch: Double = 25.4

    var pixelSize: CGSize {
        let w = (widthMM / Self.mmPerInch) * Self.dpi
        let h = (heightMM / Self.mmPerInch) * Self.dpi
        return CGSize(width: w.rounded(), height: h.rounded())
    }

    var aspectRatio: CGFloat { CGFloat(widthMM / heightMM) }

    static let usPassport = PhotoSpec(
        id: "us",
        name: "US Passport",
        detail: "2 × 2 in · 51 × 51 mm",
        widthMM: 51, heightMM: 51,
        headHeightFraction: 0.60,
        eyeLineFromBottom: 0.58
    )

    static let icao = PhotoSpec(
        id: "icao",
        name: "Passport / Visa",
        detail: "35 × 45 mm (ICAO)",
        widthMM: 35, heightMM: 45,
        headHeightFraction: 0.72,
        eyeLineFromBottom: 0.55
    )

    static let usVisa = PhotoSpec(
        id: "schengen",
        name: "Schengen Visa",
        detail: "35 × 45 mm",
        widthMM: 35, heightMM: 45,
        headHeightFraction: 0.75,
        eyeLineFromBottom: 0.52
    )

    static let all: [PhotoSpec] = [.usPassport, .icao, .usVisa]
}
