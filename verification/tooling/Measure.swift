import CoreGraphics
import Foundation
import ImageIO

// The coordinates refer to the full-resolution sheets produced by Compare.swift.
let states = ["On", "Hold on", "Drag left", "Off", "Hold off"]
let centers = [298, 598, 898]
let width = 240
let height = 126

for path in CommandLine.arguments.dropFirst() {
  guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
    let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
    image.width == 1060, image.height == 914
  else {
    fatalError("Expected a 1060 × 914 comparison sheet")
  }
  let context = CGContext(
    data: nil, width: image.width, height: image.height,
    bitsPerComponent: 8, bytesPerRow: image.width * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
  let bytes = context.data!.assumingMemoryBound(to: UInt8.self)
  func pixel(_ x: Int, _ y: Int, _ channel: Int) -> Int {
    Int(bytes[(y * image.width + x) * 4 + channel])
  }
  print(path)
  for (row, state) in states.enumerated() {
    let y = 184 + row * 160
    var results = [Double]()
    for x in centers {
      if row == 0 {
        // Scan to the outermost green pixels. Avoid the white thumb on the vertical scan.
        func green(_ dx: Int, _ dy: Int) -> Bool {
          pixel(x + dx, y + dy, 1) - pixel(x + dx, y + dy, 0) > 70
        }
        let xs = (-115...115).filter { green($0, 0) }
        let ys = (-54...54).filter { green(-26, $0) }
        if let left = xs.first, let right = xs.last, let top = ys.first, let bottom = ys.last {
          print("Track at x=\(x)  \(right-left+1) × \(bottom-top+1) px")
        }
      }
      var total = 0
      for dx in (-width / 2)..<(width / 2) {
        for dy in (-height / 2)..<(height / 2) {
          for channel in 0..<3 {
            total += abs(pixel(x + dx, y + dy, channel) - pixel(centers[0] + dx, y + dy, channel))
          }
        }
      }
      let error = Double(total) / Double(width * height * 3)
      results.append((error * 10).rounded() / 10)
    }
    print(state, results.dropFirst())
  }
}
