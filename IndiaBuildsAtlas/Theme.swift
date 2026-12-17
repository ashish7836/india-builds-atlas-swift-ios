import SwiftUI

struct AtlasColors {
    let primary: Color
    let onPrimary: Color
    let secondary: Color
    let background: Color
    let onBackground: Color
    let surface: Color
    let onSurface: Color
    let surfaceVariant: Color
    let onSurfaceVariant: Color
    let outline: Color
    let secondaryContainer: Color
    let onSecondaryContainer: Color

    static let dark = AtlasColors(
        primary: Color(hex: 0xFF9F43), onPrimary: Color(hex: 0x1A1004),
        secondary: Color(hex: 0x818CF8),
        background: Color(hex: 0x07090D), onBackground: Color(hex: 0xF1F4F9),
        surface: Color(hex: 0x121823), onSurface: Color(hex: 0xF1F4F9),
        surfaceVariant: Color(hex: 0x1D2431), onSurfaceVariant: Color(hex: 0xA3AEBF),
        outline: Color(hex: 0x2D3646),
        secondaryContainer: Color(hex: 0x2A2417), onSecondaryContainer: Color(hex: 0xFFD9A8)
    )

    static let light = AtlasColors(
        primary: Color(hex: 0xD9730D), onPrimary: .white,
        secondary: Color(hex: 0x4F46E5),
        background: Color(hex: 0xF3F4F9), onBackground: Color(hex: 0x0E1218),
        surface: .white, onSurface: Color(hex: 0x0E1218),
        surfaceVariant: Color(hex: 0xEBEDF4), onSurfaceVariant: Color(hex: 0x586274),
        outline: Color(hex: 0xDDE1EA),
        secondaryContainer: Color(hex: 0xFFE9CF), onSecondaryContainer: Color(hex: 0x3A2200)
    )
}

private struct AtlasColorsKey: EnvironmentKey {
    static let defaultValue = AtlasColors.dark
}

private struct AtlasIsDarkKey: EnvironmentKey {
    static let defaultValue = true
}

extension EnvironmentValues {
    var atlasColors: AtlasColors {
        get { self[AtlasColorsKey.self] }
        set { self[AtlasColorsKey.self] = newValue }
    }

    var atlasIsDark: Bool {
        get { self[AtlasIsDarkKey.self] }
        set { self[AtlasIsDarkKey.self] = newValue }
    }
}

/// Typography scale, matching AppTypography in the Compose app.
enum AtlasFont {
    static func displayLarge() -> Font { .system(size: 56, weight: .heavy) }
    static func displayMedium() -> Font { .system(size: 44, weight: .heavy) }
    static func headlineMedium() -> Font { .system(size: 28, weight: .bold) }
    static func headlineSmall() -> Font { .system(size: 22, weight: .bold) }
    static func titleLarge() -> Font { .system(size: 20, weight: .bold) }
    static func titleMedium() -> Font { .system(size: 16, weight: .semibold) }
    static func titleSmall() -> Font { .system(size: 14, weight: .semibold) }
    static func bodyLarge() -> Font { .system(size: 16) }
    static func bodyMedium() -> Font { .system(size: 14) }
    static func bodySmall() -> Font { .system(size: 13) }
    static func labelLarge() -> Font { .system(size: 14, weight: .semibold) }
    static func labelMedium() -> Font { .system(size: 12, weight: .medium) }
    static func labelSmall() -> Font { .system(size: 11, weight: .semibold) }
}
