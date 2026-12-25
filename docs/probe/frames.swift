import AVFoundation
import AppKit
import Foundation

let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let generator = AVAssetImageGenerator(asset: asset)
generator.requestedTimeToleranceBefore = .zero
generator.requestedTimeToleranceAfter = .zero
generator.maximumSize = CGSize(width: 260, height: 600)
for text in CommandLine.arguments.dropFirst(2) {
    guard let time = Double(text) else { continue }
    guard let image = try? generator.copyCGImage(at: CMTime(seconds: time, preferredTimescale: 600), actualTime: nil)
    else { continue }
    let jpeg = NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.6])
    print("FRAME \(text) \(jpeg?.base64EncodedString() ?? "none")")
}
