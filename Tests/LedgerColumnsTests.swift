// LedgerColumnsTests.swift

import Testing
@testable import xpenses

struct LedgerColumnsTests {
    @Test func overviewKeepsTheQuickEntryWithTheBalance() {
        #expect(LedgerColumns.split([286, 52, 350, 150, 224, 280], spacing: 24) == 3)
    }

    @Test func tallSectionsStayTogetherAfterReordering() {
        #expect(LedgerColumns.split([350, 52, 150, 100], spacing: 24) == 1)
        #expect(LedgerColumns.split([52, 150, 100, 350], spacing: 24) == 3)
    }

    @Test func twoSectionsUseBothColumnsEvenWithVeryDifferentHeights() {
        #expect(LedgerColumns.split([800, 44], spacing: 20) == 1)
        #expect(LedgerColumns.split([44, 800], spacing: 20) == 1)
    }
}
