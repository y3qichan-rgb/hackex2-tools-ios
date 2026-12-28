import SwiftUI
import UIKit

// Common UI icons: Material Symbols Rounded (Apache-2.0),
// same source SVGs as Windows/Android (icons/material-symbols/).
// Path data generated into CommonIcons.swift by icons/generate.py.

enum SVGPathParser {
    static func cgPath(_ d: String, scale: CGFloat) -> CGPath {
        let path = CGMutablePath()
        var tokens: [String] = []
        var cur = ""
        for ch in d {
            if ch.isLetter {
                if !cur.isEmpty { tokens.append(cur); cur = "" }
                tokens.append(String(ch))
            } else if ch == "," || ch == " " {
                if !cur.isEmpty { tokens.append(cur); cur = "" }
            } else if ch == "-" && !cur.isEmpty && !cur.hasSuffix("e") {
                tokens.append(cur); cur = "-"
            } else { cur.append(ch) }
        }
        if !cur.isEmpty { tokens.append(cur) }
        var i = 0
        var cmd: Character = "M"
        var pt = CGPoint.zero
        var start = CGPoint.zero
        var lastQ: CGPoint? = nil
        func num() -> CGFloat { defer { i += 1 }; return CGFloat(Double(tokens[i]) ?? 0) * scale }
        func raw() -> CGFloat { defer { i += 1 }; return CGFloat(Double(tokens[i]) ?? 0) }
        while i < tokens.count {
            if tokens[i].count == 1 && tokens[i].first!.isLetter {
                cmd = tokens[i].first!; i += 1
                if cmd == "Z" || cmd == "z" { path.closeSubpath(); pt = start; continue }
            }
            let rel = cmd.isLowercase
            switch cmd.lowercased() {
            case "m", "l":
                var x = num(), y = num()
                if rel { x += pt.x; y += pt.y }
                pt = CGPoint(x: x, y: y)
                if cmd.lowercased() == "m" { path.move(to: pt); start = pt; cmd = rel ? "l" : "L" }
                else { path.addLine(to: pt) }
                lastQ = nil
            case "h":
                var x = num(); if rel { x += pt.x }
                pt = CGPoint(x: x, y: pt.y); path.addLine(to: pt); lastQ = nil
            case "v":
                var y = num(); if rel { y += pt.y }
                pt = CGPoint(x: pt.x, y: y); path.addLine(to: pt); lastQ = nil
            case "q":
                var cx = num(), cy = num(), x = num(), y = num()
                if rel { cx += pt.x; cy += pt.y; x += pt.x; y += pt.y }
                let c = CGPoint(x: cx, y: cy); pt = CGPoint(x: x, y: y)
                path.addQuadCurve(to: pt, control: c); lastQ = c
            case "t":
                var x = num(), y = num()
                if rel { x += pt.x; y += pt.y }
                let c = lastQ.map { CGPoint(x: 2 * pt.x - $0.x, y: 2 * pt.y - $0.y) } ?? pt
                pt = CGPoint(x: x, y: y)
                path.addQuadCurve(to: pt, control: c); lastQ = c
            case "a":
                let rx = num(), ry = num(); _ = raw()
                let large = raw() != 0, sweep = raw() != 0
                var x = num(), y = num()
                if rel { x += pt.x; y += pt.y }
                // Approximate arc with line (icons use arcs rarely).
                _ = (rx, ry, large, sweep)
                pt = CGPoint(x: x, y: y); path.addLine(to: pt); lastQ = nil
            default:
                i += 1
            }
        }
        return path
    }
}

struct CommonIcon: View {
    let name: String
    var size: CGFloat = 20
    var body: some View {
        Canvas { ctx, _ in
            for d in commonIconPaths[name] ?? [] {
                ctx.fill(Path(SVGPathParser.cgPath(d, scale: size / 24)),
                         with: .foreground)
            }
        }
        .frame(width: size, height: size)
    }
}

func commonIconImage(_ name: String, size: CGFloat = 24) -> Image {
    let renderer = UIGraphicsImageRenderer(size: CGSize(width: size, height: size))
    let img = renderer.image { c in
        c.cgContext.setFillColor(UIColor.black.cgColor)
        for d in commonIconPaths[name] ?? [] {
            c.cgContext.addPath(SVGPathParser.cgPath(d, scale: size / 24))
            c.cgContext.fillPath()
        }
    }
    return Image(uiImage: img.withRenderingMode(.alwaysTemplate))
}

// Software icon slot (placeholder only): if a local asset named
// "sw-<slug>" exists in Assets.xcassets/SoftwareIcons it is used;
// otherwise the common Material Symbols fallback is drawn.
// Original game icons are NOT bundled here and must not be pushed
// to the public repo. See SoftwareIcons/README.md.
struct SoftwareIcon: View {
    let slug: String
    var size: CGFloat = 28
    var body: some View {
        if let ui = UIImage(named: "sw-\(slug)") {
            Image(uiImage: ui.withRenderingMode(.alwaysTemplate))
                .resizable().scaledToFit().frame(width: size, height: size)
        } else {
            CommonIcon(name: slug, size: size)
        }
    }
}
