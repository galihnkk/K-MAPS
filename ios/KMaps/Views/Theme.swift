import SwiftUI
import UIKit

/// Identitas visual K-Maps: palet "aurora" (mint → biru), permukaan kaca, dan gradien aksen.
enum KMapsTheme {
    static let accentBright = Color(red: 0.20, green: 0.87, blue: 0.75)
    static let accent = Color(red: 0.08, green: 0.72, blue: 0.66)
    static let accentBlue = Color(red: 0.23, green: 0.51, blue: 0.96)
    static let amber = Color(red: 1.00, green: 0.75, blue: 0.25)
    static let coral = Color(red: 1.00, green: 0.38, blue: 0.43)
    static let ink = Color(red: 0.04, green: 0.07, blue: 0.12)
    static let inkSoft = Color(red: 0.07, green: 0.12, blue: 0.19)

    static let accentGradient = LinearGradient(
        colors: [accentBright, accentBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let accentBlueGradient = LinearGradient(
        colors: [Color(red: 0.36, green: 0.63, blue: 1.00), accentBlue],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let amberGradient = LinearGradient(
        colors: [Color(red: 1.00, green: 0.85, blue: 0.40), Color(red: 1.00, green: 0.56, blue: 0.20)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let dangerGradient = LinearGradient(
        colors: [Color(red: 1.00, green: 0.47, blue: 0.47), Color(red: 0.90, green: 0.19, blue: 0.31)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Latar hero untuk lembar (pengaturan, panduan): malam biru-hijau.
    static let heroGradient = LinearGradient(
        colors: [
            Color(red: 0.04, green: 0.09, blue: 0.17),
            Color(red: 0.05, green: 0.20, blue: 0.28),
            Color(red: 0.08, green: 0.17, blue: 0.38)
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Latar layar jam tiruan di Pengaturan.
    static let watchGradient = LinearGradient(
        colors: [Color(red: 0.03, green: 0.04, blue: 0.06), Color(red: 0.07, green: 0.09, blue: 0.12)],
        startPoint: .top,
        endPoint: .bottom
    )
}

// MARK: - Permukaan kaca

struct GlassSurface: ViewModifier {
    var cornerRadius: CGFloat = 20

    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: [Color.white.opacity(0.42), Color.white.opacity(0.06)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.8
                    )
            )
            .shadow(color: Color.black.opacity(0.22), radius: 14, x: 0, y: 6)
    }
}

extension View {
    func glassSurface(cornerRadius: CGFloat = 20) -> some View {
        modifier(GlassSurface(cornerRadius: cornerRadius))
    }
}

// MARK: - Gaya tombol tekan (halus & responsif)

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.95

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .opacity(configuration.isPressed ? 0.88 : 1.0)
            .animation(.spring(response: 0.28, dampingFraction: 0.72), value: configuration.isPressed)
    }
}

// MARK: - Ikon gradien

struct GradientIconTile: View {
    let systemName: String
    var size: CGFloat = 44
    var gradient: LinearGradient = KMapsTheme.accentGradient
    var foreground: Color = .white

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.44, weight: .bold))
            .foregroundStyle(foreground)
            .frame(width: size, height: size)
            .background(gradient, in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                    .stroke(Color.white.opacity(0.28), lineWidth: 0.6)
            )
            .shadow(color: KMapsTheme.accentBlue.opacity(0.30), radius: size * 0.18, x: 0, y: size * 0.08)
    }
}

// MARK: - Getaran ringan

enum Haptics {
    static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func select() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}
