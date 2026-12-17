// compose.swift

// compose.swift — frames raw 1320x2868 screenshots with a caption for the App Store.
// swift script/appstore/compose.swift <spec.json> <raw dir> <out dir> [duo|ipad]
// With duo, it frames the unfolded iPhone Duo's 2853x2007 raws instead, for the shots raws.py takes there.
import AppKit
import SwiftUI

// MARK: - Shot

struct Shot: Decodable { let raw: String
    let title: String
    let highlight: String?
}

// MARK: - Set

struct Set: Decodable { let name: String
    let style: String
    let locales: [String: [Shot]]
}

extension Color {
    init(hex: Int) { self.init(
        .sRGB,
        red: Double((hex >> 16) & 0xFF) / 255,
        green: Double((hex >> 8) & 0xFF) / 255,
        blue: Double(hex & 0xFF) / 255,
    ) }
}

// MARK: - Background

/// Solid backgrounds from DESIGN.md: ink, paper, near-black. No gradients.
struct Background: View {
    let style: String

    var body: some View {
        switch style {
        case "light": Color(hex: 0xF4F2EC)
        case "dark": Color(hex: 0x0B0820)
        default: Color(hex: 0x3B2FE0)
        }
    }
}

// MARK: - Frame

struct Frame: View {
    let style: String
    let shot: Shot
    let image: NSImage

    var textColor: Color { style == "light" ? Color(hex: 0x16112E) : .white }

    var title: AttributedString {
        var text = AttributedString(shot.title)
        text.foregroundColor = textColor
        if let highlight = shot.highlight, let range = text.range(of: highlight) {
            // The one accent: lime on ink and on near-black, ink on paper.
            text[range].foregroundColor = style == "light" ? Color(hex: 0x3B2FE0) : Color(hex: 0xC6F23E)
        }
        return text
    }

    var body: some View {
        ZStack(alignment: .top) {
            Background(style: style)
            VStack(spacing: 90) {
                Text(title)
                    .font(.system(size: 112, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineSpacing(-6)
                    .minimumScaleFactor(0.7)
                    .frame(width: 1160, height: 420)
                    .padding(.top, 150)
                Image(nsImage: image)
                    .resizable()
                    .frame(width: 1060, height: 2303)
                    .clipShape(.rect(cornerRadius: 120, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 120, style: .continuous)
                            .stroke(
                                style == "light" ? Color.black.opacity(0.08) : Color.white.opacity(0.25),
                                lineWidth: 6,
                            )
                    }
                    .shadow(color: .black.opacity(style == "light" ? 0.18 : 0.4), radius: 60, y: 30)
            }
        }
        .frame(width: 1320, height: 2868, alignment: .top)
        .clipped()
    }
}

// MARK: - LandscapeFrame

/// The unfolded Duo and the 13-inch iPad have different landscape aspect ratios.
struct LandscapeFrame: View {
    let frame: Frame
    let ipad: Bool

    var body: some View {
        ZStack(alignment: .top) {
            Background(style: frame.style)
            VStack(spacing: ipad ? 58 : 70) {
                Text(frame.title)
                    .font(.system(size: 112, weight: .heavy, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(width: 2500, height: 160)
                    .padding(.top, ipad ? 84 : 110)
                Image(nsImage: frame.image)
                    .resizable()
                    .frame(width: 2240, height: ipad ? 1680 : 1576)
                    .clipShape(.rect(cornerRadius: ipad ? 48 : 90, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: ipad ? 48 : 90, style: .continuous)
                            .stroke(
                                frame.style == "light" ? Color.black.opacity(0.08) : Color.white.opacity(0.25),
                                lineWidth: 6,
                            )
                    }
                    .shadow(color: .black.opacity(frame.style == "light" ? 0.18 : 0.4), radius: 60, y: 30)
            }
        }
        .frame(width: ipad ? 2752 : 2853, height: ipad ? 2064 : 2007, alignment: .top)
        .clipped()
    }
}

@MainActor func run() {
    let args = CommandLine.arguments
    let sets = try! JSONDecoder().decode([Set].self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
    let rawDir = args[2]
    let outDir = args[3]
    let duo = args.count > 4 && args[4] == "duo"
    let ipad = args.count > 4 && args[4] == "ipad"
    let prefix = ipad ? "ipad-" : duo ? "duo-" : ""
    let ipadOrder = ["5-overview", "6-analytics", "1-editor"]
    for set in sets where !ipad || set.name == "B-clarity" {
        for (locale, shots) in set.locales {
            let dir = "\(outDir)/\(set.name)/\(locale)"
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            let ordered = ipad ? ipadOrder.compactMap { raw in shots.first { $0.raw == raw } } : shots
            let found = ordered.compactMap { shot in
                NSImage(contentsOfFile: "\(rawDir)/\(locale)-\(shot.raw).png").map { (shot, $0) }
            }
            if ipad {
                guard !found.isEmpty else { continue }
                precondition(found.count == ipadOrder.count, "Incomplete iPad set for \(locale)")
                for (_, image) in found {
                    let rep = image.representations.first!
                    precondition(rep.pixelsWide == 2752 && rep.pixelsHigh == 2064, "Expected landscape iPad Pro 13")
                }
            }
            if !duo, found.count < ordered.count { print("missing raws", locale) }
            for (index, (shot, image)) in found.enumerated() {
                // The landscape caption is one line: join the hand line breaks, without a space in scripts that have
                // none.
                let joiner = ["ja", "th", "zh-Hans", "zh-Hant"].contains(locale) ? "" : " "
                let line = duo || ipad
                    ? Shot(raw: shot.raw, title: shot.title.replacing("\n", with: joiner), highlight: shot.highlight)
                    : shot
                let framed = Frame(style: set.style, shot: line, image: image)
                let renderer = duo || ipad
                    ? ImageRenderer(content: AnyView(LandscapeFrame(frame: framed, ipad: ipad)))
                    : ImageRenderer(content: AnyView(framed))
                renderer.scale = 1
                renderer.isOpaque = ipad
                let rep = NSBitmapImageRep(cgImage: renderer.cgImage!)
                let path = "\(dir)/\(prefix)\(index + 1)-\(shot.raw).png"
                try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
            }
            print(dir)
        }
    }
}

MainActor.assumeIsolated { run() }
