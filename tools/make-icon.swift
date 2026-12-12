// Cuts the icon out of its flat background and writes a 1024×1024 macOS icon master.
// usage: swift tools/make-icon.swift <source.png> <out.png>
import AppKit

let args = CommandLine.arguments
guard args.count == 3, let source = NSImage(contentsOfFile: args[1])?.cgImage(forProposedRect: nil, context: nil, hints: nil)
else { fatalError("usage: make-icon.swift <source.png> <out.png>") }

let (w, h) = (source.width, source.height)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let info = CGImageAlphaInfo.premultipliedLast.rawValue
var px = [UInt8](repeating: 0, count: w * h * 4)
px.withUnsafeMutableBytes { buffer in
    let ctx = CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)!
    ctx.draw(source, in: CGRect(x: 0, y: 0, width: w, height: h))
}

// How colorful a pixel is. The background and the drop shadow are near-gray, the icon's rim is saturated,
// so this separates the icon from its shadow where plain color distance cannot.
let bg = (Double(px[0]), Double(px[1]), Double(px[2]))
func distance(_ i: Int) -> Double {
    let c = px[(i * 4)..<(i * 4 + 3)]
    return Double(c.max()! - c.min()!)
}

// Flood from the border through background-like pixels, so light areas inside the icon stay opaque.
let (low, high) = (30.0, 90.0)  // below low: background and drop shadow; above high: icon
var outside = [Bool](repeating: false, count: w * h)
var stack: [Int] = []
for x in 0..<w { stack += [x, (h - 1) * w + x] }
for y in 0..<h { stack += [y * w, y * w + w - 1] }
while let i = stack.popLast() {
    if outside[i] || distance(i) >= high { continue }
    outside[i] = true
    let (x, y) = (i % w, i / w)
    if x > 0 { stack.append(i - 1) }
    if x < w - 1 { stack.append(i + 1) }
    if y > 0 { stack.append(i - w) }
    if y < h - 1 { stack.append(i + w) }
}

// Edge pixels get partial alpha and lose the background color that was blended into them.
var (minX, minY, maxX, maxY) = (w, h, 0, 0)
for i in 0..<(w * h) {
    let alpha = outside[i] ? max(0, min(1, (distance(i) - low) / (high - low))) : 1
    for (c, base) in [bg.0, bg.1, bg.2].enumerated() {
        let color = alpha > 0 ? (Double(px[i * 4 + c]) - base * (1 - alpha)) / alpha : 0
        px[i * 4 + c] = UInt8(max(0, min(255, color)) * alpha)  // premultiplied
    }
    px[i * 4 + 3] = UInt8(alpha * 255)
    if alpha > 0.5 {
        (minX, maxX) = (min(minX, i % w), max(maxX, i % w))
        (minY, maxY) = (min(minY, i / w), max(maxY, i / w))
    }
}
let cut = px.withUnsafeMutableBytes { buffer in
    CGContext(data: buffer.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info)!.makeImage()!
}
let side = max(maxX - minX, maxY - minY) + 1
let crop = cut.cropping(to: CGRect(x: (minX + maxX + 1 - side) / 2, y: (minY + maxY + 1 - side) / 2, width: side, height: side))!
print("icon bounds: x \(minX)...\(maxX), y \(minY)...\(maxY)")

// macOS icon grid: 824pt artwork centered on a 1024pt canvas.
let out = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: info)!
out.interpolationQuality = .high
out.draw(crop, in: CGRect(x: 100, y: 100, width: 824, height: 824))
let png = NSBitmapImageRep(cgImage: out.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: args[2]))
