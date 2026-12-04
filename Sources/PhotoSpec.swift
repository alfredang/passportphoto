import CoreGraphics
import Foundation

/// A passport / ID photo specification for a specific country.
///
/// Output pixel size is computed from the physical size at 300 DPI, which is the
/// standard print resolution accepted by passport / visa authorities.
struct PhotoSpec: Identifiable, Hashable {
    let id: String           // ISO-ish country code
    let country: String      // "Singapore"
    let flag: String         // "🇸🇬"
    /// Physical width in millimetres.
    let widthMM: Double
    /// Physical height in millimetres.
    let heightMM: Double
    /// Target fraction of the photo height that the head (chin → crown) should fill.
    let headHeightFraction: Double
    /// Vertical position of the eye line measured from the bottom, as a fraction of height.
    let eyeLineFromBottom: Double
    /// Whether the authority accepts digitally edited photos (e.g. a replaced background).
    var editPolicy: EditPolicy = .strict
    /// The background the authority asks for, e.g. "plain white".
    var backgroundRule: String = "plain white"
    /// Official photo rules, shown on the result screen.
    var rulesURL: URL? = nil

    enum EditPolicy: Hashable {
        /// Only cropping and resizing are allowed: no background replacement or retouching.
        case strict
        /// Background replacement is accepted.
        case allowed
    }

    var allowsBackgroundReplacement: Bool { editPolicy == .allowed }

    private static let dpi: Double = 300
    private static let mmPerInch: Double = 25.4

    var displayName: String { "\(flag)  \(country)" }

    /// Human-readable physical dimensions, e.g. "35 × 45 mm".
    var detail: String {
        let w = widthMM.rounded() == widthMM ? String(Int(widthMM)) : String(widthMM)
        let h = heightMM.rounded() == heightMM ? String(Int(heightMM)) : String(heightMM)
        return "\(w) × \(h) mm"
    }

    var pixelSize: CGSize {
        let w = (widthMM / Self.mmPerInch) * Self.dpi
        let h = (heightMM / Self.mmPerInch) * Self.dpi
        return CGSize(width: w.rounded(), height: h.rounded())
    }

    var aspectRatio: CGFloat { CGFloat(widthMM / heightMM) }

    // MARK: Country specs

    static let singapore = PhotoSpec(id: "SG", country: "Singapore", flag: "🇸🇬",
        widthMM: 35, heightMM: 45, headHeightFraction: 0.72, eyeLineFromBottom: 0.55,
        editPolicy: .strict, backgroundRule: "plain white",
        rulesURL: URL(string: "https://www.ica.gov.sg/photo-guidelines"))

    static let unitedStates = PhotoSpec(id: "US", country: "United States", flag: "🇺🇸",
        widthMM: 51, heightMM: 51, headHeightFraction: 0.60, eyeLineFromBottom: 0.58,
        editPolicy: .strict, backgroundRule: "plain white or off-white",
        rulesURL: URL(string: "https://travel.state.gov/en/passports/apply/help/photos.html"))

    static let unitedKingdom = PhotoSpec(id: "GB", country: "United Kingdom", flag: "🇬🇧",
        widthMM: 35, heightMM: 45, headHeightFraction: 0.72, eyeLineFromBottom: 0.55,
        editPolicy: .strict, backgroundRule: "plain cream or light grey",
        rulesURL: URL(string: "https://www.gov.uk/photos-for-passports"))

    static let schengen = PhotoSpec(id: "EU", country: "EU / Schengen", flag: "🇪🇺",
        widthMM: 35, heightMM: 45, headHeightFraction: 0.78, eyeLineFromBottom: 0.52,
        editPolicy: .strict, backgroundRule: "plain light-coloured")

    static let australia = PhotoSpec(id: "AU", country: "Australia", flag: "🇦🇺",
        widthMM: 35, heightMM: 45, headHeightFraction: 0.72, eyeLineFromBottom: 0.55,
        editPolicy: .strict, backgroundRule: "plain white or light grey")

    static let canada = PhotoSpec(id: "CA", country: "Canada", flag: "🇨🇦",
        widthMM: 50, heightMM: 70, headHeightFraction: 0.45, eyeLineFromBottom: 0.55,
        editPolicy: .strict, backgroundRule: "plain white or light-coloured")

    static let india = PhotoSpec(id: "IN", country: "India", flag: "🇮🇳",
        widthMM: 35, heightMM: 45, headHeightFraction: 0.72, eyeLineFromBottom: 0.55,
        editPolicy: .allowed, backgroundRule: "plain white")

    static let china = PhotoSpec(id: "CN", country: "China", flag: "🇨🇳",
        widthMM: 33, heightMM: 48, headHeightFraction: 0.70, eyeLineFromBottom: 0.55,
        editPolicy: .allowed, backgroundRule: "plain white")

    static let japan = PhotoSpec(id: "JP", country: "Japan", flag: "🇯🇵",
        widthMM: 35, heightMM: 45, headHeightFraction: 0.72, eyeLineFromBottom: 0.55,
        editPolicy: .allowed, backgroundRule: "plain, light-coloured")

    static let malaysia = PhotoSpec(id: "MY", country: "Malaysia", flag: "🇲🇾",
        widthMM: 35, heightMM: 50, headHeightFraction: 0.70, eyeLineFromBottom: 0.55,
        editPolicy: .allowed, backgroundRule: "plain white")

    /// All supported countries, Singapore first (default).
    static let all: [PhotoSpec] = [
        .singapore, .unitedStates, .unitedKingdom, .schengen, .australia,
        .canada, .india, .china, .japan, .malaysia
    ]

    static let `default`: PhotoSpec = .singapore
}
