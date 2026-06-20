import Photos
import SwiftUI

struct ResultView: View {
    let image: UIImage
    let spec: PhotoSpec
    let onRetake: () -> Void
    let onChangeSpec: (PhotoSpec) -> Void

    @State private var saveState: SaveState = .idle
    @State private var showShare = false

    enum SaveState: Equatable { case idle, saving, saved, failed(String) }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                photoCard
                specSwitcher
                saveButtons
            }
            .padding()
        }
        .sheet(isPresented: $showShare) {
            ShareSheet(items: [image])
        }
    }

    private var photoCard: some View {
        VStack(spacing: 12) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 320)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color(.separator), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.12), radius: 12, y: 6)

            Text("\(spec.flag) \(spec.country) · \(spec.detail) · \(Int(spec.pixelSize.width)) × \(Int(spec.pixelSize.height)) px @ 300 DPI")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    private var specSwitcher: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Country").font(.headline)
            Menu {
                Picker("Country", selection: Binding(
                    get: { spec },
                    set: { onChangeSpec($0) }
                )) {
                    ForEach(PhotoSpec.all) { option in
                        Text("\(option.flag)  \(option.country) · \(option.detail)").tag(option)
                    }
                }
            } label: {
                HStack {
                    Text(spec.flag).font(.title3)
                    Text(spec.country).font(.body.weight(.medium))
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .foregroundStyle(Theme.primaryText)
        }
    }

    private var saveButtons: some View {
        VStack(spacing: 12) {
            Button {
                save()
            } label: {
                Label(saveLabel, systemImage: saveIcon)
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(saveState == .saving)

            Button {
                showShare = true
            } label: {
                Label("Share", systemImage: "square.and.arrow.up")
            }
            .buttonStyle(SecondaryButtonStyle())

            Button {
                onRetake()
            } label: {
                Label("Start Over", systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(SecondaryButtonStyle())

            if case .failed(let message) = saveState {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var saveLabel: String {
        switch saveState {
        case .idle, .failed: return "Save to Photos"
        case .saving: return "Saving…"
        case .saved: return "Saved!"
        }
    }

    private var saveIcon: String {
        switch saveState {
        case .saved: return "checkmark.circle.fill"
        default: return "square.and.arrow.down"
        }
    }

    private func save() {
        saveState = .saving
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { auth in
            guard auth == .authorized || auth == .limited else {
                DispatchQueue.main.async { saveState = .failed("Photo Library access denied. Enable it in Settings.") }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from: image)
            } completionHandler: { success, error in
                DispatchQueue.main.async {
                    if success {
                        saveState = .saved
                    } else {
                        saveState = .failed(error?.localizedDescription ?? "Couldn't save the photo.")
                    }
                }
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
