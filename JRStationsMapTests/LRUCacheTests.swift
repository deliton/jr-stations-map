import Testing

@testable import JRStationsMap

struct LRUCacheTests {
    @Test func theLeastRecentlyUsedValueLeavesFirst() {
        var cache = LRUCache<String, Int>(capacity: 2)
        cache.insert(1, for: "a")
        cache.insert(2, for: "b")
        #expect(cache.value(for: "a") == 1)
        cache.insert(3, for: "c")
        #expect(cache.value(for: "b") == nil)
        #expect(cache.value(for: "a") == 1)
        #expect(cache.value(for: "c") == 3)
        #expect(cache.count == 2)
    }

    @Test func capacityIsAtLeastOne() {
        var cache = LRUCache<String, Int>(capacity: 0)
        cache.insert(1, for: "a")
        #expect(cache.capacity == 1)
        #expect(cache.value(for: "a") == 1)
        cache.removeAll()
        #expect(cache.value(for: "a") == nil)
    }
}
