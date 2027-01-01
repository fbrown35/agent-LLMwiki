// Makes a bot's icon from any picture macOS can read, as RGBA pixels:
//   picture <from> <to> <most>                     the whole picture, its long edge at most <most>; prints its size
//   picture <from> <to> <side> <x> <y> <size>      a square of it with rounded corners, side x side pixels
// <x> and <y> are the square's top left corner in parts of the width and height, <size> its edge in parts of the long edge.
import AppKit
import ImageIO

let args = CommandLine.arguments
let square = args.dropFirst(4).compactMap { Double($0) }.filter { $0.isFinite }
guard args.count == 4 || (args.count == 7 && square.count == 3 && square[2] > 0), let side = Int(args[3]), side > 0 else { exit(2) }
// Upright whichever way the camera was held, and no larger than the icon needs.
let options = [
    kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
    kCGImageSourceThumbnailMaxPixelSize: args.count == 4 ? side : Int(min(8192, Double(side * 2) / square[2])),
] as CFDictionary
guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
    let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options),
    case let (wide, high) = args.count == 4 ? (image.width, image.height) : (side, side),
    let canvas = CGContext(
        data: nil, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: wide * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
else {
    print("이 그림은 읽을 수 없습니다.")
    exit(1)
}
canvas.interpolationQuality = .high
var w = CGFloat(image.width), h = CGFloat(image.height)
var at = CGPoint.zero
if args.count == 7 {
    let s = CGFloat(side), scale = s / (max(w, h) * square[2])
    w *= scale
    h *= scale
    // The canvas counts from the bottom.
    at = CGPoint(x: -square[0] * w, y: s - h + square[1] * h)
    canvas.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerWidth: s / 5, cornerHeight: s / 5, transform: nil))
    canvas.clip()
}
canvas.draw(image, in: CGRect(origin: at, size: CGSize(width: w, height: h)))
var pixels = [UInt8](UnsafeRawBufferPointer(start: canvas.data!, count: wide * high * 4))
// The window takes colors that are not multiplied by alpha.
for p in stride(from: 0, to: pixels.count, by: 4) where pixels[p + 3] > 0 {
    for c in p..<p + 3 { pixels[c] = UInt8(min(255, Int(pixels[c]) * 255 / Int(pixels[p + 3]))) }
}
do { try Data(pixels).write(to: URL(fileURLWithPath: args[2]), options: .atomic) } catch {
    print("그림을 저장할 수 없습니다.")
    exit(1)
}
print(wide, high)
