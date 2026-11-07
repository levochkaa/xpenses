import AppKit
import SwiftUI

extension Color {
    init(hex: Int) { self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }
}

let mesh = MeshGradient(width: 3, height: 3,
    points: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [0.55, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]],
    colors: [Color(hex: 0x3D2BFF), Color(hex: 0x5B4BFF), Color(hex: 0x8A3DFF),
             Color(hex: 0x4F46E5), Color(hex: 0x9B4DFF), Color(hex: 0xE0479E),
             Color(hex: 0x7C3AED), Color(hex: 0xD946EF), Color(hex: 0xFF7A59)])

struct IconA: View { // bold rounded x on mesh
    var dark = false
    var body: some View {
        ZStack {
            if dark { Color(hex: 0x0E0B24) } else { mesh }
            Text("x")
                .font(.system(size: 760, weight: .heavy, design: .rounded))
                .foregroundStyle(dark ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x8B7BFF), Color(hex: 0xFF5FA2)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color.white))
                .offset(y: -70)
                .shadow(color: .black.opacity(dark ? 0 : 0.18), radius: 30, y: 20)
        }
    }
}

struct IconB: View { // stacked wallet cards + plus
    var dark = false
    var body: some View {
        ZStack {
            if dark { Color(hex: 0x0E0B24) } else { mesh }
            RoundedRectangle(cornerRadius: 90, style: .continuous)
                .fill(.white.opacity(dark ? 0.12 : 0.35))
                .frame(width: 640, height: 420).rotationEffect(.degrees(-12)).offset(x: -30, y: -90)
            RoundedRectangle(cornerRadius: 90, style: .continuous)
                .fill(dark ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x6A5CFF), Color(hex: 0xD946EF)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color.white))
                .frame(width: 660, height: 430).offset(x: 10, y: 60)
                .shadow(color: .black.opacity(0.2), radius: 40, y: 24)
            Circle().fill(Color(hex: 0xFF4F9A)).frame(width: 250, height: 250).offset(x: 230, y: 200)
                .overlay { Image(systemName: "plus").font(.system(size: 150, weight: .black)).foregroundStyle(.white).offset(x: 230, y: 200) }
                .shadow(color: .black.opacity(0.25), radius: 20, y: 10)
            Capsule().fill(dark ? Color.white.opacity(0.85) : Color(hex: 0x5B4BFF).opacity(0.85)).frame(width: 260, height: 46).offset(x: -150, y: 20)
            Capsule().fill(dark ? Color.white.opacity(0.4) : Color(hex: 0x5B4BFF).opacity(0.35)).frame(width: 170, height: 46).offset(x: -195, y: 100)
        }
    }
}

struct IconC: View { // donut chart
    var dark = false
    let colors = [0xFF9F2E, 0xFF4F9A, 0x8B5CF6, 0x14C27A, 0x3B82F6]
    let parts = [0.32, 0.24, 0.18, 0.14, 0.12]
    var body: some View {
        ZStack {
            Color(hex: dark ? 0x0E0B24 : 0xFFFFFF)
            ForEach(parts.indices, id: \.self) { i in
                let start = parts.prefix(i).reduce(0, +)
                Circle()
                    .trim(from: start + 0.012, to: start + parts[i] - 0.012)
                    .stroke(Color(hex: colors[i]), style: StrokeStyle(lineWidth: 170, lineCap: .round))
                    .frame(width: 560, height: 560)
                    .rotationEffect(.degrees(-90))
            }
            Text("x")
                .font(.system(size: 300, weight: .heavy, design: .rounded))
                .foregroundStyle(dark ? Color.white : Color(hex: 0x1C1640))
                .offset(y: -30)
        }
    }
}

struct IconD: View { // coin with arrow, mesh
    var dark = false
    var body: some View {
        ZStack {
            if dark { Color(hex: 0x0E0B24) } else { mesh }
            Circle()
                .fill(dark ? AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x6A5CFF), Color(hex: 0xFF5FA2)], startPoint: .topLeading, endPoint: .bottomTrailing)) : AnyShapeStyle(Color.white))
                .frame(width: 640, height: 640)
                .shadow(color: .black.opacity(0.22), radius: 40, y: 24)
            Image(systemName: "arrow.down.right")
                .font(.system(size: 330, weight: .black))
                .foregroundStyle(dark ? AnyShapeStyle(Color.white) : AnyShapeStyle(LinearGradient(colors: [Color(hex: 0x5B4BFF), Color(hex: 0xE0479E)], startPoint: .topLeading, endPoint: .bottomTrailing)))
        }
    }
}

struct IconInk: View { // DESIGN.md: ink, paper cards, lime capture button. No gradients.
    var dark = false
    var body: some View {
        ZStack {
            Color(hex: dark ? 0x0B0820 : 0x3B2FE0)
            RoundedRectangle(cornerRadius: 86, style: .continuous)
                .fill(dark ? Color(hex: 0x2A2296) : Color.white.opacity(0.28))
                .frame(width: 620, height: 400).rotationEffect(.degrees(-10)).offset(x: -40, y: -100)
            RoundedRectangle(cornerRadius: 86, style: .continuous)
                .fill(dark ? Color(hex: 0x3B2FE0) : Color.white)
                .frame(width: 640, height: 410).offset(x: 0, y: 50)
            Capsule().fill(dark ? Color.white.opacity(0.9) : Color(hex: 0x3B2FE0)).frame(width: 250, height: 44).offset(x: -150, y: 10)
            Capsule().fill(dark ? Color.white.opacity(0.45) : Color(hex: 0x3B2FE0).opacity(0.35)).frame(width: 160, height: 44).offset(x: -195, y: 88)
            // Currency stamp motif.
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(dark ? Color.white.opacity(0.9) : Color(hex: 0x3B2FE0), lineWidth: 12)
                .frame(width: 128, height: 72).offset(x: 170, y: -60)
            Circle().fill(Color(hex: 0xC6F23E)).frame(width: 270, height: 270).offset(x: 225, y: 215)
            Image(systemName: "plus").font(.system(size: 160, weight: .black)).foregroundStyle(Color(hex: 0x1B1464)).offset(x: 225, y: 215)
        }
    }
}

@MainActor func save<V: View>(_ view: V, _ name: String) {
    let renderer = ImageRenderer(content: view.frame(width: 1024, height: 1024))
    renderer.scale = 1
    guard let image = renderer.cgImage else { print("fail", name); return }
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: name))
    print(name)
}

@MainActor func run() {
    save(IconA(), "A.png"); save(IconA(dark: true), "A-dark.png")
    save(IconB(), "B.png"); save(IconB(dark: true), "B-dark.png")
    save(IconC(), "C.png"); save(IconC(dark: true), "C-dark.png")
    save(IconD(), "D.png"); save(IconD(dark: true), "D-dark.png")
    save(IconInk(), "Ink.png"); save(IconInk(dark: true), "Ink-dark.png")
}
MainActor.assumeIsolated { run() }
