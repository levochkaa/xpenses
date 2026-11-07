// compose.swift — frames raw 1320x2868 screenshots with a caption for the App Store.
// swift script/appstore/compose.swift <spec.json> <raw dir> <out dir>
import AppKit
import SwiftUI

struct Shot: Decodable { let raw: String; let title: String; let highlight: String? }
struct Set: Decodable { let name: String; let style: String; let locales: [String: [Shot]] }

extension Color {
    init(hex: Int) { self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }
}

let brandGradient = LinearGradient(colors: [Color(hex: 0x5B4BFF), Color(hex: 0xA445FF), Color(hex: 0xFF4F9A)], startPoint: .leading, endPoint: .trailing)

struct Background: View {
    let style: String
    var body: some View {
        switch style {
        case "light":
            LinearGradient(colors: [Color(hex: 0xF3F1FF), Color(hex: 0xFCE9F3)], startPoint: .top, endPoint: .bottom)
        case "dark":
            ZStack {
                Color(hex: 0x0E0B24)
                RadialGradient(colors: [Color(hex: 0x5B4BFF).opacity(0.55), .clear], center: .init(x: 0.2, y: 0.1), startRadius: 0, endRadius: 1400)
                RadialGradient(colors: [Color(hex: 0xFF4F9A).opacity(0.35), .clear], center: .init(x: 0.95, y: 0.6), startRadius: 0, endRadius: 1200)
            }
        default:
            MeshGradient(width: 3, height: 3,
                points: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.55, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]],
                colors: [Color(hex: 0x3D2BFF), Color(hex: 0x5B4BFF), Color(hex: 0x8A3DFF),
                         Color(hex: 0x4F46E5), Color(hex: 0x9B4DFF), Color(hex: 0xE0479E),
                         Color(hex: 0x7C3AED), Color(hex: 0xD946EF), Color(hex: 0xFF7A59)])
        }
    }
}

struct Frame: View {
    let style: String
    let shot: Shot
    let image: NSImage

    var textColor: Color { style == "light" ? Color(hex: 0x16112E) : .white }

    var title: AttributedString {
        var text = AttributedString(shot.title)
        text.foregroundColor = textColor
        if let highlight = shot.highlight, let range = text.range(of: highlight) {
            if style == "vivid" {
                text[range].foregroundColor = Color(hex: 0xFFE14D)
            } else {
                text[range].foregroundColor = Color(hex: 0x6A4BFF)
                if style == "dark" { text[range].foregroundColor = Color(hex: 0xFF7AB8) }
            }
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
                            .stroke(style == "light" ? Color.black.opacity(0.08) : Color.white.opacity(0.25), lineWidth: 6)
                    }
                    .shadow(color: .black.opacity(style == "light" ? 0.18 : 0.4), radius: 60, y: 30)
            }
        }
        .frame(width: 1320, height: 2868, alignment: .top)
        .clipped()
    }
}

@MainActor func run() {
    let args = CommandLine.arguments
    let sets = try! JSONDecoder().decode([Set].self, from: Data(contentsOf: URL(fileURLWithPath: args[1])))
    let rawDir = args[2], outDir = args[3]
    for set in sets {
        for (locale, shots) in set.locales {
            let dir = "\(outDir)/\(set.name)/\(locale)"
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            for (index, shot) in shots.enumerated() {
                guard let image = NSImage(contentsOfFile: "\(rawDir)/\(locale)-\(shot.raw).png") else { print("missing", locale, shot.raw); continue }
                let renderer = ImageRenderer(content: Frame(style: set.style, shot: shot, image: image))
                renderer.scale = 1
                let rep = NSBitmapImageRep(cgImage: renderer.cgImage!)
                let path = "\(dir)/\(index + 1)-\(shot.raw).png"
                try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
            }
            print(dir)
        }
    }
}
MainActor.assumeIsolated { run() }
