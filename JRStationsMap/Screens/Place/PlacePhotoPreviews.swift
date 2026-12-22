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

    static var fivePhotosAndALongName: PlaceContent {
        let sample = PlaceSample.place
        let place = PlaceDetail(
            id: "Q5771293", category: "museum",
            name: LocalizedText(japanese: "広島県立歴史博物館", english: "Hiroshima Prefectural Museum of History"),
            formalName: nil, city: LocalizedText(japanese: "福山市", english: "Fukuyama"),
            coordinate: sample.coordinate, founded: "1989", heightMeters: nil, heritage: nil,
            summary: LocalizedText(
                japanese: "広島県福山市の福山城公園にある博物館", english: "Museum in the park of Fukuyama Castle"),
            history: nil, notes: nil, website: sample.website, photos: photos(Array(mixed.prefix(5)))
        )
        return PlaceContent(place: place, stations: [])
    }
}

#Preview("Place · Photo shapes") {
    PlaceOverview(content: PlacePhotoSample.fivePhotosAndALongName, isAnimated: false, showsMap: false)
        .overlay(alignment: .topLeading) {
            JRIconButton(icon: .back, label: "戻る", kind: .floating) {}
                .padding(.horizontal, Space.pt16)
        }
        .environment(Router())
        .environment(\.photoStore, DrawnPhoto.store)
        .snapshot(delay: 0.5)
        .snapshot(waitForIdle: true, timeout: 15)
}

#Preview("Place · Last of many photos", traits: .sizeThatFitsLayout) {
    PlacePhotoCarousel(photos: PlacePhotoSample.photos(PlacePhotoSample.mixed), selected: 7)
        .padding(.bottom, Space.pt16)
        .background(Color(.bgPage))
        .frame(width: 375)
        .environment(\.photoStore, DrawnPhoto.store)
        .snapshot(delay: 0.5)
        .snapshot(waitForIdle: true, timeout: 15)
}
