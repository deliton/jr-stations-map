import AppKit
import MapKit

setbuf(stdout, nil)
let places = try JSONSerialization.jsonObject(with: Data(contentsOf: URL(fileURLWithPath: "probe/places.json"))) as! [[Any]]
let folder = URL(fileURLWithPath: "build/shots")
try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
var frames: [String: [Double]] = [:]
_ = NSApplication.shared

@MainActor func shoot(_ place: [Any]) async {
    let name = place[0] as! String, lat = place[1] as! Double, lon = place[2] as! Double, span = place[3] as! Double
    let style = place[4] as! String
    let options = MKMapSnapshotter.Options()
    options.region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: lat, longitude: lon),
        span: MKCoordinateSpan(latitudeDelta: span * 0.8, longitudeDelta: span))
    options.size = NSSize(width: 430, height: 430)
    options.appearance = NSAppearance(named: style == "dark" ? .darkAqua : .aqua)
    if style == "satellite" {
        options.preferredConfiguration = MKImageryMapConfiguration(elevationStyle: .flat)
    } else {
        let map = MKStandardMapConfiguration(elevationStyle: .flat, emphasisStyle: .muted)
        map.pointOfInterestFilter = .excludingAll
        options.preferredConfiguration = map
    }
    do {
        let shot = try await MKMapSnapshotter(options: options).start()
        let a = shot.point(for: CLLocationCoordinate2D(latitude: lat, longitude: lon))
        let b = shot.point(for: CLLocationCoordinate2D(latitude: lat + 0.002, longitude: lon + 0.002))
        let image = NSBitmapImageRep(data: shot.image.tiffRepresentation!)!
        frames[name] = [lat, lon, a.x, a.y, b.x, b.y, shot.image.size.width, shot.image.size.height, Double(image.pixelsWide)]
        try image.representation(using: .png, properties: [:])!.write(to: folder.appendingPathComponent("\(name).png"))
        print("ok", name, image.pixelsWide)
    } catch { print("failed", name, error) }
}

Task { @MainActor in
    for place in places { await shoot(place) }
    try! JSONSerialization.data(withJSONObject: frames).write(to: folder.appendingPathComponent("frames.json"))
    exit(0)
}
NSApplication.shared.run()
