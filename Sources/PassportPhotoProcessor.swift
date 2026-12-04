import CoreImage
import CoreImage.CIFilterBuiltins
import UIKit
import Vision

enum ProcessingError: LocalizedError {
    case invalidImage
    case noPersonDetected
    case maskFailed

    var errorDescription: String? {
        switch self {
        case .invalidImage: return "That image couldn't be read. Try another photo."
        case .noPersonDetected: return "No person was found in the photo. Make sure your face is clearly visible."
        case .maskFailed: return "We couldn't separate you from the background. Try better lighting."
        }
    }
}

/// Turns an arbitrary selfie into a compliant passport photo:
/// 1. Isolates the person with a Vision foreground mask (removes background + distractors).
/// 2. Composites the person onto a pure white background.
/// 3. Crops & scales around the detected face to the chosen spec at 300 DPI.
///
/// With `replaceBackground` off, steps 1–2 are skipped and the original pixels are kept
/// (for photos already taken against a plain white wall, and for countries such as the US,
/// UK and Singapore that do not accept digitally altered photos).
///
/// Every result carries a photo check (pose, expression, framing, lighting, background).
struct PassportPhotoProcessor {
    private let ciContext = CIContext(options: [.useSoftwareRenderer: false])

    func process(_ input: UIImage, spec: PhotoSpec, replaceBackground: Bool = true) async throws -> ProcessedPhoto {
        try await Task.detached(priority: .userInitiated) {
            try Self.run(input, spec: spec, replaceBackground: replaceBackground, context: ciContext)
        }.value
    }

    private static func run(_ input: UIImage, spec: PhotoSpec, replaceBackground: Bool, context: CIContext) throws -> ProcessedPhoto {
        // 1. Normalize orientation to .up so all coordinate math is straightforward.
        guard let normalized = input.normalizedUp(),
              let cgImage = normalized.cgImage else {
            throw ProcessingError.invalidImage
        }
        let ciImage = CIImage(cgImage: cgImage)
        let extent = ciImage.extent
        let W = extent.width
        let H = extent.height
        let size = CGSize(width: W, height: H)

        // Face, pose and landmarks: used for the crop and for the photo check.
        let face = FaceInfo.detect(in: cgImage)
        let cropRect = faceAwareCropRect(face: face, imageSize: size, spec: spec)

        // Keep the original background: crop and scale only (no digital edits).
        if !replaceBackground {
            let placed = clampedInside(cropRect, imageSize: size)
            let photo = renderFinal(from: UIImage(cgImage: cgImage), cropRect: placed, spec: spec)
            return finish(photo, face: face, source: cgImage, spec: spec, replaced: false, crop: cropRect, placed: placed)
        }

        let handler = VNImageRequestHandler(cgImage: cgImage, orientation: .up, options: [:])

        // 2. Foreground person mask (background / clutter removal).
        let maskRequest = VNGenerateForegroundInstanceMaskRequest()
        try handler.perform([maskRequest])
        guard let maskResult = maskRequest.results?.first,
              !maskResult.allInstances.isEmpty else {
            throw ProcessingError.noPersonDetected
        }
        let maskBuffer: CVPixelBuffer
        do {
            maskBuffer = try maskResult.generateScaledMaskForImage(
                forInstances: maskResult.allInstances,
                from: handler
            )
        } catch {
            throw ProcessingError.maskFailed
        }

        var maskCI = CIImage(cvPixelBuffer: maskBuffer)
        // Match the mask extent to the source image extent.
        if maskCI.extent.size != extent.size {
            let sx = W / maskCI.extent.width
            let sy = H / maskCI.extent.height
            maskCI = maskCI.transformed(by: CGAffineTransform(scaleX: sx, y: sy))
        }
        // Soften the mask edge slightly for a clean, natural cut-out.
        let softMask = maskCI
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: 1.2])
            .cropped(to: extent)

        // 3. Composite person over solid white.
        let whiteBackground = CIImage(color: .white).cropped(to: extent)
        let composited = ciImage.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputBackgroundImageKey: whiteBackground,
            kCIInputMaskImageKey: softMask
        ])

        guard let compositedCG = context.createCGImage(composited, from: extent) else {
            throw ProcessingError.maskFailed
        }

        // 4. Render the final fixed-size photo, padding with white where needed.
        let photo = renderFinal(from: UIImage(cgImage: compositedCG), cropRect: cropRect, spec: spec)
        return finish(photo, face: face, source: cgImage, spec: spec, replaced: true, crop: cropRect, placed: cropRect)
    }

    private static func finish(_ photo: UIImage, face: FaceInfo, source: CGImage, spec: PhotoSpec,
                               replaced: Bool, crop: CGRect, placed: CGRect) -> ProcessedPhoto {
        guard let out = photo.cgImage else { return ProcessedPhoto(image: photo, checks: []) }
        let checks = PhotoChecker.checks(face: face, source: source, output: out, spec: spec,
                                         replacedBackground: replaced, cropRect: crop, placedRect: placed)
        return ProcessedPhoto(image: photo, checks: checks)
    }

    /// Computes the crop rectangle in TOP-LEFT pixel coordinates.
    private static func faceAwareCropRect(face: FaceInfo, imageSize: CGSize, spec: PhotoSpec) -> CGRect {
        guard let faceTL = face.faceRect else {
            // Fallback: centered crop to the spec aspect ratio.
            return centeredCrop(imageSize: imageSize, spec: spec)
        }

        // The detected face rect ≈ brow→chin. Extend ~1.5x to approximate crown→chin (full head).
        let headHeight = faceTL.height * 1.5
        let cropHeight = headHeight / spec.headHeightFraction
        let cropWidth = cropHeight * spec.aspectRatio

        // Eye line ~40% down from the top of the face rect.
        let eyeY = faceTL.minY + faceTL.height * 0.40
        let faceCenterX = faceTL.midX

        let cropTop = eyeY - cropHeight * (1 - spec.eyeLineFromBottom)
        let cropLeft = faceCenterX - cropWidth / 2

        return CGRect(x: cropLeft, y: cropTop, width: cropWidth, height: cropHeight)
    }

    /// Shifts the crop so it stays inside the photo (no white bars over the original background).
    /// A crop larger than the photo is left as is.
    private static func clampedInside(_ rect: CGRect, imageSize: CGSize) -> CGRect {
        var r = rect
        if r.width <= imageSize.width {
            r.origin.x = min(max(r.minX, 0), imageSize.width - r.width)
        }
        if r.height <= imageSize.height {
            r.origin.y = min(max(r.minY, 0), imageSize.height - r.height)
        }
        return r
    }

    private static func centeredCrop(imageSize: CGSize, spec: PhotoSpec) -> CGRect {
        let W = imageSize.width
        let H = imageSize.height
        let targetAR = spec.aspectRatio
        var cropW = W
        var cropH = cropW / targetAR
        if cropH > H {
            cropH = H
            cropW = cropH * targetAR
        }
        return CGRect(x: (W - cropW) / 2, y: (H - cropH) / 2, width: cropW, height: cropH)
    }

    /// Draws the composited image into a fixed-size white canvas so the crop rect maps to the full output.
    private static func renderFinal(from image: UIImage, cropRect: CGRect, spec: PhotoSpec) -> UIImage {
        let outSize = spec.pixelSize
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true

        let renderer = UIGraphicsImageRenderer(size: outSize, format: format)
        return renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: outSize))

            let scale = outSize.height / cropRect.height
            let drawW = image.size.width * scale
            let drawH = image.size.height * scale
            let drawX = -cropRect.minX * scale
            let drawY = -cropRect.minY * scale
            image.draw(in: CGRect(x: drawX, y: drawY, width: drawW, height: drawH))
        }
    }
}

extension UIImage {
    /// Redraws the image with orientation baked in so `cgImage` is upright (.up).
    func normalizedUp() -> UIImage? {
        if imageOrientation == .up { return self }
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let result = renderer.image { _ in
            draw(in: CGRect(origin: .zero, size: size))
        }
        return result
    }
}
