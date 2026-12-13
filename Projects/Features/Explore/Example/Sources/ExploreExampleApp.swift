import CommunityClientInterface
import CommunityClientTesting
import ExploreClientInterface
import ExploreClientTesting
import ExploreFeature
import MetadataClientTesting
import ExploreInterface
import FeatureTestSupport
import SwiftUI

/// 서버 없이 탐색 커뮤니티 목록을 띄운다.
@main
struct ExploreExampleApp: App {
    var body: some Scene {
        WindowGroup {
            ExampleRoot()
        }
    }
}

struct ExampleRoot: View {
    @State private var navigator = ExampleNavigator()

    /// 게시판 목록(검색 결과)과 커뮤니티 메인의 라운지·피드
    private static let communityClient: MockCommunityClient = {
        let client = MockCommunityClient(
            boards: [
                .success(
                    CommunityBoardPage(
                        boards: (1...15).map { .sample($0) }, lastId: nil, lastValue: nil))
            ],
            delay: .milliseconds(400))
        let titles = ["애니제목", "애니제목 애니제목 애니제목 애니제목 애니제목", "애니제목\n두줄", "회차 없는 방영작"]
        client.stubLounge([
            .success(
                LoungePage(
                    count: 8,
                    series: (1...8).map {
                        LoungeSeries(
                            seriesId: $0, title: titles[($0 - 1) % titles.count],
                            coverImageUrl: nil, episode: $0 % 4 == 0 ? nil : $0)
                    },
                    lastId: nil))
        ])
        client.stubFeed([
            .success(
                CommunityFeedPage(
                    posts: [
                        CommunityFeedPost(
                            seriesId: 1, seriesTitle: "애니제목",
                            post: .sample(1, isSpoiler: true), viewCount: 12),
                        CommunityFeedPost(
                            seriesId: 2,
                            seriesTitle: "길어서 잘리는 애니 제목은 말줄임표 처리합니다 애니 제목 애니 제목 애니 제목",
                            post: CommunityPost(
                                id: 2, authorName: "작성자 닉네임", authorImageURL: nil,
                                date: "2024.01.23",
                                title: "사단타는 밤퍼노아 몽준디를 염드의 브히가 등가 안티로 소댜는. 다기프다 헤즈언아서 나온줐셍 즈나아",
                                content: String(repeating: "글내용 ", count: 30), thumbnailURL: nil,
                                imageCount: 0, likeCount: 1204, commentCount: 38, isSpoiler: false),
                            viewCount: 5321),
                        CommunityFeedPost(
                            seriesId: 3, seriesTitle: "그럭저럭 긴 애니제목",
                            post: .sample(3, imageCount: 3), viewCount: 7),
                        CommunityFeedPost(
                            seriesId: 4, seriesTitle: nil, post: .sample(4, imageCount: 1),
                            viewCount: 0),
                    ]
                        + (5...12).map {
                            CommunityFeedPost(
                                seriesId: $0, seriesTitle: "애니 \($0)",
                                post: .sample($0, isSpoiler: $0 % 5 == 0), viewCount: $0 * 3)
                        },
                    lastId: nil, lastValue: nil))
        ])
        return client
    }()

    var body: some View {
        NavigationStack(path: $navigator.path) {
            ExploreBuilder(
                dependencies: ExploreDependencies(
                    communityClient: Self.communityClient,
                    exploreClient: MockExploreClient(
                        explorePages: [
                            .success(ExplorePage(animes: (1...30).map { .sample($0) }, lastId: nil))
                        ]),
                    metadataClient: MockMetadataClient(),
                    navigator: navigator
                )
            )
            .make(.main)
            .navigationDestination(for: ExploreRoute.self) { route in
                Text("레거시 화면: \(String(describing: route))")
            }
        }
    }
}
