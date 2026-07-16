//
//  MacExtensions.swift
//
//
//  Created by Miguel de Icaza on 6/29/21.
//

#if os(macOS)
import Foundation
import AppKit

extension NSColor {
    private static let srgbColorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

    func getTerminalColor () -> Color {
        guard let color = self.usingColorSpace(.sRGB) else {
            return Color.defaultForeground
        }

        var red: CGFloat = 0.0, green: CGFloat = 0.0, blue: CGFloat = 0.0, alpha: CGFloat = 1.0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return Color(red: UInt16(red*65535), green: UInt16(green*65535), blue: UInt16(blue*65535))
    }
    func inverseColor() -> NSColor {
        guard let color = self.usingColorSpace(.sRGB) else {
            return self
        }

        var red: CGFloat = 0.0, green: CGFloat = 0.0, blue: CGFloat = 0.0, alpha: CGFloat = 1.0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        let cg = CGColor(colorSpace: Self.srgbColorSpace, components: [1.0 - red, 1.0 - green, 1.0 - blue, alpha])!
        return NSColor(cgColor: cg)!
    }

    /// Returns a dimmed version of the color (SGR 2 faint/dim attribute) by
    /// blending 50 % toward `background`. The result is fully opaque so that
    /// adjacent box-drawing characters tile without visible seams.
    func dimmedColor (towards background: NSColor) -> NSColor {
        guard let fg = self.usingColorSpace(.sRGB),
              let bg = background.usingColorSpace(.sRGB) else {
            return self
        }
        var fRed: CGFloat = 0.0, fGreen: CGFloat = 0.0, fBlue: CGFloat = 0.0, fAlpha: CGFloat = 1.0
        fg.getRed(&fRed, green: &fGreen, blue: &fBlue, alpha: &fAlpha)
        var bRed: CGFloat = 0.0, bGreen: CGFloat = 0.0, bBlue: CGFloat = 0.0, bAlpha: CGFloat = 1.0
        bg.getRed(&bRed, green: &bGreen, blue: &bBlue, alpha: &bAlpha)
        let cg = CGColor(colorSpace: Self.srgbColorSpace,
                         components: [(fRed + bRed) * 0.5, (fGreen + bGreen) * 0.5, (fBlue + bBlue) * 0.5, fAlpha])!
        return NSColor(cgColor: cg)!
    }

    /// Returns a copy of the color lightened or darkened just enough to meet
    /// `ratio` (WCAG contrast) against `background`, or the color unchanged if it
    /// already does. Backs `TerminalView.minimumContrastRatio`. The result is
    /// fully opaque so adjacent cells tile without seams. See `ContrastMath`.
    func ensureContrastRatio (against background: NSColor, ratio: CGFloat) -> NSColor {
        guard let fg = self.usingColorSpace(.sRGB),
              let bg = background.usingColorSpace(.sRGB) else {
            return self
        }
        var fRed: CGFloat = 0.0, fGreen: CGFloat = 0.0, fBlue: CGFloat = 0.0, fAlpha: CGFloat = 1.0
        fg.getRed(&fRed, green: &fGreen, blue: &fBlue, alpha: &fAlpha)
        var bRed: CGFloat = 0.0, bGreen: CGFloat = 0.0, bBlue: CGFloat = 0.0, bAlpha: CGFloat = 1.0
        bg.getRed(&bRed, green: &bGreen, blue: &bBlue, alpha: &bAlpha)
        func to8 (_ v: CGFloat) -> Int { min(255, max(0, Int((v * 255).rounded()))) }
        let fgRgb = ContrastMath.Rgb(r: to8(fRed), g: to8(fGreen), b: to8(fBlue))
        let bgRgb = ContrastMath.Rgb(r: to8(bRed), g: to8(bGreen), b: to8(bBlue))
        guard let out = ContrastMath.ensureContrastRatio(bg: bgRgb, fg: fgRgb, target: Double(ratio)) else {
            return self
        }
        let cg = CGColor(colorSpace: Self.srgbColorSpace,
                         components: [CGFloat(out.r) / 255.0, CGFloat(out.g) / 255.0, CGFloat(out.b) / 255.0, fAlpha])!
        return NSColor(cgColor: cg)!
    }

    static func make (red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) -> NSColor
    {
        let cg = CGColor(colorSpace: srgbColorSpace, components: [red, green, blue, alpha])!
        return NSColor(cgColor: cg)!
    }

    static func make (hue: CGFloat, saturation: CGFloat, brightness: CGFloat, alpha: CGFloat) -> TTColor
    {
        return NSColor (
            calibratedHue: hue,
            saturation: saturation,
            brightness: brightness,
            alpha: alpha)
    }

    static func make (color: Color) -> NSColor
    {
        let r = CGFloat(color.red) / 65535.0
        let g = CGFloat(color.green) / 65535.0
        let b = CGFloat(color.blue) / 65535.0
        let cg = CGColor(colorSpace: srgbColorSpace, components: [r, g, b, 1.0])!
        return NSColor(cgColor: cg)!
    }

    static func transparent () -> NSColor {
        return NSColor (calibratedWhite: 0, alpha: 0)
    }
}

extension NSBezierPath {
    func addLine(to: CGPoint)
    {
        self.line (to: to)
    }
}

extension NSView {
    func rectsBeingDrawn() -> [CGRect] {
       var rectsPtr: UnsafePointer<CGRect>? = nil
       var count: Int = 0
       self.getRectsBeingDrawn(&rectsPtr, count: &count)

       return Array(UnsafeBufferPointer(start: rectsPtr, count: count))
     }

    public func pending(_ msg: String = "PENDING RECTS") {
        print (msg)
        for x in rectsBeingDrawn() {
            print ("   -> \(x)")
        }
    }
}
extension NSAttributedString {
    func fuzzyHasSelectionBackground (_ ignored: Bool) -> Bool
    {
        return attributeKeys.contains(NSAttributedString.Key.selectionBackgroundColor.rawValue)
    }
}
#endif
