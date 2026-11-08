// creative.swift — product page creative assets: the header (21:9, 3840x1646) and the search results asset
// (3:2, 3840x2560). No text, so one image serves every language. Apple crops them differently on each device,
// so everything that matters sits in the middle.
// swift script/appstore/creative.swift <raw dir with en-US-*.png> <out dir>
// Upload with docs/aso/tools/assets.py.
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
                    .stroke(Color.white.opacity(0.25), lineWidth: width / 180)
            }
            .shadow(color: .black.opacity(0.35), radius: width / 14, y: width / 30)
    }
}

/// Three phones in a row, the middle one in front and higher, cut by the bottom edge.
struct Row: View {
    let left: NSImage
    let middle: NSImage
    let right: NSImage
    let size: CGSize
    let middleWidth: CGFloat
    let sideWidth: CGFloat
    let top: CGFloat
    let sideDrop: CGFloat
    let spacing: CGFloat

    var body: some View {
        ZStack(alignment: .top) {
            Color(hex: 0x3B2FE0)
            Phone(image: left, width: sideWidth)
                .offset(x: -spacing, y: top + sideDrop)
            Phone(image: right, width: sideWidth)
                .offset(x: spacing, y: top + sideDrop)
            Phone(image: middle, width: middleWidth)
                .offset(y: top)
        }
        .frame(width: size.width, height: size.height, alignment: .top)
        .clipped()
    }
}

@MainActor func write(_ view: some View, to path: String) {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1
    // App Store creative assets can't have an alpha channel.
    let image = renderer.cgImage!
    let context = CGContext(
        data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue,
    )!
    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
    let rep = NSBitmapImageRep(cgImage: context.makeImage()!)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: path))
    print(path)
}

@MainActor func run() {
    let args = CommandLine.arguments
    let raw = args[1], out = args[2]
    func shot(_ name: String) -> NSImage { NSImage(contentsOfFile: "\(raw)/en-US-\(name).png")! }
    try? FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
    write(Row(
        left: shot("3-lock"), middle: shot("5-overview"), right: shot("6-analytics"),
        size: CGSize(width: 3840, height: 1646), middleWidth: 720, sideWidth: 620,
        top: 190, sideDrop: 170, spacing: 640,
    ), to: "\(out)/header.png")
    write(Row(
        left: shot("3-lock"), middle: shot("5-overview"), right: shot("6-analytics"),
        size: CGSize(width: 3840, height: 2560), middleWidth: 1040, sideWidth: 900,
        top: 260, sideDrop: 260, spacing: 920,
    ), to: "\(out)/search.png")
}

MainActor.assumeIsolated { run() }
