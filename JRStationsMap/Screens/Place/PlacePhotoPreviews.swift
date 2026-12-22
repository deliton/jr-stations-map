import Prefire
import SwiftUI

enum PlacePhotoSample {
    static let mixed = [
        DrawnPhoto.landscape, DrawnPhoto.tall, DrawnPhoto.wide, DrawnPhoto.landscape, DrawnPhoto.tall,
        DrawnPhoto.wide, DrawnPhoto.landscape, DrawnPhoto.tall,
    ]

    static func photos(_ sizes: [CGSize]) -> [Photo] {
        sizes.enumerated().map { index, size in
            Photo(
                id: "Drawn-\(index).png", caption: nil, url: DrawnPhoto.url(size), largeURL: nil,
                width: Int(size.width), height: Int(size.height), author: "JR Stations Map", license: "CC0",
                sourceURL: nil
            )
        }
    }

    static func content(_ sizes: [CGSize]) -> PlaceContent {
        var place = PlaceSample.place
        place.photos = photos(sizes)
        return PlaceContent(place: place, stations: PlaceSample.toji.stations)
    }
}

#Preview("Place · Photo shapes") {
    PlaceOverview(content: PlacePhotoSample.content(PlacePhotoSample.mixed), isAnimated: false, showsMap: false)
        .screenChrome()
        .environment(Router())
        .environment(\.photoStore, DrawnPhoto.store)
        .snapshot(delay: 0.5)
        .snapshot(waitForIdle: true, timeout: 15)
}

#Preview("Place · Last of many photos", traits: .sizeThatFitsLayout) {
    PreviewPair(inset: 0) {
        PlacePhotoCarousel(photos: PlacePhotoSample.photos(PlacePhotoSample.mixed), selected: 7)
            .padding(.bottom, Space.pt16)
    }
    .environment(\.photoStore, DrawnPhoto.store)
    .snapshot(delay: 0.5)
    .snapshot(waitForIdle: true, timeout: 15)
}
