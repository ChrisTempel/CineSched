// PDFColorMode.swift
// User preference for exporting PDFs in full color or black & white.
// Exporters pass their colors through these helpers; in color mode they are untouched.

import AppKit

enum PDFColorMode {
    /// UserDefaults / @AppStorage key. false (default) = color, true = black & white.
    static let key = "CineSchedPDFBlackAndWhite"

    static var isBlackAndWhite: Bool { UserDefaults.standard.bool(forKey: key) }

    private static func luminance(_ c: NSColor) -> CGFloat {
        guard let rgb = c.usingColorSpace(.deviceRGB) else { return 0.5 }
        return 0.299 * rgb.redComponent + 0.587 * rgb.greenComponent + 0.114 * rgb.blueComponent
    }

    /// Exact grayscale equivalent (keeps alpha). Good for cell fills with their own contrast text.
    static func gray(_ c: NSColor) -> NSColor {
        guard isBlackAndWhite else { return c }
        let a = c.usingColorSpace(.deviceRGB)?.alphaComponent ?? 1
        return NSColor(white: luminance(c), alpha: a)
    }

    /// Light gray for backgrounds behind dark text (strips, banners), so text stays legible.
    static func fill(_ c: NSColor) -> NSColor {
        guard isBlackAndWhite else { return c }
        return NSColor(white: 0.62 + 0.38 * luminance(c), alpha: 1)
    }

    /// Dark gray/black for text, labels and accent bars.
    static func ink(_ c: NSColor) -> NSColor {
        guard isBlackAndWhite else { return c }
        return NSColor(white: min(luminance(c), 0.25), alpha: 1)
    }
}
