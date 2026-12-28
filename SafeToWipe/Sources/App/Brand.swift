import AppKit
import SwiftUI

/// The main button: a white capsule with black text.
struct MainButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.black)
            .padding(.vertical, 8)
            .background(Color.white.opacity(configuration.isPressed ? 0.7 : 1), in: Capsule())
            .contentShape(Capsule())
    }
}

/// Gives this app the graphite look of System Settings, so selections and checkboxes are gray.
/// It only lasts while the app runs and does not touch the Mac's own setting.
func useGraphite() {
    var domain = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
    domain["AppleAccentColor"] = -1
    domain["AppleAquaColorVariant"] = 6
    UserDefaults.standard.setVolatileDomain(domain, forName: UserDefaults.argumentDomain)
}

/// The logo: a solid block with a tick wiped through it, leaving by the top right corner.
struct Mark: View {
    var size: CGFloat

    var body: some View {
        Canvas { context, _ in
            context.scaleBy(x: size / 100, y: size / 100)
            context.fill(Path(roundedRect: CGRect(x: 0, y: 0, width: 100, height: 100), cornerRadius: 23), with: .color(.primary))
            context.blendMode = .destinationOut
            context.fill(Path { p in
                p.addLines([CGPoint(x: 39, y: 49.69), CGPoint(x: 27.66, y: 38.34), CGPoint(x: 16.34, y: 49.66),
                            CGPoint(x: 39, y: 72.31), CGPoint(x: 120, y: -8.69), CGPoint(x: 97.38, y: -8.69)])
                p.closeSubpath()
            }, with: .color(.black))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Lets the desktop show softly through the window. macOS makes it solid when "Reduce transparency" is on.
struct WindowGlass: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .underWindowBackground
        view.blendingMode = .behindWindow
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

extension View {
    /// A glass panel with a thin bright rim.
    func glass(_ radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(.regularMaterial, in: shape)
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.28), .white.opacity(0.06)], startPoint: .top, endPoint: .bottom), lineWidth: 0.75))
            .shadow(color: .black.opacity(0.10), radius: 10, y: 3)
    }
}
