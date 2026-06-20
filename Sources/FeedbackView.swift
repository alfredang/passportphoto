import SwiftUI
import UIKit

struct FeedbackView: View {
    @Environment(\.openURL) private var openURL

    /// WhatsApp business contact (E.164 without "+").
    private let whatsAppNumber = "6588666375"

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                VStack(spacing: 24) {
                    Spacer()

                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(Theme.accent)

                    VStack(spacing: 10) {
                        Text("We'd love your feedback")
                            .font(.title2.bold())
                            .multilineTextAlignment(.center)
                        Text("Have a suggestion, found a bug, or need help? Message us on WhatsApp and we'll get back to you.")
                            .font(.subheadline)
                            .foregroundStyle(Theme.secondaryText)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    Button {
                        openWhatsApp()
                    } label: {
                        Label("Chat on WhatsApp", systemImage: "message.fill")
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .padding(.horizontal, 24)

                    Text("+65 8866 6375")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)

                    Spacer()
                }
            }
            .navigationTitle("Feedback")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func openWhatsApp() {
        let text = "Hi, I have feedback about the Passport Photo app:"
        let encoded = text.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        // Prefer the WhatsApp app, fall back to the universal wa.me link.
        if let appURL = URL(string: "whatsapp://send?phone=\(whatsAppNumber)&text=\(encoded)"),
           UIApplication.shared.canOpenURL(appURL) {
            openURL(appURL)
        } else if let webURL = URL(string: "https://wa.me/\(whatsAppNumber)?text=\(encoded)") {
            openURL(webURL)
        }
    }
}

#Preview {
    FeedbackView()
}
