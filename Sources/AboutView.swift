import SwiftUI

struct AboutView: View {
    @Environment(\.openURL) private var openURL

    private let developer = "Tertiary Infotech Academy Pte Ltd"
    private let website = URL(string: "https://www.tertiaryinfotech.com/")!
    private let privacyURL = URL(string: "https://github.com/alfredang/passportphoto/blob/main/PRIVACY.md")!

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        appCard
                        developerSection
                        privacySection
                        versionRow
                    }
                    .padding()
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var appCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Passport Photo")
                .font(.title2.bold())
            Text("Turn a selfie into a clean, compliant passport photo. Passport Photo removes the background, filters out distractions, and crops your photo to the official size for your chosen country — all processed privately on your device.")
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    private var developerSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Developer")
                .font(.headline)
                .foregroundStyle(Theme.secondaryText)
            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Image(systemName: "building.2.fill")
                        .font(.title3)
                        .foregroundStyle(Theme.accent)
                        .frame(width: 28)
                    Text(developer)
                        .font(.body)
                    Spacer()
                }
                .padding(.vertical, 16)

                Divider().padding(.leading, 42)

                Button {
                    openURL(website)
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "globe")
                            .font(.title3)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 28)
                        Text("tertiaryinfotech.com")
                            .font(.body)
                            .foregroundStyle(Theme.accent)
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.footnote)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    .padding(.vertical, 16)
                }
            }
            .padding(.horizontal, 16)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Privacy")
                .font(.headline)
                .foregroundStyle(Theme.secondaryText)
            VStack(alignment: .leading, spacing: 12) {
                Text("Your photos never leave your device. Passport Photo has no accounts and collects no data — capture, background removal, and cropping all happen on-device.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                Button("View Privacy Policy") { openURL(privacyURL) }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.accent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
    }

    private var versionRow: some View {
        HStack {
            Text("Version")
                .font(.body)
            Spacer()
            Text(Bundle.appVersion)
                .font(.body)
                .foregroundStyle(Theme.secondaryText)
        }
        .padding(20)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}

#Preview {
    AboutView()
}
