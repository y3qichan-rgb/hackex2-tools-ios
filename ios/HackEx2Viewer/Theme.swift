import SwiftUI

enum AppTheme: String, CaseIterable, Identifiable {
    case white = "White", dark = "Dark", hackex2 = "HackEx2"
    var id: String { rawValue }

    var bg: Color {
        switch self {
        case .white: return Color(red: 1, green: 1, blue: 1)
        case .dark: return Color(red: 0.063, green: 0.063, blue: 0.071)      // #101012
        case .hackex2: return Color(red: 0.016, green: 0.027, blue: 0.020)   // #040705
        }
    }
    var panel: Color {
        switch self {
        case .white: return Color(red: 0.957, green: 0.957, blue: 0.965)
        case .dark: return Color(red: 0.09, green: 0.09, blue: 0.10)
        case .hackex2: return Color(red: 0.031, green: 0.063, blue: 0.043)   // #08100b
        }
    }
    var text: Color {
        switch self {
        case .white: return Color(red: 0.102, green: 0.102, blue: 0.102)
        case .dark: return Color(red: 0.957, green: 0.957, blue: 0.965)
        case .hackex2: return Color(red: 0.851, green: 1, blue: 0.902)       // #d9ffe6
        }
    }
    var muted: Color {
        switch self {
        case .white: return Color(red: 0.443, green: 0.443, blue: 0.478)
        case .dark: return Color(red: 0.63, green: 0.63, blue: 0.67)
        case .hackex2: return Color(red: 0.561, green: 0.780, blue: 0.647)   // #8fc7a5
        }
    }
    var accent: Color {
        switch self {
        case .white: return Color(red: 0.145, green: 0.388, blue: 0.922)     // #2563eb
        case .dark: return Color(red: 0.957, green: 0.957, blue: 0.965)
        case .hackex2: return Color(red: 0, green: 1, blue: 0.533)           // #00ff88
        }
    }
    var border: Color {
        switch self {
        case .white: return Color(red: 0.894, green: 0.894, blue: 0.906)
        case .dark: return Color(red: 0.165, green: 0.165, blue: 0.18)
        case .hackex2: return Color(red: 0.118, green: 0.275, blue: 0.188)   // #1e4630
        }
    }
    var colorScheme: ColorScheme { self == .white ? .light : .dark }
}

// Flowing scanline, HackEx2 theme only. Static raster drift + slow sweep band.
// Disabled under Reduce Motion.
struct ScanlineOverlay: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        if reduceMotion {
            EmptyView()
        } else {
            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { ctx in
                Canvas { g, size in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    // raster: 3pt period, drifting down, seamless
                    let drift = CGFloat(t.truncatingRemainder(dividingBy: 1.2) / 1.2) * 3
                    var y = drift - 3
                    while y < size.height {
                        g.fill(Path(CGRect(x: 0, y: y, width: size.width, height: 1)),
                               with: .color(Color(red: 0, green: 1, blue: 0.533).opacity(0.025)))
                        y += 3
                    }
                    // sweep band: 9s top to bottom
                    let phase = CGFloat(t.truncatingRemainder(dividingBy: 9) / 9)
                    let bandY = phase * (size.height + 240) - 120
                    let rect = CGRect(x: 0, y: bandY - 60, width: size.width, height: 120)
                    g.fill(Path(rect), with: .linearGradient(
                        Gradient(colors: [.clear,
                                          Color(red: 0, green: 1, blue: 0.533).opacity(0.06),
                                          .clear]),
                        startPoint: CGPoint(x: 0, y: rect.minY),
                        endPoint: CGPoint(x: 0, y: rect.maxY)))
                }
            }
            .allowsHitTesting(false)
            .ignoresSafeArea()
        }
    }
}

extension Font {
    static func mono(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "JetBrainsMono-Bold" : "JetBrainsMono-Regular", size: size)
    }
}
