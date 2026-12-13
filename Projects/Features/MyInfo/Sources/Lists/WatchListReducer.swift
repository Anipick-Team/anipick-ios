import DetailInterface
import MVICore
import MyInfoClientInterface
import Navigation

/// 볼·보는 중·다 본 애니 목록. 동작 목록: notes/2026-10-29-R-myinfo-01-lists.md (W1~W8)
struct WatchListReducer: Reducer {
    let status: WatchStatus
    let myInfoClient: any MyInfoClient
    let navigator: any Navigator

    struct State: Equatable {
        let status: WatchStatus
        var count = 0
        var items: [MyAnime] = []
        var lastId: Int?
        /// `lastId`와 짝인 커서 값. 다 본 애니는 둘을 함께 보내야 다음 페이지를 받는다
        var lastValue: String?
        /// 더 받을 페이지가 없다 (커서가 없거나 빈 페이지를 받았다)
        var isEnd = false
        /// 다 본 애니에서만 쓴다 (기본 최신 순)
        var sort = FinishedSort.latest
        var isSortMenuPresented = false

        /// 정렬은 다 본 애니 목록에만 있다 (E1)
        var showsSort: Bool {
            return status == .finished && count > 0
        }

        var title: String {
            switch status {
            case .watchList:
                return "볼 애니"
            case .watching:
                return "보는 중"
            case .finished:
                return "다 본 애니"
            }
        }

        var emptyMessage: String {
            switch status {
            case .watchList:
                return "아직 볼 애니가 없어요!"
            case .watching:
                return "아직 보는 중인 작품이 없어요!"
            case .finished:
                return "아직 다 본 작품이 없어요!"
            }
        }
    }

    enum Intent: Sendable {
        case appeared
        case itemAppeared(MyAnime)
        case pageLoaded(MyPage<MyAnime>, sort: FinishedSort)
        case sortButtonTapped
        case sortSelected(FinishedSort)
        case sortMenuDismissed
        case itemTapped(MyAnime)
        case backTapped
    }

    func reduce(into state: inout State, intent: Intent) -> Effect<Intent> {
        switch intent {
        case .appeared:
            // 보일 때마다 지금 커서로 다음 페이지를 받는다 — 상세에서 돌아와도 (W3)
            guard !state.isEnd else {
                return .none
            }
            return fetch(state)

        case .itemAppeared(let item):
            // 받는 중인지 보지 않는다 (W4)
            guard !state.isEnd, item.animeId == state.items.last?.animeId else {
                return .none
            }
            return fetch(state)

        case .pageLoaded(let page, let sort):
            // 정렬을 바꾼 뒤 늦게 온 앞 정렬의 페이지는 버린다
            guard sort == state.sort else {
                return .none
            }
            state.count = page.count
            state.items.append(contentsOf: page.items)
            // 커서 없이 다시 받으면 첫 페이지가 중복으로 붙는다 (W9)
            if let lastId = page.lastId, !page.items.isEmpty {
                state.lastId = lastId
                state.lastValue = page.lastValue
            } else {
                state.isEnd = true
            }
            return .none

        case .sortButtonTapped:
            state.isSortMenuPresented.toggle()
            return .none

        case .sortMenuDismissed:
            state.isSortMenuPresented = false
            return .none

        case .sortSelected(let sort):
            state.isSortMenuPresented = false
            guard sort != state.sort else {
                return .none
            }
            // 목록을 비우고 그 정렬의 첫 쪽부터 다시 받는다 (E2)
            state.sort = sort
            state.items = []
            state.lastId = nil
            state.lastValue = nil
            state.isEnd = false
            return fetch(state)

        case .itemTapped(let item):
            return .run { [navigator] in
                await navigator.push(DetailRoute.anime(id: item.animeId ?? 0))
                return nil
            }

        case .backTapped:
            return .run { [navigator] in
                await navigator.pop()
                return nil
            }
        }
    }

    private func fetch(_ state: State) -> Effect<Intent> {
        let (sort, lastId, lastValue) = (state.sort, state.lastId, state.lastValue)
        return .run { [myInfoClient, status] in
            guard
                let page = try? await myInfoClient.watchList(
                    status, sort: status == .finished ? sort : nil, lastId: lastId,
                    lastValue: lastValue)
            else {
                return nil
            }
            return .pageLoaded(page, sort: sort)
        }
    }
}

extension FinishedSort {
    var title: String {
        switch self {
        case .latest:
            return "최신 순"
        case .startDate:
            return "방영일 순"
        case .ratingDesc:
            return "내 평가 높은 순"
        case .ratingAsc:
            return "내 평가 낮은 순"
        }
    }
}
