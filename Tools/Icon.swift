import CoreGraphics
import Foundation
import ImageIO

// A horizontal pair of chevrons around a mouse wheel. Render at each native size.
let folder = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
for size in [16, 32, 128, 256, 512] {
  for scale in [1, 2] {
    let pixels = size * scale
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let c = CGContext(
      data: nil, width: pixels, height: pixels, bitsPerComponent: 8, bytesPerRow: 0, space: space,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let k = CGFloat(pixels) / 1024
    c.scaleBy(x: k, y: k)
    func rounded(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> CGPath {
      CGPath(
        roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r,
        transform: nil)
    }
    let blue = CGColor(red: 0.13, green: 0.20, blue: 0.63, alpha: 1)
    let teal = CGColor(red: 0.06, green: 0.71, blue: 0.78, alpha: 1)
    let ice = CGColor(red: 0.96, green: 1, blue: 1, alpha: 1)
    let tile = rounded(100, 100, 824, 824, 190)
    c.saveGState()
    c.setShadow(
      offset: CGSize(width: 0, height: -12 * k), blur: 23 * k, color: CGColor(gray: 0, alpha: 0.35))
    c.addPath(tile)
    c.setFillColor(blue)
    c.fillPath()
    c.restoreGState()
    c.addPath(tile)
    c.clip()
    let gradient = CGGradient(colorsSpace: space, colors: [teal, blue] as CFArray, locations: nil)!
    c.drawLinearGradient(
      gradient, start: CGPoint(x: 200, y: 924), end: CGPoint(x: 770, y: 100),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.setFillColor(ice)
    c.addPath(rounded(400, 274, 224, 476, 112))
    c.fillPath()
    c.setFillColor(blue)
    c.addPath(rounded(479, 525, 66, 146, 33))
    c.fillPath()
    c.setLineWidth(62)
    c.setLineCap(.round)
    c.setLineJoin(.round)
    c.setStrokeColor(ice)
    for d: CGFloat in [-1, 1] {
      c.move(to: CGPoint(x: 512 + d * 203, y: 612))
      c.addLine(to: CGPoint(x: 512 + d * 300, y: 512))
      c.addLine(to: CGPoint(x: 512 + d * 203, y: 412))
      c.strokePath()
    }
    let name = "icon_\(size)x\(size)" + (scale == 2 ? "@2x" : "") + ".png"
    let out = CGImageDestinationCreateWithURL(
      folder.appendingPathComponent(name) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(out, c.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(out))
  }
}
