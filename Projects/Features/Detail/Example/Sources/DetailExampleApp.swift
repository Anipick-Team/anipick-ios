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
    ]

    var body: some View {
        NavigationStack(path: $navigator.path) {
            List {
                Section("애니 상세 (랭킹·소셜 지표)") {
                    ForEach(Self.phases, id: \.1) { title, phase, metric in
                        Button("상세: \(title)") {
                            open(
                                .anime(id: 1),
                                info: .sample(
                                    1, title: "장송의 프리렌 2기",
                                    yearSeasonRanking: .init(year: 2020, season: 4, rank: 2),
                                    socialIndicator: .init(
                                        phase: phase, metric: metric, count: 1230)))
                        }
                    }
                    Button("상세: 랭킹·지표 없음") {
                        open(.anime(id: 1), info: .sample(1))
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
