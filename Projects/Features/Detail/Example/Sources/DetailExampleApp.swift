import CommunityClientTesting
import DetailClientInterface
import DetailClientTesting
import DetailFeature
import DetailInterface
import FeatureTestSupport
import ReviewClientTesting
import SwiftUI

/// 서버 없이 상세 화면들을 띄운다.
@main
struct DetailExampleApp: App {
    var body: some Scene {
        WindowGroup {
            ExampleRoot()
        }
    }
}

struct ExampleRoot: View {
    @State private var navigator = ExampleNavigator()
    @State private var builder: DetailBuilder?

    /// 소셜 지표의 방영 단계별 문구를 본다
    private static let phases = [
        ("방영 예정", "NOT_YET_RELEASED", "WANT_TO_WATCH"), ("방영 시작", "SEASON_START", "WATCHING"),
        ("방영 중", "RELEASING", "WATCHING"), ("방영 종료", "FINISHED", "COMPLETED"),
        ("방영 중·완주가 더 많음", "RELEASING", "COMPLETED"), ("방영 종료·보는 중이 더 많음", "FINISHED", "WATCHING"),
    ]

    private static let allOtts: [AnimeInfo.Ott] = [
        "netflix", "laftel", "disneyplus", "crunchyroll", "coupangplay", "watcha", "wavve", "tving",
    ].map { AnimeInfo.Ott(domainKey: $0, linkUrl: "https://example.com/\($0)") }

    private static let allRatings: [AnimeInfo.GlobalRating] = [
        .init(sourceKey: "imdb", score: 7.8, maxScore: 10),
        .init(sourceKey: "myanimelist", score: 8.7, maxScore: 10),
        .init(sourceKey: "anilist", score: 8.8, maxScore: 10),
        .init(sourceKey: "ann", score: 7.9, maxScore: 10),
        .init(sourceKey: "laftel", score: 9.4, maxScore: 10),
    ]

    var body: some View {
        NavigationStack(path: $navigator.path) {
            List {
                Section("애니 상세 (랭킹·소셜 지표)") {
                    ForEach(Self.phases, id: \.0) { title, phase, metric in
                        Button("상세: \(title)") {
                            open(
                                .anime(id: 1),
                                info: .sample(
                                    1, title: "장송의 프리렌 2기",
                                    yearSeasonRanking: .init(year: 2020, season: 4, rank: 2),
                                    socialIndicator: .init(
                                        phase: phase, metric: metric, count: 1230),
                                    nextEpisode: 4))
                        }
                    }
                    Button("상세: 방영 중·회차 없음") {
                        open(
                            .anime(id: 1),
                            info: .sample(
                                1, title: "장송의 프리렌 2기",
                                socialIndicator: .init(
                                    phase: "RELEASING", metric: "WATCHING", count: 1230)))
                    }
                    Button("상세: 랭킹·지표 없음") {
                        open(.anime(id: 1), info: .sample(1))
                    }
                }
                Section("애니 상세 (OTT·글로벌 평점)") {
                    Button("상세: OTT 8곳·평점 4곳") {
                        open(
                            .anime(id: 1),
                            info: .sample(
                                1, title: "진격의 거인 4기", otts: Self.allOtts,
                                globalRatings: Self.allRatings))
                    }
                    Button("상세: OTT 2곳·평점 2곳") {
                        open(
                            .anime(id: 1),
                            info: .sample(
                                1, title: "진격의 거인 4기", otts: Array(Self.allOtts.prefix(2)),
                                globalRatings: Array(Self.allRatings.prefix(2))))
                    }
                    Button("상세: OTT 없음·평점 없음") {
                        open(.anime(id: 1), info: .sample(1, otts: [], globalRatings: []))
                    }
                }
                Section("목록") {
                    Button("시리즈") {
                        open(.series(animeId: 1, animeTitle: "원피스"), info: .sample(1))
                    }
                }
            }
            .navigationTitle("상세")
            .navigationDestination(for: DetailRoute.self) { route in
                builder?.make(route)
            }
        }
    }

    private func open(_ route: DetailRoute, info: AnimeInfo) {
        let client = MockDetailClient(delay: .milliseconds(300))
        client.stubSeries([
            .success(SeriesPage(animes: (1...12).map { .sample($0) }, count: 12, lastId: nil))
        ])
        client.stubAnime(.init(info: .success(info)))
        builder = DetailBuilder(
            dependencies: DetailDependencies(
                detailClient: client, reviewClient: MockReviewClient(),
                communityClient: MockCommunityClient(),
                navigator: navigator,
                analytics: RecordingTracker()))
        navigator.push(route)
    }
}
