import ImageIO
import Photos
import SwiftUI
import UniformTypeIdentifiers

struct ResultView: View {
    let image: UIImage
    let checks: [PhotoCheck]
    let spec: PhotoSpec
    let replaceBackground: Bool
    let onRetake: () -> Void
    let onChangeSpec: (PhotoSpec) -> Void
    let onChangeBackground: (Bool) -> Void

    enum Output: String, CaseIterable, Identifiable {
        case single = "Single photo"
        case sheet = "4×6 print"
        var id: String { rawValue }
    }

    @State private var output: Output = .single
    @State private var sheetCount: Int = 2
    @State private var saveState: SaveState = .idle
    @State private var shareURL: URL?

    enum SaveState: Equatable { case idle, saving, saved, failed(String) }

    /// The image the user is looking at, and what Save / Share export.
    private var outputImage: UIImage {
        switch output {
        case .single: return image
        case .sheet: return PrintSheet.render(photo: image, spec: spec, count: sheetCount)
        }
    }

    var body: some View {
        let current = outputImage
        ScrollView {
            VStack(spacing: 24) {
                photoCard(current)
                checkCard
                outputPicker
                specSwitcher
                BackgroundToggle(replaceBackground: Binding(
                    get: { replaceBackground },
                    set: { onChangeBackground($0) }
                ), spec: spec)
                saveButtons(current)
            }
            .padding()
        }
        .onAppear {
            sheetCount = PrintSheet.defaultCount(for: spec)
        }
        .onChange(of: spec) { _, newSpec in
            sheetCount = PrintSheet.defaultCount(for: newSpec)
            saveState = .idle
        }
        .onChange(of: output) { _, _ in saveState = .idle }
        .onChange(of: sheetCount) { _, _ in saveState = .idle }
        .onChange(of: image) { _, _ in saveState = .idle }
        .sheet(isPresented: Binding(
            get: { shareURL != nil },
            set: { if !$0 { shareURL = nil } }
        )) {
            if let shareURL { ShareSheet(items: [shareURL]) }
        }
    }

    private func photoCard(_ current: UIImage) -> some View {
        VStack(spacing: 12) {
            Image(uiImage: current)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: output == .sheet ? 340 : 320, maxHeight: 420)
                .background(Color.white)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .stroke(Color(.separator), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.12), radius: 12, y: 6)
                .accessibilityLabel(output == .sheet
                    ? "4 by 6 inch print with \(sheetCount) passport photos"
                    : "Your passport photo")

            Text(caption)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 8)
    }

    /// The photo check: pass / warn / fail lines with a one-line verdict.
    @ViewBuilder
    private var checkCard: some View {
        if !checks.isEmpty {
            let worst = checks.map(\.status).max(by: { $0.rawValue < $1.rawValue }) ?? .pass
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: icon(worst)).foregroundStyle(color(worst))
                    Text(verdict(worst)).font(.headline)
                }
                ForEach(checks) { check in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: icon(check.status))
                            .foregroundStyle(color(check.status))
                            .frame(width: 20)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(check.title).font(.subheadline.weight(.medium))
                            if !check.detail.isEmpty {
                                Text(check.detail)
                                    .font(.caption)
                                    .foregroundStyle(Theme.secondaryText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                Text("These automatic checks are a guide. The passport office makes the final decision.")
                    .font(.caption2)
                    .foregroundStyle(Theme.secondaryText)
                if let url = spec.rulesURL {
                    Link("Official \(spec.country) photo rules", destination: url)
                        .font(.caption.weight(.medium))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }

    private func icon(_ status: PhotoCheck.Status) -> String {
        switch status {
        case .pass: return "checkmark.circle.fill"
        case .warn: return "exclamationmark.triangle.fill"
        case .fail: return "xmark.octagon.fill"
        }
    }

    private func color(_ status: PhotoCheck.Status) -> Color {
        switch status {
        case .pass: return .green
        case .warn: return .orange
        case .fail: return .red
        }
    }

    private func verdict(_ status: PhotoCheck.Status) -> String {
        switch status {
        case .pass: return "Photo check passed"
        case .warn: return "Check these before you print"
        case .fail: return "Fix these before you use this photo"
        }
    }

    private var caption: String {
        switch output {
        case .single:
            return "\(spec.flag) \(spec.country) · \(spec.detail) · \(Int(spec.pixelSize.width)) × \(Int(spec.pixelSize.height)) px @ 300 DPI"
        case .sheet:
            let n = sheetCount == 1 ? "1 photo" : "\(sheetCount) photos"
            return "\(spec.flag) \(n) · \(spec.detail) each · 4 × 6 in @ 300 DPI\nPrint at actual size (100%), then cut along the dashed lines."
        }
    }

    private var outputPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Output", selection: $output) {
                ForEach(Output.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            if output == .sheet {
                let options = PrintSheet.countOptions(for: spec)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Photos per sheet").font(.headline)
                    if options.count > 1 {
                        Picker("Photos per sheet", selection: $sheetCount) {
                            ForEach(options, id: \.self) { Text("\($0)").tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    Text(options.count == 1
                         ? "Only 1 photo of this size fits on a 4×6 print."
                         : "Up to \(options.last ?? 1) photos of this size fit on a 4×6 print.")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
        }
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

    private func saveButtons(_ current: UIImage) -> some View {
        VStack(spacing: 12) {
            Button {
                save(current)
            } label: {
                Label(saveLabel, systemImage: saveIcon)
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(saveState == .saving)

            Button {
                shareURL = PhotoExport.temporaryFile(for: current,
                    name: output == .sheet ? "PassportPhoto_4x6" : "PassportPhoto")
            } label: {
                Label("Share / Print", systemImage: "square.and.arrow.up")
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

    private func save(_ current: UIImage) {
        saveState = .saving
        guard let data = PhotoExport.jpegData(current) else {
            saveState = .failed("Couldn't prepare the photo.")
            return
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { auth in
            guard auth == .authorized || auth == .limited else {
                DispatchQueue.main.async { saveState = .failed("Photo Library access denied. Enable it in Settings.") }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data, options: nil)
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

/// JPEG export tagged as 300 DPI, so print services and printers size it correctly.
enum PhotoExport {
    static func jpegData(_ image: UIImage) -> Data? {
        guard let cg = image.cgImage else { return nil }
        let data = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else {
            return nil
        }
        let props: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: 0.95,
            kCGImagePropertyDPIWidth: 300,
            kCGImagePropertyDPIHeight: 300,
            kCGImagePropertyJFIFDictionary: [
                kCGImagePropertyJFIFXDensity: 300,
                kCGImagePropertyJFIFYDensity: 300,
                kCGImagePropertyJFIFDensityUnit: 1
            ]
        ]
        CGImageDestinationAddImage(dest, cg, props as CFDictionary)
        guard CGImageDestinationFinalize(dest) else { return nil }
        return data as Data
    }

    static func temporaryFile(for image: UIImage, name: String) -> URL? {
        guard let data = jpegData(image) else { return nil }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(name).jpg")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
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
