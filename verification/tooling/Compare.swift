import AVFoundation
import AppKit
import Foundation
import ImageIO

struct Recording {
  let file: String
  let y: Int
  let events: [Double]  // press, release, press, release, tap
  let middle: Double
}
// Input timestamps mark the visible state changes in each independent recording.
// The Flutter capture contains two rows from the same screen recorded in sequence.
guard CommandLine.arguments.count == 5 else {
  fatalError("Pass a theme and the three timestamp lists from render.sh")
}
let mode = CommandLine.arguments[1]
let dark = mode == "dark"
let recordings: [Recording] = (0..<3).map { index in
  let t = CommandLine.arguments[2 + index].split(separator: ",").map { Double($0)! }
  return Recording(
    file: "captures/" + (index == 0 ? "swiftui" : "flutter") + "-" + mode + ".mov",
    y: index == 2 ? 621 : 297, events: Array(t.prefix(5)), middle: t[5])
}
struct Clip {
  var times = [Double]()
  var frames = [CGImage]()
  mutating func load(_ input: Recording) throws {
    let asset = AVURLAsset(url: URL(fileURLWithPath: input.file))
    let reader = try AVAssetReader(asset: asset)
    let track = asset.tracks(withMediaType: .video)[0]
    let output = AVAssetReaderTrackOutput(
      track: track,
      outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
    output.alwaysCopiesSampleData = false
    reader.add(output)
    reader.startReading()
    while let sample = output.copyNextSampleBuffer() {
      let time = CMSampleBufferGetPresentationTimeStamp(sample).seconds
      if time > input.events[4] + 1.2 { break }
      if time < input.events[0] - 1.5 && !frames.isEmpty { continue }
      guard let p = CMSampleBufferGetImageBuffer(sample) else { continue }
      CVPixelBufferLockBaseAddress(p, .readOnly)
      defer { CVPixelBufferUnlockBaseAddress(p, .readOnly) }
      let row = CVPixelBufferGetBytesPerRow(p)
      let src = CVPixelBufferGetBaseAddress(p)! + input.y * row + 886 * 4
      let ctx = CGContext(
        data: nil, width: 272, height: 144, bitsPerComponent: 8, bytesPerRow: 1088, space: space,
        bitmapInfo: flags)!
      for y in 0..<144 { memcpy(ctx.data! + 1088 * y, src + row * y, 1088) }
      frames.append(ctx.makeImage()!)
      times.append(time)
    }
    reader.cancelReading()
  }
  func frame(_ time: Double) -> CGImage { frames[times.lastIndex(where: { $0 <= time }) ?? 0] }
}
let flags = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
let space = CGColorSpace(name: CGColorSpace.sRGB)!
var clips = [Clip(), Clip(), Clip()]
for i in 0..<3 { try clips[i].load(recordings[i]) }
let bg = NSColor(white: dark ? 0.08 : 0.957, alpha: 1)
let primary = NSColor(white: dark ? 0.99 : 0.08, alpha: 1)
let secondary = NSColor(white: dark ? 0.72 : 0.32, alpha: 1)
func start(_ ctx: CGContext) {
  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
  ctx.setFillColor(bg.cgColor)
  ctx.fill(CGRect(x: 0, y: 0, width: ctx.width, height: ctx.height))
}
func finish() { NSGraphicsContext.restoreGraphicsState() }
func text(
  _ str: String, _ x: Int, _ y: Int, _ size: CGFloat, _ strong: Bool = true,
  _ centered: Bool = false
) {
  let s = str as NSString
  let a: [NSAttributedString.Key: Any] = [
    .font: NSFont.systemFont(ofSize: size, weight: strong ? .semibold : .medium),
    .foregroundColor: strong ? primary : secondary,
  ]
  let w = s.size(withAttributes: a).width
  s.draw(at: NSPoint(x: CGFloat(x) - (centered ? w * 0.5 : 0), y: CGFloat(y)), withAttributes: a)
}
let titles = ["SwiftUI", "Flutter + SwiftUI", "Flutter shader"]
let subtitles = ["Native reference", "iOS 26 · Automatic", "Flutter renderer"]
func header(_ startX: Int, _ y: Int) {
  for i in 0..<3 {
    let center = startX + i * 300 + 136
    text(titles[i], center, y, 24, true, true)
    text(subtitles[i], center, y - 24, 17, false, true)
  }
}
func renderSheet() {
  let c = CGContext(
    data: nil, width: 1060, height: 914, bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: flags)!
  start(c)
  header(162, 853)
  let states = ["On", "Hold on", "Drag left", "Off", "Hold off"]
  for n in 0..<5 {
    let y = 658 - n * 160
    text(states[n], 30, y + 59, 21)
    for i in 0..<3 {
      let e = recordings[i].events
      let time = [e[0] - 0.4, e[0] + 0.78, recordings[i].middle, e[1] + 0.63, e[2] + 0.46][n]
      c.draw(clips[i].frame(time), in: CGRect(x: 162 + i * 300, y: y, width: 272, height: 144))
    }
  }
  finish()
  let url = URL(fileURLWithPath: "comparison-\(mode).png")
  let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil)!
  CGImageDestinationAddImage(dest, c.makeImage()!, nil)
  precondition(CGImageDestinationFinalize(dest))
}
renderSheet()

func renderMovie() throws {
  let url = URL(fileURLWithPath: "comparison-\(mode).mp4")
  let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
  let w = 928
  let h = 310
  let input = AVAssetWriterInput(
    mediaType: .video,
    outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: w, AVVideoHeightKey: h,
      AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 4_200_000],
    ])
  let adaptor = AVAssetWriterInputPixelBufferAdaptor(
    assetWriterInput: input,
    sourcePixelBufferAttributes: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
      kCVPixelBufferWidthKey as String: w, kCVPixelBufferHeightKey as String: h,
    ])
  writer.add(input)
  precondition(writer.startWriting())
  writer.startSession(atSourceTime: .zero)
  var frameNumber: Int64 = 0
  // Trim pauses between gestures. Each segment plays at capture speed.
  let parts = [
    (-0.6, 0.74, "Press and hold"), (-1.71, 0.80, "Drag left and release"),
    (-0.12, 0.44, "Press and hold"), (-1.58, 0.78, "Drag right and release"), (-0.21, 1.04, "Tap"),
  ]
  for (idx, part) in parts.enumerated() {
    for j in 0..<Int(round((part.1 - part.0) * 30)) {
      autoreleasepool {
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.005) }
        var out: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, adaptor.pixelBufferPool!, &out)
        let pixel = out!
        CVPixelBufferLockBaseAddress(pixel, [])
        let c = CGContext(
          data: CVPixelBufferGetBaseAddress(pixel), width: w, height: h, bitsPerComponent: 8,
          bytesPerRow: CVPixelBufferGetBytesPerRow(pixel), space: space, bitmapInfo: flags)!
        start(c)
        header(28, 255)
        for i in 0..<3 {
          let t = recordings[i].events[idx] + part.0 + Double(j) / 30.0
          c.draw(clips[i].frame(t), in: CGRect(x: 28 + i * 300, y: 66, width: 272, height: 144))
        }
        text(part.2, 464, 22, 21, true, true)
        finish()
        CVPixelBufferUnlockBaseAddress(pixel, [])
        precondition(
          adaptor.append(pixel, withPresentationTime: CMTime(value: frameNumber, timescale: 30)))
        frameNumber += 1
      }
    }
  }
  input.markAsFinished()
  let done = DispatchSemaphore(value: 0)
  writer.finishWriting { done.signal() }
  done.wait()
  if let e = writer.error { throw e }
}
try renderMovie()
