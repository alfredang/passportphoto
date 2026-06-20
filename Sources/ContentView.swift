import PhotosUI
import SwiftUI

struct ContentView: View {
    @State private var sourceImage: UIImage?
    @State private var resultImage: UIImage?
    @State private var spec: PhotoSpec = .usPassport
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    private let processor = PassportPhotoProcessor()

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                content
            }
            .navigationTitle("Passport Photo")
            .navigationBarTitleDisplayMode(.large)
        }
        .fullScreenCover(isPresented: $showCamera) {
            CaptureView(
                onCapture: { image in
                    showCamera = false
                    sourceImage = image
                    process(image)
                },
                onPickLibrary: { showCamera = false }
            )
        }
        .onChange(of: pickerItem) { _, newItem in
            guard let newItem else { return }
            Task {
                if let data = try? await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    sourceImage = image
                    process(image)
                }
                pickerItem = nil
            }
        }
        .alert("Couldn't Process Photo", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorMessage ?? "")
        }
    }

    @ViewBuilder
    private var content: some View {
        if let resultImage {
            ResultView(
                image: resultImage,
                spec: spec,
                onRetake: reset,
                onChangeSpec: { newSpec in
                    spec = newSpec
                    if let sourceImage { process(sourceImage) }
                }
            )
        } else {
            startScreen
        }
    }

    private var startScreen: some View {
        ScrollView {
            VStack(spacing: 28) {
                heroCard
                specPicker
                actionButtons
                tips
            }
            .padding()
        }
        .overlay {
            if isProcessing { processingOverlay }
        }
    }

    private var heroCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "person.crop.square.badge.camera")
                .font(.system(size: 56))
                .foregroundStyle(Theme.accent)
            Text("Studio-quality passport photos")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
            Text("Take a selfie and we'll remove the background, clean up distractions, and crop it to an official size — all on your device.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    private var specPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Photo size")
                .font(.headline)
            ForEach(PhotoSpec.all) { option in
                Button {
                    spec = option
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(option.name).font(.body.weight(.medium))
                            Text(option.detail).font(.caption).foregroundStyle(Theme.secondaryText)
                        }
                        Spacer()
                        Image(systemName: spec == option ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(spec == option ? Theme.accent : Theme.secondaryText)
                            .font(.title3)
                    }
                    .padding(14)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .foregroundStyle(Theme.primaryText)
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button {
                showCamera = true
            } label: {
                Label("Take a Selfie", systemImage: "camera.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            PhotosPicker(selection: $pickerItem, matching: .images) {
                Label("Choose from Library", systemImage: "photo.on.rectangle")
            }
            .buttonStyle(SecondaryButtonStyle())
        }
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 8) {
            tip("Face the camera with a neutral expression")
            tip("Use even lighting and avoid shadows")
            tip("Keep your whole head and shoulders in frame")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func tip(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.accent)
            Text(text).font(.subheadline).foregroundStyle(Theme.secondaryText)
        }
    }

    private var processingOverlay: some View {
        ZStack {
            Color.black.opacity(0.35).ignoresSafeArea()
            VStack(spacing: 16) {
                ProgressView().controlSize(.large).tint(.white)
                Text("Creating your passport photo…")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
            }
            .padding(28)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private func process(_ image: UIImage) {
        isProcessing = true
        errorMessage = nil
        Task {
            do {
                let result = try await processor.process(image, spec: spec)
                resultImage = result
            } catch {
                errorMessage = error.localizedDescription
            }
            isProcessing = false
        }
    }

    private func reset() {
        sourceImage = nil
        resultImage = nil
    }
}

#Preview {
    ContentView()
}
