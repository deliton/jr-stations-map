import CoreGraphics

enum Space {
    static let pt2: CGFloat = 2
    static let pt3: CGFloat = 3
    static let pt4: CGFloat = 4
    static let pt5: CGFloat = 5
    static let pt6: CGFloat = 6
    static let pt8: CGFloat = 8
    static let pt9: CGFloat = 9
    static let pt10: CGFloat = 10
    static let pt12: CGFloat = 12
    static let pt14: CGFloat = 14
    static let pt16: CGFloat = 16
    static let pt18: CGFloat = 18
    static let pt20: CGFloat = 20
    static let pt24: CGFloat = 24
    static let pt28: CGFloat = 28
    static let pt32: CGFloat = 32
    static let pt40: CGFloat = 40

    static let scale: [(name: String, value: CGFloat)] = [
        ("space-2", pt2), ("space-3", pt3), ("space-4", pt4), ("space-5", pt5), ("space-6", pt6),
        ("space-8", pt8), ("space-9", pt9), ("space-10", pt10), ("space-12", pt12), ("space-14", pt14),
        ("space-16", pt16), ("space-18", pt18), ("space-20", pt20), ("space-24", pt24), ("space-28", pt28),
        ("space-32", pt32), ("space-40", pt40),
    ]
}

enum Radius {
    static let pt2: CGFloat = 2
    static let pt3: CGFloat = 3
    static let pt6: CGFloat = 6
    static let pt8: CGFloat = 8
    static let pt10: CGFloat = 10
    static let pt11: CGFloat = 11
    static let pt12: CGFloat = 12
    static let pt14: CGFloat = 14
    static let pt16: CGFloat = 16
    static let pt18: CGFloat = 18
    static let pt24: CGFloat = 24
    static let full: CGFloat = 9999

    static let scale: [(name: String, value: CGFloat)] = [
        ("radius-2", pt2), ("radius-3", pt3), ("radius-6", pt6), ("radius-8", pt8), ("radius-10", pt10),
        ("radius-11", pt11), ("radius-12", pt12), ("radius-14", pt14), ("radius-16", pt16), ("radius-18", pt18),
        ("radius-24", pt24), ("radius-full", full),
    ]
}

enum Size {
    static let hit: CGFloat = 44
    static let button: CGFloat = 50
    static let buttonLarge: CGFloat = 52
    static let buttonXL: CGFloat = 54
    static let buttonSmall: CGFloat = 40
    static let fab: CGFloat = 48
    static let searchField: CGFloat = 48
    static let tile: CGFloat = 40
    static let tileLarge: CGFloat = 44
    static let iconXS: CGFloat = 14
    static let iconSM: CGFloat = 16
    static let icon2XS: CGFloat = 12
    static let iconMD: CGFloat = 18
    static let icon: CGFloat = 20
    static let iconLG: CGFloat = 22
    static let filter: CGFloat = 56
    static let pin: CGFloat = 30
    static let pinLarge: CGFloat = 38
    static let stationDot: CGFloat = 23
    static let hub: CGFloat = 54
    static let emptyPhotoIcon: CGFloat = 88

    static let scale: [(name: String, value: CGFloat)] = [
        ("size-hit", hit), ("size-button", button), ("size-button-lg", buttonLarge), ("size-button-xl", buttonXL),
        ("size-button-sm", buttonSmall), ("size-fab", fab), ("size-search-field", searchField), ("size-tile", tile),
        ("size-tile-lg", tileLarge), ("icon-2xs", icon2XS), ("icon-xs", iconXS), ("icon-sm", iconSM),
        ("icon-md", iconMD), ("icon", icon), ("icon-lg", iconLG), ("size-filter", filter), ("size-pin", pin),
        ("size-pin-lg", pinLarge), ("size-station-dot", stationDot), ("size-hub", hub),
        ("size-empty-photo-icon", emptyPhotoIcon),
    ]
}
