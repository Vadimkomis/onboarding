import Foundation

struct OnboardingFlowState: Equatable {
    let pageCount: Int
    var selectedIndex: Int
    private var didComplete = false

    init(pageCount: Int, selectedIndex: Int = 0) {
        let normalizedPageCount = max(0, pageCount)

        self.pageCount = normalizedPageCount
        self.selectedIndex = min(max(0, selectedIndex), max(0, normalizedPageCount - 1))
    }

    var isLastPage: Bool {
        selectedIndex >= pageCount - 1
    }

    @discardableResult
    mutating func advance() -> Bool {
        guard !isLastPage else {
            return false
        }

        selectedIndex += 1
        return true
    }

    mutating func goBack() {
        selectedIndex = max(0, selectedIndex - 1)
    }

    mutating func requestCompletion() -> Bool {
        guard isLastPage, !didComplete else { return false }
        didComplete = true
        return true
    }
}
