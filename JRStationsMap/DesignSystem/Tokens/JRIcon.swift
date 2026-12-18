import SwiftUI

enum JRIcon: String, CaseIterable, Identifiable {
    case chevronLeft = "IconChevronLeft"
    case chevronRight = "IconChevronRight"
    case arrowRight = "IconArrowRight"
    case close = "IconClose"
    case search = "IconSearch"
    case map = "IconMap"
    case mapPin = "IconMapPin"
    case navigation = "IconNavigation"
    case grid = "IconGrid"
    case eye = "IconEye"
    case museum = "IconMuseum"
    case food = "IconFood"
    case ramen = "IconRamen"
    case walk = "IconWalk"
    case platform = "IconPlatform"
    case train = "IconTrain"
    case clock = "IconClock"
    case tower = "IconTower"
    case torii = "IconTorii"
    case pagoda = "IconPagoda"
    case temple = "IconTemple"
    case star = "IconStar"
    case line = "IconLine"
    case atrium = "IconAtrium"
    case stairs = "IconStairs"
    case moon = "IconMoon"
    case gate = "IconGate"

    var id: String { rawValue }

    var name: String {
        String(rawValue.dropFirst(4))
    }
}

struct JRIconView: View {
    let icon: JRIcon
    var size = JRIconSize.medium

    var body: some View {
        Image(decorative: icon.rawValue)
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}
