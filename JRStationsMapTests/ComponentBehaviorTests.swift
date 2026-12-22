import SwiftUI
import Testing

@testable import JRStationsMap

@MainActor
struct ComponentBehaviorTests {
    @Test func layerChipTogglesItsLayer() {
        let isOn = Box(false)
        let chip = LayerChip(layer: .history, isOn: isOn.binding)
        chip.toggle()
        #expect(isOn.value)
        chip.toggle()
        #expect(!isOn.value)
    }

    @Test func segmentSelectsItsOption() {
        let selection = Box(Segment.overview.id)
        SegmentedControlSegment(option: .history, slide: nil, selection: selection.binding).select()
        #expect(selection.value == "history")
    }

    @Test func listRowReportsItsItem() {
        let selected = Box<ListItem?>(nil)
        let item = ListItem.kyotoLines[1]
        ListRow(item: item, showsDivider: false) { selected.value = $0 }.select()
        #expect(selected.value == item)
    }

    @Test func searchFieldClearEmptiesTheText() {
        let text = Box("Kyo")
        SearchField(text: text.binding, isEditing: .constant(true)).clear()
        #expect(text.value.isEmpty)
    }
}
