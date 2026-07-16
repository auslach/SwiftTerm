//
//  ContrastMath.swift
//  SwiftTerm
//
//  WCAG contrast helpers backing `TerminalView.minimumContrastRatio`, ported
//  from xterm.js `common/Color.ts` (`rgba.ensureContrastRatio` /
//  `reduceLuminance` / `increaseLuminance`). Channels are 8-bit integers
//  (0...255) so the iterative 10% luminance steps match xterm.js exactly — a
//  floating-point port would drift from its results.
//

import Foundation

enum ContrastMath {
    struct Rgb: Equatable {
        var r: Int
        var g: Int
        var b: Int
    }

    /// WCAG 2.1 relative luminance of an 8-bit-per-channel color.
    static func relativeLuminance(_ c: Rgb) -> Double {
        func channel(_ v: Int) -> Double {
            let s = Double(v) / 255.0
            return s <= 0.03928 ? s / 12.92 : pow((s + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b)
    }

    /// WCAG 2.1 contrast ratio between two relative-luminance values (1...21).
    static func contrastRatio(_ l1: Double, _ l2: Double) -> Double {
        l1 < l2 ? (l2 + 0.05) / (l1 + 0.05) : (l1 + 0.05) / (l2 + 0.05)
    }

    /// Darken `fg` in 10% steps until it meets `target` against `bg` (or reaches black).
    private static func reduceLuminance(bg: Rgb, fg: Rgb, target: Double) -> Rgb {
        let bgL = relativeLuminance(bg)
        var r = fg.r, g = fg.g, b = fg.b
        var cr = contrastRatio(relativeLuminance(Rgb(r: r, g: g, b: b)), bgL)
        while cr < target && (r > 0 || g > 0 || b > 0) {
            r -= max(0, Int((Double(r) * 0.1).rounded(.up)))
            g -= max(0, Int((Double(g) * 0.1).rounded(.up)))
            b -= max(0, Int((Double(b) * 0.1).rounded(.up)))
            cr = contrastRatio(relativeLuminance(Rgb(r: r, g: g, b: b)), bgL)
        }
        return Rgb(r: r, g: g, b: b)
    }

    /// Lighten `fg` in 10% steps until it meets `target` against `bg` (or reaches white).
    private static func increaseLuminance(bg: Rgb, fg: Rgb, target: Double) -> Rgb {
        let bgL = relativeLuminance(bg)
        var r = fg.r, g = fg.g, b = fg.b
        var cr = contrastRatio(relativeLuminance(Rgb(r: r, g: g, b: b)), bgL)
        while cr < target && (r < 255 || g < 255 || b < 255) {
            r = min(255, r + Int((Double(255 - r) * 0.1).rounded(.up)))
            g = min(255, g + Int((Double(255 - g) * 0.1).rounded(.up)))
            b = min(255, b + Int((Double(255 - b) * 0.1).rounded(.up)))
            cr = contrastRatio(relativeLuminance(Rgb(r: r, g: g, b: b)), bgL)
        }
        return Rgb(r: r, g: g, b: b)
    }

    /// Return `fg` adjusted to meet `target` against `bg`, or `nil` if it already
    /// does. On a dark background a too-dark foreground is lightened; on a light
    /// background a too-light foreground is darkened. If the first direction can't
    /// reach the ratio (hits pure black/white), try the other and keep whichever
    /// lands closer — mirroring xterm.js.
    static func ensureContrastRatio(bg: Rgb, fg: Rgb, target: Double) -> Rgb? {
        let bgL = relativeLuminance(bg)
        let fgL = relativeLuminance(fg)
        if contrastRatio(bgL, fgL) >= target { return nil }

        let a: Rgb
        let b: Rgb
        if fgL < bgL {
            a = reduceLuminance(bg: bg, fg: fg, target: target)
            if contrastRatio(relativeLuminance(a), bgL) >= target { return a }
            b = increaseLuminance(bg: bg, fg: fg, target: target)
        } else {
            a = increaseLuminance(bg: bg, fg: fg, target: target)
            if contrastRatio(relativeLuminance(a), bgL) >= target { return a }
            b = reduceLuminance(bg: bg, fg: fg, target: target)
        }
        return contrastRatio(relativeLuminance(a), bgL) > contrastRatio(relativeLuminance(b), bgL) ? a : b
    }
}
