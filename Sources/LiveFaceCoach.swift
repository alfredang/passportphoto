import AVFoundation
import Vision

/// The one-line hint shown over the camera preview.
struct CaptureGuidance: Equatable {
    let message: String
    /// True when the face is centred, sized, level and facing the camera.
    let ready: Bool

    static let initial = CaptureGuidance(message: "Center your face in the oval", ready: false)
}

/// Watches camera frames a few times a second and coaches the user into a compliant pose:
/// one face, centred in the oval, the right size, head level and facing the camera.
/// Runs on-device with Vision; frames are never stored.
final class LiveFaceCoach: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    /// Called on the main queue whenever the hint changes.
    var onGuidance: ((CaptureGuidance) -> Void)?
    /// Which camera is active; set by the camera manager when it switches.
    var position: AVCaptureDevice.Position = .front

    private var lastRun = Date.distantPast
    private var lastGuidance: CaptureGuidance?

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {
        let now = Date()
        guard now.timeIntervalSince(lastRun) > 0.25,
              let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastRun = now

        // Portrait phone: frames arrive in landscape, so rotate (and mirror for the front camera).
        let orientation: CGImagePropertyOrientation = position == .front ? .leftMirrored : .right
        let request = VNDetectFaceRectanglesRequest()
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: orientation, options: [:])
        try? handler.perform([request])

        let guidance = Self.guidance(for: request.results ?? [])
        guard guidance != lastGuidance else { return }
        lastGuidance = guidance
        DispatchQueue.main.async { [weak self] in self?.onGuidance?(guidance) }
    }

    /// Turns the detected faces into a hint. Coordinates are normalised, origin bottom-left.
    static func guidance(for faces: [VNFaceObservation]) -> CaptureGuidance {
        guard let face = faces.max(by: { $0.boundingBox.height < $1.boundingBox.height }) else {
            return CaptureGuidance(message: "Center your face in the oval", ready: false)
        }
        if faces.count > 1 {
            return CaptureGuidance(message: "Only one person in the frame", ready: false)
        }
        let bb = face.boundingBox
        if bb.height < 0.16 { return CaptureGuidance(message: "Move a little closer", ready: false) }
        if bb.height > 0.36 { return CaptureGuidance(message: "Move back a little", ready: false) }
        // The oval sits slightly above the middle of the screen; the face box is brow to chin.
        if abs(bb.midX - 0.5) > 0.09 || abs(bb.midY - 0.55) > 0.09 {
            return CaptureGuidance(message: "Center your face in the oval", ready: false)
        }
        let degrees = { (n: NSNumber?) -> Double in abs((n?.doubleValue ?? 0) * 180 / .pi) }
        if degrees(face.roll) > 8 { return CaptureGuidance(message: "Keep your head level", ready: false) }
        if degrees(face.yaw) > 10 { return CaptureGuidance(message: "Look straight at the camera", ready: false) }
        if #available(iOS 15.0, *), degrees(face.pitch) > 12 {
            return CaptureGuidance(message: "Keep your chin level", ready: false)
        }
        return CaptureGuidance(message: "Looks good. Hold still and take the photo", ready: true)
    }
}
