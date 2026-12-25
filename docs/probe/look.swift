import AVFoundation
import CoreGraphics
import Foundation

let wide = 196
let high = 426

func gray(_ image: CGImage) -> [Int] {
    var bytes = [UInt8](repeating: 0, count: wide * high)
    bytes.withUnsafeMutableBytes { raw in
        let context = CGContext(
            data: raw.baseAddress, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: wide,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        context?.draw(image, in: CGRect(x: 0, y: 0, width: wide, height: high))
    }
    return bytes.map(Int.init)
}

func cost(_ a: [Int], _ b: [Int], _ shift: Int) -> Double {
    var sum = 0
    var count = 0
    for y in stride(from: 85, to: 190, by: 2) {
        for x in stride(from: 32, to: wide - 32, by: 2) {
            sum += abs(b[y * wide + x] - a[y * wide + x - shift])
            count += 1
        }
    }
    return Double(sum) / Double(count)
}

let asset = AVURLAsset(url: URL(fileURLWithPath: CommandLine.arguments[1]))
let generator = AVAssetImageGenerator(asset: asset)
generator.requestedTimeToleranceBefore = .zero
generator.requestedTimeToleranceAfter = .zero
let length = CMTimeGetSeconds(asset.duration)
print("LOOK length \(length) \(CommandLine.arguments[1])")
var last: [Int]?
var time = Double(CommandLine.arguments.count > 2 ? CommandLine.arguments[2] : "0") ?? 0
var quiet = 0
while time < length {
    if let image = try? generator.copyCGImage(at: CMTime(seconds: time, preferredTimescale: 600), actualTime: nil) {
        let now = gray(image)
        if let last {
            let still = cost(last, now, 0)
            let best = (-32...32).map { ($0, cost(last, now, $0)) }.min { $0.1 < $1.1 } ?? (0, 0)
            if still > 0.6 || best.0 != 0 {
                print("LOOK \(String(format: "%.1f", time)) quiet \(quiet) still \(String(format: "%.2f", still)) shift \(best.0 * 2) left \(String(format: "%.2f", best.1))")
                quiet = 0
            } else {
                quiet += 1
            }
        }
        last = now
    }
    time += 0.1
}
