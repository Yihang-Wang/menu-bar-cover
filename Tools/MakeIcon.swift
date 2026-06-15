import AppKit

let outputPath = CommandLine.arguments.dropFirst().first ?? "build/AppIcon.iconset"
let outputURL = URL(fileURLWithPath: outputPath)
let fileManager = FileManager.default

try? fileManager.removeItem(at: outputURL)
try fileManager.createDirectory(at: outputURL, withIntermediateDirectories: true)

let icons: [(name: String, size: CGFloat)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

func drawIcon(size: CGFloat) -> NSImage {
    let image = NSImage(size: NSSize(width: size, height: size))
    image.lockFocus()

    let rect = NSRect(x: 0, y: 0, width: size, height: size)
    let radius = size * 0.22

    NSColor(calibratedRed: 0.03, green: 0.035, blue: 0.045, alpha: 1).setFill()
    NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()

    let glowRect = rect.insetBy(dx: size * 0.08, dy: size * 0.08)
    NSColor(calibratedRed: 0.13, green: 0.47, blue: 0.95, alpha: 0.82).setStroke()
    let glowPath = NSBezierPath(roundedRect: glowRect, xRadius: radius * 0.72, yRadius: radius * 0.72)
    glowPath.lineWidth = max(2, size * 0.026)
    glowPath.stroke()

    let barRect = NSRect(
        x: size * 0.14,
        y: size * 0.34,
        width: size * 0.72,
        height: size * 0.22
    )
    NSColor.black.setFill()
    NSBezierPath(roundedRect: barRect, xRadius: size * 0.055, yRadius: size * 0.055).fill()

    NSColor.white.withAlphaComponent(0.88).setStroke()
    let barPath = NSBezierPath(roundedRect: barRect, xRadius: size * 0.055, yRadius: size * 0.055)
    barPath.lineWidth = max(1.5, size * 0.012)
    barPath.stroke()

    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = .center

    let markAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size * 0.23, weight: .heavy),
        .foregroundColor: NSColor.white,
        .paragraphStyle: paragraph
    ]
    "MB".draw(
        in: NSRect(x: 0, y: size * 0.58, width: size, height: size * 0.28),
        withAttributes: markAttributes
    )

    let lineAttributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedSystemFont(ofSize: size * 0.055, weight: .semibold),
        .foregroundColor: NSColor.white.withAlphaComponent(0.72),
        .paragraphStyle: paragraph
    ]
    "MENU BAR COVER".draw(
        in: NSRect(x: 0, y: size * 0.17, width: size, height: size * 0.08),
        withAttributes: lineAttributes
    )

    image.unlockFocus()
    return image
}

func writePNG(_ image: NSImage, to url: URL) throws {
    guard
        let tiff = image.tiffRepresentation,
        let bitmap = NSBitmapImageRep(data: tiff),
        let data = bitmap.representation(using: .png, properties: [:])
    else {
        throw NSError(domain: "MenuBarCoverIcon", code: 1)
    }
    try data.write(to: url)
}

for icon in icons {
    let image = drawIcon(size: icon.size)
    try writePNG(image, to: outputURL.appendingPathComponent(icon.name))
}
