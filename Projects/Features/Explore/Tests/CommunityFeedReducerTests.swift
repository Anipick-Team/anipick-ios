import ClientCore
import CommunityClientInterface
import CommunityClientTesting
import ExploreInterface
import FeatureTestSupport
import MVICore
import Testing

@testable import ExploreFeature

/// 인수 기준 A1~A11 (Specs/2026-12-13-3rd-plan-section2.md)
@Suite("커뮤니티 메인 라운지·피드", .timeLimit(.minutes(1)))
struct CommunityFeedReducerTests {
    private let navigator = RecordingNavigator()

    private func feedPage(_ ids: [Int], lastId: Int?, lastValue: String? = nil)
        -> Result<CommunityFeedPage, TransportError>
    {
        return .success(
            CommunityFeedPage(posts: ids.map { post($0) }, lastId: lastId, lastValue: lastValue))
    }

    private func post(_ id: Int, isSpoiler: Bool = false) -> CommunityFeedPost {
        return CommunityFeedPost(
            seriesId: 70 + id, seriesTitle: "애니 \(id)", post: .sample(id, isSpoiler: isSpoiler),
            viewCount: 5)
    }

    private func loungePage(_ ids: [Int], lastId: Int?) -> Result<LoungePage, TransportError> {
        return .success(
            LoungePage(
                count: ids.count,
                series: ids.map {
                    LoungeSeries(seriesId: $0, title: "방영작 \($0)", coverImageUrl: nil, episode: $0)
                },
                lastId: lastId))
    }

    private func makeClient(
        feeds: [Result<CommunityFeedPage, TransportError>] = [],
        lounges: [Result<LoungePage, TransportError>] = []
    ) -> MockCommunityClient {
        let client = MockCommunityClient(boards: [])
        client.stubFeed(feeds)
        client.stubLounge(lounges)
        return client
    }

    private func makeStore(_ client: MockCommunityClient) -> Store<CommunityFeedReducer> {
        return Store(
            initialState: CommunityFeedReducer.State(),
            reducer: CommunityFeedReducer(communityClient: client, navigator: navigator))
    }

    private func request(_ feed: CommunityFeed, lastValue: String? = nil, lastId: Int? = nil)
        -> MockCommunityClient.FeedRequest
    {
        return .init(feed: feed, lastValue: lastValue, lastId: lastId)
    }

    @Test("A1·A5. 처음 보이면 라운지 첫 쪽과 '전체' 피드 첫 쪽을 받는다")
    func firstAppearance() async {
        let client = makeClient(
            feeds: [feedPage([1, 2], lastId: 2)], lounges: [loungePage([10, 11], lastId: 11)])
        let store = makeStore(client)

        await store.send(.appeared).finish()

        #expect(store.state.tab == .all)
        #expect(client.loungeRequests == [nil])
        #expect(client.feedRequests == [request(.all)])
        #expect(store.state.lounge.map(\.seriesId) == [10, 11])
        #expect(store.state.posts.map(\.id) == [1, 2])
        #expect(store.state.isLoading == false)
    }

    @Test("A1. 다시 보여도(글 상세에서 돌아옴) 이미 받은 목록을 다시 받지 않는다")
    func appearsAgain() async {
        let client = makeClient(
            feeds: [feedPage([1], lastId: 1)], lounges: [loungePage([10], lastId: 10)])
        let store = makeStore(client)

        await store.send(.appeared).finish()
        await store.send(.appeared).finish()

        #expect(client.feedRequests.count == 1)
        #expect(client.loungeRequests.count == 1)
    }

    @Test("A3. 라운지 끝 칸이 보이면 lastId로 다음 쪽을 이어 받고, lastId가 없으면 더 받지 않는다")
    func loungePaging() async {
        let client = makeClient(lounges: [
            loungePage([10, 11], lastId: 11), loungePage([12], lastId: nil),
        ])
        let store = makeStore(client)

        await store.send(.appeared).finish()
        await store.send(.loungeItemAppeared(store.state.lounge[0])).finish()
        #expect(client.loungeRequests == [nil])

        await store.send(.loungeItemAppeared(store.state.lounge[1])).finish()
        #expect(client.loungeRequests == [nil, 11])
        #expect(store.state.lounge.map(\.seriesId) == [10, 11, 12])

        await store.send(.loungeItemAppeared(store.state.lounge[2])).finish()
        #expect(client.loungeRequests == [nil, 11])
    }

    @Test("A3. 라운지를 받지 못하면 라운지는 비어 있고 피드는 그대로 보인다")
    func loungeFailure() async {
        let client = makeClient(
            feeds: [feedPage([1], lastId: 1)], lounges: [.failure(.offline)])
        let store = makeStore(client)

        await store.send(.appeared).finish()

        #expect(store.state.lounge.isEmpty)
        #expect(store.state.posts.map(\.id) == [1])
        #expect(store.state.errorMessage == nil)
    }

    @Test("A4. 라운지 칸을 누르면 그 시리즈의 게시판으로 간다. 제목이 없으면 '제목 없음'")
    func loungeTap() async {
        let store = makeStore(makeClient())
        let series = LoungeSeries(seriesId: 7, title: nil, coverImageUrl: "c", episode: 3)

        await store.send(.loungeTapped(series)).finish()

        #expect(
            navigator.actions
                == [
                    .push(
                        ExploreRoute.communityBoard(
                            seriesId: 7, animeTitle: "제목 없음", coverImageUrl: "c", genreNames: []))
                ])
    }

    @Test("A5. 탭을 바꾸면 목록을 비우고 그 탭의 첫 쪽을 받는다. 같은 탭을 다시 누르면 요청하지 않는다")
    func tabChange() async {
        let client = makeClient(feeds: [feedPage([1, 2], lastId: 2), feedPage([3], lastId: 3)])
        let store = makeStore(client)

        await store.send(.appeared).finish()
        let task = store.send(.tabSelected(.watching))
        #expect(store.state.posts.isEmpty)
        #expect(store.state.isLoading)
        await task.finish()
        await store.send(.tabSelected(.watching)).finish()

        #expect(store.state.tab == .watching)
        #expect(client.feedRequests == [request(.all), request(.watching)])
        #expect(store.state.posts.map(\.id) == [3])
    }

    @Test("A5. 탭을 바꾼 뒤 늦게 온 앞 탭의 결과·실패는 버린다")
    func staleTabResult() async throws {
        let client = makeClient(feeds: [feedPage([1, 2], lastId: 2), feedPage([3], lastId: 3)])
        let store = makeStore(client)
        let stale = try feedPage([8, 9], lastId: 9).get()

        await store.send(.appeared).finish()
        await store.send(.tabSelected(.popular)).finish()
        // 앞 탭('전체', 요청 번호 0)의 응답이 이제야 도착
        await store.send(.feedLoaded(stale, requestNumber: 0, reset: true)).finish()
        await store.send(.feedFailed(requestNumber: 0, reset: true)).finish()

        #expect(store.state.tab == .popular)
        #expect(store.state.posts.map(\.id) == [3])
        #expect(store.state.lastId == 3)
        #expect(store.state.errorMessage == nil)
    }

    @Test(
        "A6. 끝 칸이 보이면 다음 쪽을 이어 붙인다. '전체'는 lastId만 보낸다", arguments: [CommunityFeed.all, .watching])
    func nextPageById(feed: CommunityFeed) async {
        let client = makeClient(feeds: [
            feedPage([1, 2], lastId: 2, lastValue: "9"), feedPage([3], lastId: 3),
        ])
        let store = makeStore(client)

        await store.send(.tabSelected(feed)).finish()
        if feed == .all {
            await store.send(.appeared).finish()
        }
        await store.send(.postAppeared(store.state.posts[0])).finish()
        await store.send(.postAppeared(store.state.posts[1])).finish()

        #expect(client.feedRequests == [request(feed), request(feed, lastId: 2)])
        #expect(store.state.posts.map(\.id) == [1, 2, 3])
    }

    @Test("A6. '실시간 인기'는 다음 쪽 요청에 lastValue와 lastId를 함께 보낸다")
    func nextPagePopular() async {
        let client = makeClient(feeds: [
            feedPage([1, 2], lastId: 2, lastValue: "9"), feedPage([3], lastId: 3, lastValue: "4"),
        ])
        let store = makeStore(client)

        await store.send(.tabSelected(.popular)).finish()
        await store.send(.postAppeared(store.state.posts[1])).finish()

        #expect(
            client.feedRequests == [
                request(.popular), request(.popular, lastValue: "9", lastId: 2),
            ]
        )
    }

    @Test("A6. 서버가 lastId를 주지 않거나 빈 쪽을 주면 더 받지 않는다")
    func lastPage() async {
        let client = makeClient(feeds: [feedPage([1], lastId: nil)])
        let store = makeStore(client)

        await store.send(.appeared).finish()
        await store.send(.postAppeared(store.state.posts[0])).finish()

        #expect(client.feedRequests.count == 1)
    }

    @Test("A9. 가림 상자를 누르면 그 글만 드러난다")
    func revealSpoiler() async {
        let store = makeStore(makeClient())

        await store.send(.spoilerTapped(postId: 2)).finish()

        #expect(store.state.isHidden(post(2, isSpoiler: true)) == false)
        #expect(store.state.isHidden(post(3, isSpoiler: true)))
        #expect(store.state.isHidden(post(4)) == false)
        #expect(navigator.actions.isEmpty)
    }

    @Test("A10. 글 칸을 누르면 글 상세로 간다")
    func postTap() async {
        let store = makeStore(makeClient())

        await store.send(.postTapped(post(5))).finish()

        #expect(navigator.actions == [.push(ExploreRoute.communityPost(id: 5))])
    }

    @Test("A11. 첫 쪽을 받지 못하면 안내를 보이고, 다시 시도하면 처음부터 받는다")
    func firstPageFailure() async {
        let client = makeClient(feeds: [.failure(.offline), feedPage([1], lastId: 1)])
        let store = makeStore(client)

        await store.send(.appeared).finish()
        #expect(store.state.errorMessage == "게시글을 불러오지 못했습니다.")
        #expect(store.state.isLoading == false)

        await store.send(.retryTapped).finish()
        #expect(store.state.errorMessage == nil)
        #expect(store.state.posts.map(\.id) == [1])
    }

    @Test("A11. 다음 쪽을 받지 못하면 목록은 그대로 두고, 끝 칸이 다시 보이면 같은 커서로 다시 받는다")
    func nextPageFailure() async {
        let client = makeClient(feeds: [
            feedPage([1], lastId: 1), .failure(.offline), feedPage([2], lastId: 2),
        ])
        let store = makeStore(client)

        await store.send(.appeared).finish()
        await store.send(.postAppeared(store.state.posts[0])).finish()
        #expect(store.state.posts.map(\.id) == [1])
        #expect(store.state.errorMessage == nil)

        await store.send(.postAppeared(store.state.posts[0])).finish()
        #expect(client.feedRequests.last == request(.all, lastId: 1))
        #expect(store.state.posts.map(\.id) == [1, 2])
    }

    @Test("A2·A7. 표시 문구: 회차는 'N화 방영 중', 탭 이름, 빈 목록 안내")
    func texts() {
        #expect(CommunityFeedReducer.episodeText(3) == "3화 방영 중")
        #expect(CommunityFeedReducer.episodeText(nil) == nil)
        #expect(CommunityFeed.allCases.map(\.title) == ["전체", "시청중인 애니", "실시간 인기"])
        #expect(CommunityFeed.watching.emptyMessage == "시청중인 애니의 게시글이 아직 없어요.")
        #expect(CommunityFeed.all.emptyMessage == "아직 게시글이 없어요.")
    }
}
