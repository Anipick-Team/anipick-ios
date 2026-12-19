import CommunityClientInterface
import ExploreInterface
import MVICore
import Navigation

/// 커뮤니티 메인: 오늘의 방영작 라운지와 피드 3탭.
/// 인수 기준 A1~A11 (Specs/2026-12-13-3rd-plan-section2.md)
struct CommunityFeedReducer: Reducer {
    let communityClient: any CommunityClient
    let navigator: any Navigator

    struct State: Equatable {
        var hasAppeared = false

        var lounge: [LoungeSeries] = []
        var loungeLastId: Int?
        var hasNextLounge = true
        var isLoungeLoading = false

        var tab: CommunityFeed = .all
        var posts: [CommunityFeedPost] = []
        var lastId: Int?
        var lastValue: String?
        var hasNextPage = true
        var isLoading = false
        var errorMessage: String?
        /// 탭을 바꿀 때마다 올린다. 앞 탭의 늦은 응답을 버리는 데 쓴다
        var requestNumber = 0
        /// 가림 상자를 눌러 드러낸 스포일러 글
        var revealedPostIds: Set<Int> = []

        /// 스포일러 글이고 아직 드러내지 않았다
        func isHidden(_ post: CommunityFeedPost) -> Bool {
            return post.post.isSpoiler && !revealedPostIds.contains(post.id)
        }
    }

    enum Intent: Sendable {
        case appeared
        case loungeItemAppeared(LoungeSeries)
        case loungeLoaded(LoungePage)
        case loungeFailed
        case loungeTapped(LoungeSeries)
        case tabSelected(CommunityFeed)
        case postAppeared(CommunityFeedPost)
        case feedLoaded(CommunityFeedPage, requestNumber: Int, reset: Bool)
        case feedFailed(requestNumber: Int, reset: Bool)
        case retryTapped
        case spoilerTapped(postId: Int)
        case postTapped(CommunityFeedPost)
    }

    /// 라운지 칸의 회차 줄. 회차가 없으면 줄을 그리지 않는다 (A2)
    static func episodeText(_ episode: Int?) -> String? {
        return episode.map { "\($0)화 방영 중" }
    }

    func reduce(into state: inout State, intent: Intent) -> Effect<Intent> {
        switch intent {
        case .appeared:
            // 글 상세에서 돌아와도 스크롤 위치를 지키려고 처음 한 번만 받는다
            guard !state.hasAppeared else {
                return .none
            }
            state.hasAppeared = true
            return .merge([fetchLounge(&state), fetchFeed(&state, reset: true)])

        case .loungeItemAppeared(let series):
            guard series.seriesId == state.lounge.last?.seriesId else {
                return .none
            }
            return fetchLounge(&state)

        case .loungeLoaded(let page):
            state.lounge.append(contentsOf: page.series)
            state.loungeLastId = page.lastId
            state.hasNextLounge = !page.series.isEmpty && page.lastId != nil
            state.isLoungeLoading = false
            return .none

        case .loungeFailed:
            state.isLoungeLoading = false
            return .none

        case .loungeTapped(let series):
            return .run { [navigator] in
                await navigator.push(
                    ExploreRoute.communityBoard(
                        seriesId: series.seriesId, animeTitle: series.title ?? "제목 없음",
                        coverImageUrl: series.coverImageUrl, genreNames: []))
                return nil
            }

        case .tabSelected(let tab):
            guard tab != state.tab else {
                return .none
            }
            state.tab = tab
            state.posts = []
            state.requestNumber += 1
            state.isLoading = false
            return fetchFeed(&state, reset: true)

        case .postAppeared(let post):
            guard post.id == state.posts.last?.id else {
                return .none
            }
            return fetchFeed(&state, reset: false)

        case .feedLoaded(let page, let requestNumber, let reset):
            guard requestNumber == state.requestNumber else {
                return .none
            }
            state.posts = reset ? page.posts : state.posts + page.posts
            state.lastId = page.lastId
            state.lastValue = page.lastValue
            state.hasNextPage = !page.posts.isEmpty && page.lastId != nil
            state.isLoading = false
            return .none

        case .feedFailed(let requestNumber, let reset):
            guard requestNumber == state.requestNumber else {
                return .none
            }
            state.isLoading = false
            // 다음 쪽 실패는 조용히 멈춘다. 끝 칸이 다시 보이면 같은 커서로 다시 받는다 (A11)
            if reset {
                state.errorMessage = "게시글을 불러오지 못했습니다."
            }
            return .none

        case .retryTapped:
            return fetchFeed(&state, reset: true)

        case .spoilerTapped(let postId):
            state.revealedPostIds.insert(postId)
            return .none

        case .postTapped(let post):
            return .run { [navigator] in
                await navigator.push(ExploreRoute.communityPost(id: post.id))
                return nil
            }
        }
    }

    private func fetchLounge(_ state: inout State) -> Effect<Intent> {
        guard !state.isLoungeLoading, state.hasNextLounge else {
            return .none
        }
        state.isLoungeLoading = true
        let lastId = state.loungeLastId
        return .run { [communityClient] in
            guard let page = try? await communityClient.todayLounge(lastId: lastId) else {
                return .loungeFailed
            }
            return .loungeLoaded(page)
        }
    }

    private func fetchFeed(_ state: inout State, reset: Bool) -> Effect<Intent> {
        guard !state.isLoading, reset || state.hasNextPage else {
            return .none
        }
        if reset {
            state.lastId = nil
            state.lastValue = nil
            state.hasNextPage = true
        }
        state.isLoading = true
        state.errorMessage = nil
        // 인기 탭만 lastValue를 함께 보낸다 (A6)
        let (tab, lastId, requestNumber) = (state.tab, state.lastId, state.requestNumber)
        let lastValue = tab == .popular ? state.lastValue : nil
        return .run { [communityClient] in
            guard
                let page = try? await communityClient.feed(
                    tab, lastValue: lastValue, lastId: lastId)
            else {
                return .feedFailed(requestNumber: requestNumber, reset: reset)
            }
            return .feedLoaded(page, requestNumber: requestNumber, reset: reset)
        }
    }
}

extension CommunityFeed {
    var title: String {
        switch self {
        case .all:
            return "전체"
        case .watching:
            return "시청중인 애니"
        case .popular:
            return "실시간 인기"
        }
    }

    var emptyMessage: String {
        switch self {
        case .watching:
            return "시청중인 애니의 게시글이 아직 없어요."
        case .all, .popular:
            return "아직 게시글이 없어요."
        }
    }
}
