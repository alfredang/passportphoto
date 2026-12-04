import AVFoundation
import SwiftUI

/// UIKit preview layer bridged into SwiftUI.
struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as! AVCaptureVideoPreviewLayer
        }
    }
}

/// Full-screen camera capture experience with a head-positioning guide.
struct CaptureView: View {
    @StateObject private var camera = CameraManager()
    let onCapture: (UIImage) -> Void
    let onPickLibrary: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch camera.status {
            case .configured:
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()
                guideOverlay
                controls
            case .denied:
                permissionDenied
            case .failed:
                Text("Camera unavailable")
                    .foregroundStyle(.white)
            case .unconfigured:
                ProgressView().tint(.white)
            }
        }
        .onAppear { camera.requestAccessAndConfigure() }
        .onDisappear { camera.stop() }
        .onChange(of: camera.capturedImage) { _, newValue in
            if let image = newValue { onCapture(image) }
        }
    }

    private var guideOverlay: some View {
        GeometryReader { geo in
            let ovalWidth = geo.size.width * 0.62
            let ovalHeight = ovalWidth * 1.3
            ZStack {
                Ellipse()
                    .strokeBorder(camera.guidance.ready ? Color.green : .white.opacity(0.9), lineWidth: camera.guidance.ready ? 5 : 3)
                    .frame(width: ovalWidth, height: ovalHeight)
                    .position(x: geo.size.width / 2, y: geo.size.height * 0.42)
                VStack {
                    Spacer().frame(height: geo.size.height * 0.42 + ovalHeight / 2 + 16)
                    Label(camera.guidance.message,
                          systemImage: camera.guidance.ready ? "checkmark.circle.fill" : "person.crop.circle")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .background(camera.guidance.ready ? Color.green.opacity(0.8) : .black.opacity(0.45), in: Capsule())
                        .animation(.easeInOut(duration: 0.2), value: camera.guidance)
                        .accessibilityAddTraits(.updatesFrequently)
                    Spacer()
                }
            }
        }
        .allowsHitTesting(false)
    }

    private var controls: some View {
        VStack {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(.black.opacity(0.4), in: Circle())
                }
                Spacer()
                Button { camera.flip() } label: {
                    Image(systemName: "arrow.triangle.2.circlepath.camera")
                        .font(.title2.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(12)
                        .background(.black.opacity(0.4), in: Circle())
                }
            }
            .padding(.horizontal)
            Spacer()
            HStack(spacing: 56) {
                Button { onPickLibrary() } label: {
                    Image(systemName: "photo.on.rectangle")
                        .font(.title)
                        .foregroundStyle(.white)
                        .frame(width: 56, height: 56)
                        .background(.black.opacity(0.4), in: Circle())
                }
                Button { camera.capture() } label: {
                    ZStack {
                        Circle().stroke(.white, lineWidth: 5).frame(width: 78, height: 78)
                        Circle().fill(.white).frame(width: 64, height: 64)
                    }
                }
                Color.clear.frame(width: 56, height: 56)
            }
            .padding(.bottom, 32)
        }
    }

    private var permissionDenied: some View {
        VStack(spacing: 20) {
            Image(systemName: "camera.fill")
                .font(.system(size: 48))
                .foregroundStyle(.white.opacity(0.8))
            Text("Camera Access Needed")
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text("Enable camera access in Settings to take a passport photo, or import one from your library.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.8))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            Button("Import from Library") { onPickLibrary() }
                .foregroundStyle(.white)
            Button("Close") { dismiss() }
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}
