import CoreGraphics
import UIKit
import Vision

/// One line of the photo check shown on the result screen.
struct PhotoCheck: Identifiable, Hashable {
    enum Status: Int, Hashable { case pass, warn, fail }

    let id: String
    let title: String
    let detail: String
    let status: Status
}

/// A finished passport photo plus the checks run on it.
struct ProcessedPhoto {
    let image: UIImage
    let checks: [PhotoCheck]

    var worstStatus: PhotoCheck.Status {
        checks.map(\.status).max(by: { $0.rawValue < $1.rawValue }) ?? .pass
    }
}

/// What the face detector found in the source photo (top-left pixel coordinates).
struct FaceInfo {
    var faceCount = 0
    var faceRect: CGRect?
    var rollDegrees: Double?
    var yawDegrees: Double?
    var pitchDegrees: Double?
    /// Eye opening (height / width), smallest of both eyes. About 0.25-0.4 when open.
    var eyeOpenness: Double?
    /// Inner-lip opening (height / width). Near 0 when the mouth is closed.
    var mouthOpenness: Double?

    /// Detects faces, head pose and landmarks in an upright image.
    static func detect(in cgImage: CGImage) -> FaceInfo {
        let W = CGFloat(cgImage.width)
        let H = CGFloat(cgImage.height)
        let rects = VNDetectFaceRectanglesRequest()
        let landmarks = VNDetectFaceLandmarksRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])
        try? handler.perform([rects, landmarks])

        var info = FaceInfo()
        let faces = rects.results ?? []
        info.faceCount = faces.count
        guard let face = faces.max(by: { area($0) < area($1) }) else { return info }

        let bb = face.boundingBox
        info.faceRect = CGRect(x: bb.minX * W, y: (1 - bb.maxY) * H, width: bb.width * W, height: bb.height * H)
        info.rollDegrees = face.roll.map { $0.doubleValue * 180 / .pi }
        info.yawDegrees = face.yaw.map { $0.doubleValue * 180 / .pi }
        if #available(iOS 15.0, *) {
            info.pitchDegrees = face.pitch.map { $0.doubleValue * 180 / .pi }
        }

        // Landmarks of the same (largest) face.
        if let lm = (landmarks.results ?? []).max(by: { area($0) < area($1) })?.landmarks {
            let eyes = [lm.leftEye, lm.rightEye].compactMap { $0 }.map { openness(of: $0) }
            if eyes.count == 2 { info.eyeOpenness = eyes.min() }
            if let lips = lm.innerLips { info.mouthOpenness = openness(of: lips) }
        }
        return info
    }

    private static func area(_ o: VNFaceObservation) -> CGFloat {
        o.boundingBox.width * o.boundingBox.height
    }

    /// Opening of a landmark region: its thickness across its own long axis divided by its
    /// length, so a tilted head does not make the eyes or mouth look more open.
    private static func openness(of region: VNFaceLandmarkRegion2D) -> Double {
        let pts = region.normalizedPoints.map { (x: Double($0.x), y: Double($0.y)) }
        guard pts.count >= 3 else { return 0 }
        var best = (0, 0), longest = 0.0
        for i in 0..<pts.count {
            for j in (i + 1)..<pts.count {
                let d = hypot(pts[j].x - pts[i].x, pts[j].y - pts[i].y)
                if d > longest { longest = d; best = (i, j) }
            }
        }
        guard longest > 0 else { return 0 }
        // Unit vector perpendicular to the long axis.
        let ux = (pts[best.1].x - pts[best.0].x) / longest
        let uy = (pts[best.1].y - pts[best.0].y) / longest
        let across = pts.map { -uy * $0.x + ux * $0.y }
        return ((across.max() ?? 0) - (across.min() ?? 0)) / longest
    }
}

/// Brightness statistics of an image region, sampled at low resolution.
struct RegionStats {
    /// Mean luminance, 0 (black) to 1 (white).
    let mean: Double
    /// Standard deviation of luminance: low means plain and even.
    let spread: Double
    /// Mean colourfulness (max - min channel), 0 for neutral grey/white.
    let tint: Double

    static func measure(_ image: CGImage, rect: CGRect) -> RegionStats? {
        let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
        let r = rect.intersection(bounds).integral
        guard r.width >= 2, r.height >= 2, let crop = image.cropping(to: r) else { return nil }

        let side = 32
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let ctx = CGContext(data: &pixels, width: side, height: side, bitsPerComponent: 8,
                                  bytesPerRow: side * 4, space: CGColorSpaceCreateDeviceRGB(),
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        ctx.interpolationQuality = .medium
        ctx.draw(crop, in: CGRect(x: 0, y: 0, width: side, height: side))

        var lum = [Double]()
        lum.reserveCapacity(side * side)
        var tintSum = 0.0
        for i in stride(from: 0, to: pixels.count, by: 4) {
            let r = Double(pixels[i]) / 255, g = Double(pixels[i + 1]) / 255, b = Double(pixels[i + 2]) / 255
            lum.append(0.299 * r + 0.587 * g + 0.114 * b)
            tintSum += max(r, g, b) - min(r, g, b)
        }
        let mean = lum.reduce(0, +) / Double(lum.count)
        let variance = lum.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(lum.count)
        return RegionStats(mean: mean, spread: variance.squareRoot(), tint: tintSum / Double(lum.count))
    }
}

/// Turns the detector's measurements into the checklist shown to the user.
/// The checks are a guide: the passport authority makes the final decision.
enum PhotoChecker {
    static func checks(face: FaceInfo,
                       source: CGImage,
                       output: CGImage,
                       spec: PhotoSpec,
                       replacedBackground: Bool,
                       cropRect: CGRect,
                       placedRect: CGRect) -> [PhotoCheck] {
        var list: [PhotoCheck] = []

        // Digital editing.
        if replacedBackground {
            if spec.allowsBackgroundReplacement {
                list.append(PhotoCheck(id: "edit", title: "Background replaced with white",
                    detail: "Accepted for \(spec.country) photos.", status: .pass))
            } else {
                list.append(PhotoCheck(id: "edit", title: "Background was digitally replaced",
                    detail: "\(spec.country) does not accept digitally altered photos. Turn off \"Replace background with white\" and use a photo taken against a \(spec.backgroundRule) wall.",
                    status: .fail))
            }
        } else {
            list.append(PhotoCheck(id: "edit", title: "No digital edits",
                detail: "Your photo is only cropped and resized.", status: .pass))
        }

        // One face.
        switch face.faceCount {
        case 0:
            list.append(PhotoCheck(id: "face", title: "No face found",
                detail: "Make sure your whole face is clearly visible.", status: .fail))
            return list
        case 1:
            list.append(PhotoCheck(id: "face", title: "One face found", detail: "Only you are in the photo.", status: .pass))
        default:
            list.append(PhotoCheck(id: "face", title: "More than one face",
                detail: "Only you should be in the photo.", status: .warn))
        }

        // Head pose.
        let roll = abs(face.rollDegrees ?? 0)
        let yaw = abs(face.yawDegrees ?? 0)
        let pitch = abs(face.pitchDegrees ?? 0)
        if roll > 8 {
            list.append(PhotoCheck(id: "pose", title: "Head is tilted",
                detail: "Keep your head level, not tilted to one side.", status: .warn))
        } else if yaw > 10 || pitch > 15 {
            list.append(PhotoCheck(id: "pose", title: "Not facing the camera",
                detail: "Look straight at the camera with your chin level.", status: .warn))
        } else {
            list.append(PhotoCheck(id: "pose", title: "Facing the camera", detail: "Head straight and level.", status: .pass))
        }

        // Expression.
        if let eyes = face.eyeOpenness, eyes < 0.12 {
            list.append(PhotoCheck(id: "eyes", title: "Eyes may be closed",
                detail: "Keep both eyes open and looking at the camera.", status: .warn))
        } else if let mouth = face.mouthOpenness, mouth > 0.25 {
            list.append(PhotoCheck(id: "eyes", title: "Mouth may be open",
                detail: "Keep a neutral expression with your mouth closed.", status: .warn))
        } else if face.eyeOpenness != nil {
            list.append(PhotoCheck(id: "eyes", title: "Eyes open, neutral expression", detail: "", status: .pass))
        }

        // Framing and resolution.
        let sourceBounds = CGRect(x: 0, y: 0, width: source.width, height: source.height)
        let outside = !sourceBounds.insetBy(dx: -2, dy: -2).contains(cropRect)
        let shifted = abs(placedRect.minY - cropRect.minY) > cropRect.height * 0.04
            || abs(placedRect.minX - cropRect.minX) > cropRect.width * 0.04
        if !replacedBackground && (outside || shifted) {
            list.append(PhotoCheck(id: "frame", title: "Not enough space around your head",
                detail: "Step back from the camera so your head and the top of your shoulders fit with space above.",
                status: .warn))
        } else if cropRect.height < spec.pixelSize.height * 0.7 {
            list.append(PhotoCheck(id: "frame", title: "Low resolution",
                detail: "Move closer or use a sharper photo so it prints clearly.", status: .warn))
        } else {
            list.append(PhotoCheck(id: "frame", title: "Head size and position", detail: "Sized to \(spec.country) rules.", status: .pass))
        }

        // Lighting: compare the two halves of the face.
        if let f = face.faceRect {
            let inner = f.insetBy(dx: f.width * 0.15, dy: f.height * 0.2)
            let left = CGRect(x: inner.minX, y: inner.minY, width: inner.width / 2, height: inner.height)
            let right = left.offsetBy(dx: inner.width / 2, dy: 0)
            if let l = RegionStats.measure(source, rect: left), let r = RegionStats.measure(source, rect: right) {
                let darker = min(l.mean, r.mean), brighter = max(l.mean, r.mean)
                if (l.mean + r.mean) / 2 < 0.22 {
                    list.append(PhotoCheck(id: "light", title: "Face is too dark",
                        detail: "Use brighter, even light facing you.", status: .warn))
                } else if brighter > 0 && darker / brighter < 0.72 {
                    list.append(PhotoCheck(id: "light", title: "Uneven lighting",
                        detail: "One side of your face is in shadow. Face a window or a soft light.", status: .warn))
                } else {
                    list.append(PhotoCheck(id: "light", title: "Even lighting", detail: "No strong shadows on your face.", status: .pass))
                }
            }
        }

        // Background, sampled from the finished photo above and beside the head.
        if !replacedBackground {
            list.append(backgroundCheck(output, spec: spec))
        }
        return list
    }

    private static func backgroundCheck(_ image: CGImage, spec: PhotoSpec) -> PhotoCheck {
        let w = CGFloat(image.width), h = CGFloat(image.height)
        let regions = [
            CGRect(x: w * 0.03, y: h * 0.02, width: w * 0.94, height: h * 0.07),   // top band
            CGRect(x: w * 0.02, y: h * 0.05, width: w * 0.09, height: h * 0.38),   // left side
            CGRect(x: w * 0.89, y: h * 0.05, width: w * 0.09, height: h * 0.38),   // right side
        ].compactMap { RegionStats.measure(image, rect: $0) }
        guard !regions.isEmpty else {
            return PhotoCheck(id: "bg", title: "Background", detail: "Couldn't check the background.", status: .warn)
        }
        let means = regions.map(\.mean)
        let mean = means.reduce(0, +) / Double(means.count)
        let spread = regions.map(\.spread).max() ?? 0
        let range = (means.max() ?? 0) - (means.min() ?? 0)
        let tint = regions.map(\.tint).max() ?? 0
        let want = "Use a \(spec.backgroundRule) background."

        if mean < 0.55 {
            return PhotoCheck(id: "bg", title: "Background is too dark", detail: want, status: .fail)
        }
        if spread > 0.08 || range > 0.15 {
            return PhotoCheck(id: "bg", title: "Background isn't plain",
                detail: "There are objects, patterns or shadows behind you. \(want)", status: .warn)
        }
        if tint > 0.12 {
            return PhotoCheck(id: "bg", title: "Background has a colour tint", detail: want, status: .warn)
        }
        if mean < 0.7 {
            return PhotoCheck(id: "bg", title: "Background is a little dark",
                detail: "Light it more evenly. \(want)", status: .warn)
        }
        return PhotoCheck(id: "bg", title: "Plain, light background", detail: "No editing needed.", status: .pass)
    }
}
