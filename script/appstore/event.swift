// event.swift — In-App Event media: the event card shown in search results (1920x1080) and the event
// details page header (1080x1920). No text: Apple sets the event name and description over and under them
// in every language.
// swift script/appstore/event.swift <raw dir with en-US-*.png> <app icon png> <out dir>
import AppKit
import SwiftUI

extension Color {
    init(hex: Int) { self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255) }
}

/// A raw 1320x2868 screenshot in the same frame as the App Store screenshots.
struct Phone: View {
    let image: NSImage
    let width: CGFloat

    var body: some View {
        let radius = width * 120 / 1060
        Image(nsImage: image)
            .resizable()
            .frame(width: width, height: width * 2868 / 1320)
            .clipShape(.rect(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Color.black.opacity(0.08), lineWidth: width / 180)
            }
            .shadow(color: .black.opacity(0.18), radius: width / 18, y: width / 36)
    }
}

struct Icon: View {
    let image: NSImage
    let side: CGFloat

    var body: some View {
        Image(nsImage: image)
            .resizable()
            .frame(width: side, height: side)
            .clipShape(.rect(cornerRadius: side * 0.2237, style: .continuous))
            .shadow(color: .black.opacity(0.18), radius: side / 10, y: side / 20)
    }
}

/// Search results and the Today tab crop the edges, so the icon and the phones stay inside the middle.
struct Card: View {
    let icon: NSImage
    let lock: NSImage
    let overview: NSImage

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color(hex: 0xF4F2EC)
            Icon(image: icon, side: 340)
                .offset(x: 250, y: 370)
            Phone(image: overview, width: 540)
                .offset(x: 1190, y: 230)
            Phone(image: lock, width: 560)
                .offset(x: 760, y: 150)
        }
        .frame(width: 1920, height: 1080, alignment: .topLeading)
        .clipped()
    }
}

/// The App Store sets the event name over the lower part, so it stays plain; the event page shows the
/// app icon itself.
struct Details: View {
    let lock: NSImage

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0xF4F2EC)
            Phone(image: lock, width: 560)
                .padding(.top, 150)
        }
        .frame(width: 1080, height: 1920, alignment: .top)
        .clipped()
    }
}

@MainActor func write(_ view: some View, to path: String) {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1
    let rep = NSBitmapImageRep(cgImage: renderer.cgImage!)
    try! rep.representation(using: .jpeg, properties: [.compressionFactor: 0.92])!.write(to: URL(fileURLWithPath: path))
    print(path)
}

@MainActor func run() {
    let args = CommandLine.arguments
    let raw = args[1], out = args[3]
    let icon = NSImage(contentsOfFile: args[2])!
    let lock = NSImage(contentsOfFile: "\(raw)/en-US-3-lock.png")!
    let overview = NSImage(contentsOfFile: "\(raw)/en-US-5-overview.png")!
    try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    write(Card(icon: icon, lock: lock, overview: overview), to: "\(out)/event-card.jpg")
    write(Details(lock: lock), to: "\(out)/event-details.jpg")
}

MainActor.assumeIsolated { run() }
