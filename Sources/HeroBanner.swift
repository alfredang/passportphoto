import SwiftUI

/// Home-screen hero: a pair of mock passport photos and the app's tagline.
struct HeroBanner: View {
    var body: some View {
        HStack(alignment: .center, spacing: 18) {
            ZStack {
                MockPassportPhoto()
                    .frame(width: 70, height: 90)
                    .rotationEffect(.degrees(-9))
                    .offset(x: -16, y: 6)
                    .opacity(0.85)
                MockPassportPhoto()
                    .frame(width: 78, height: 100)
                    .rotationEffect(.degrees(5))
                    .offset(x: 12)
                    .overlay(alignment: .topTrailing) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, Color.green)
                            .background(Circle().fill(.white).padding(3))
                            .offset(x: 26, y: -12)
                    }
            }
            .frame(width: 120, height: 130)
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 8) {
                Text("Passport photos,\nright the first time.")
                    .font(.title2.weight(.heavy))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Checked against official rules. Printed on 4×6. All on your phone.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 18)
        .background(
            LinearGradient(colors: [Color(red: 0.0, green: 0.42, blue: 0.95), Color(red: 0.36, green: 0.27, blue: 0.93)],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(.white.opacity(0.08))
                .frame(width: 140, height: 140)
                .offset(x: 50, y: -60)
                .allowsHitTesting(false)
        }
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// A stylised passport photo: plain white background, head and shoulders, a thin border.
struct MockPassportPhoto: View {
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Color.white
                // Shoulders
                Ellipse()
                    .fill(Color(red: 0.16, green: 0.22, blue: 0.36))
                    .frame(width: w * 0.92, height: h * 0.5)
                    .position(x: w / 2, y: h * 1.02)
                // Neck
                Rectangle()
                    .fill(Color(red: 0.89, green: 0.72, blue: 0.6))
                    .frame(width: w * 0.2, height: h * 0.14)
                    .position(x: w / 2, y: h * 0.72)
                // Head
                Ellipse()
                    .fill(Color(red: 0.95, green: 0.78, blue: 0.65))
                    .frame(width: w * 0.46, height: h * 0.44)
                    .position(x: w / 2, y: h * 0.47)
                // Hair
                Ellipse()
                    .trim(from: 0.5, to: 1.0)
                    .fill(Color(red: 0.2, green: 0.14, blue: 0.1))
                    .frame(width: w * 0.5, height: h * 0.4)
                    .position(x: w / 2, y: h * 0.4)
                // Eyes
                HStack(spacing: w * 0.12) {
                    Circle().frame(width: w * 0.05)
                    Circle().frame(width: w * 0.05)
                }
                .foregroundStyle(Color(red: 0.2, green: 0.14, blue: 0.1))
                .position(x: w / 2, y: h * 0.47)
            }
            .clipShape(RoundedRectangle(cornerRadius: 4))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.black.opacity(0.08), lineWidth: 1))
            .padding(4)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 6))
            .shadow(color: .black.opacity(0.25), radius: 6, y: 4)
        }
    }
}

#Preview {
    HeroBanner().padding()
}
