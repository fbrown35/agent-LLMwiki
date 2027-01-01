// Draws the app's icon: a note that holds a map of linked notes, one of them open. After a change, run
// `swift icon/draw.swift` in the package's folder; it writes icon/app.icns and icon/app.ico.
import AppKit

func rgb(_ hex: Int, _ a: CGFloat = 1) -> CGColor {
    CGColor(srgbRed: CGFloat(hex >> 16) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: a)
}

/// `margin` is the empty edge in 1024ths, which macOS expects and Windows does not.
func draw(_ size: Int, margin: CGFloat) -> CGContext {
    let c = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: size * 4,
                      space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
    let side = 1024 - margin * 2
    c.scaleBy(x: CGFloat(size) / 1024, y: CGFloat(size) / 1024)
    c.translateBy(x: margin, y: margin)
    c.scaleBy(x: side / 824, y: side / 824)
    let plate = CGPath(roundedRect: CGRect(x: 0, y: 0, width: 824, height: 824), cornerWidth: 185, cornerHeight: 185, transform: nil)
    c.saveGState()
    c.addPath(plate)
    c.clip()
    c.drawLinearGradient(CGGradient(colorsSpace: nil, colors: [rgb(0xFFFFFF), rgb(0xE9E6F8)] as CFArray, locations: nil)!,
                         start: CGPoint(x: 200, y: 824), end: CGPoint(x: 624, y: 0), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    // Keeps the white plate apart from a white background.
    c.addPath(plate)
    c.setStrokeColor(rgb(0xC9C1EC))
    c.setLineWidth(16)
    c.strokePath()
    c.restoreGState()

    c.setLineJoin(.round)
    func shape(_ points: [(CGFloat, CGFloat)], _ ink: CGColor, _ round: CGFloat) {
        c.addLines(between: points.map { CGPoint(x: $0.0, y: $0.1) })
        c.closePath()
        c.setFillColor(ink); c.setStrokeColor(ink); c.setLineWidth(round)
        c.drawPath(using: .fillStroke)
    }
    shape([(200, 150), (200, 674), (500, 674), (624, 550), (624, 150)], rgb(0x6950D7), 60)
    shape([(500, 690), (500, 550), (640, 550)], rgb(0xB9ABF5), 24)

    // Bolder in the smallest sizes, to stay visible.
    let small = size < 48
    let a = CGPoint(x: 290, y: 440), b = CGPoint(x: 520, y: 360), d = CGPoint(x: 350, y: 220)
    c.setStrokeColor(rgb(0xFFFFFF, 0.75))
    c.setLineWidth(small ? 40 : 26)
    c.addLines(between: [a, b, d])
    c.closePath()
    c.strokePath()
    for (p, r, ink) in [(a, small ? 66 : 54, rgb(0xFFFFFF)), (d, small ? 66 : 54, rgb(0xFFFFFF)), (b, small ? 84 : 68, rgb(0xFFC94D))] as [(CGPoint, CGFloat, CGColor)] {
        c.setFillColor(ink)
        c.fillEllipse(in: CGRect(x: p.x - r, y: p.y - r, width: r * 2, height: r * 2))
    }
    return c
}

func png(_ c: CGContext) -> Data { NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])! }

let set = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: set) }
for s in [16, 32, 128, 256, 512] {
    try png(draw(s, margin: 100)).write(to: set.appendingPathComponent("icon_\(s)x\(s).png"))
    try png(draw(s * 2, margin: 100)).write(to: set.appendingPathComponent("icon_\(s)x\(s)@2x.png"))
}
let util = try Process.run(URL(fileURLWithPath: "/usr/bin/iconutil"), arguments: ["-c", "icns", set.path, "-o", "icon/app.icns"])
util.waitUntilExit()
precondition(util.terminationStatus == 0)

func le(_ v: Int, _ bytes: Int) -> Data { Data((0..<bytes).map { UInt8(v >> ($0 * 8) & 255) }) }

/// The form older readers want for all but the largest: a header, rows from the bottom, an empty mask.
func dib(_ s: Int) -> Data {
    let c = draw(s, margin: 20)
    let px = c.data!.assumingMemoryBound(to: UInt8.self)
    var d = le(40, 4) + le(s, 4) + le(s * 2, 4) + le(1, 2) + le(32, 2) + Data(count: 24)
    for y in (0..<s).reversed() {
        for x in 0..<s {
            let p = y * s * 4 + x * 4, a = Int(px[p + 3])
            for k in 0..<3 { d.append(UInt8(a == 0 ? 0 : min(255, Int(px[p + k]) * 255 / a))) }
            d.append(UInt8(a))
        }
    }
    return d + Data(count: (s + 31) / 32 * 4 * s)
}
let images = [16, 20, 24, 32, 40, 48, 64, 128].map { ($0, dib($0)) } + [(256, png(draw(256, margin: 20)))]
var ico = le(0, 2) + le(1, 2) + le(images.count, 2), at = 6 + 16 * images.count
for (s, d) in images {
    ico += le(s & 255, 1) + le(s & 255, 1) + le(0, 2) + le(1, 2) + le(32, 2) + le(d.count, 4) + le(at, 4)
    at += d.count
}
for (_, d) in images { ico += d }
try ico.write(to: URL(fileURLWithPath: "icon/app.ico"))
