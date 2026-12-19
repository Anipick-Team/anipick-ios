import FeatureTestSupport
import HomeClientInterface
import HomeClientTesting
import HomeFeature
import HomeInterface
import ReviewClientTesting
import SwiftUI

/// 서버 없이 홈 화면들을 띄운다.
@main
struct HomeExampleApp: App {
    var body: some Scene {
        WindowGroup {
            ExampleRoot()
        }
    }
}

struct ExampleRoot: View {
    @State private var navigator = ExampleNavigator()

    var body: some View {
        let client = MockHomeClient(delay: .milliseconds(300))
        let _ = client.stubRecommendations([
            .success(
                RecommendationPage(
                    animes: (1...18).map { .sample($0) }, referenceAnimeTitle: "원피스", lastId: nil,
                    lastValue: nil))
        ])
        let _ = client.stubHome(Self.homeStub)
        let _ = client.stubWeekday([
            .success(WeekdayAnimePage(animes: Self.cards(from: 40, airing: true), lastId: nil))
        ])
        NavigationStack(path: $navigator.path) {
            HomeBuilder(
                dependencies: HomeDependencies(
                    homeClient: client, reviewClient: MockReviewClient(), navigator: navigator,
                    analytics: RecordingTracker(),
                    cachedNickname: { "하노" },
                    imageURL: { URL(string: "https://example.invalid/api/image/\($0)")! })
            )
            .make(.main)
            .navigationDestination(for: HomeRoute.self) { route in
                Text("레거시 화면: \(String(describing: route))")
            }
        }
    }

    /// 홈 카드 정보 확인용 (Specs/2026-12-07-home-card-info.md). 서버 feat/455 가 주는 장르·평점·nextEpisode 에
    /// 서버에 아직 없는 status 를 섞는다
    private static let genres = ["로맨스", "미스터리", "마법소녀", "판타지"]

    private static func cards(from id: Int, airing: Bool) -> [HomeAnime] {
        return [
            HomeAnime(
                animeId: id, title: "애니제목 애니제목 애니제목 애니제목 애니제목", coverImageUrl: nil,
                genres: genres, status: airing ? "RELEASING" : "NOT_YET_RELEASED", episode: 3,
                averageRating: 2.3),
            HomeAnime(
                animeId: id + 1, title: "애니제목", coverImageUrl: nil, genres: ["로맨스", "액션", "SF"],
                status: "FINISHED", episode: 32, averageRating: 4),
            HomeAnime(
                animeId: id + 2, title: "애니제목 애니제목", coverImageUrl: nil, genres: ["액션"],
                status: "NOT_YET_RELEASED", episode: nil, averageRating: nil),
            HomeAnime(
                animeId: id + 3, title: "상태 없음 (지금 서버)", coverImageUrl: nil, genres: genres,
                status: nil, episode: 5, averageRating: 3.66),
            HomeAnime(animeId: id + 4, title: "정보 없음", coverImageUrl: nil),
        ]
    }

    private static var homeStub: MockHomeClient.HomeStub {
        let trending = cards(from: 1, airing: true).enumerated().map { index, anime in
            TrendingAnime(
                animeId: anime.animeId, title: anime.title, coverImageUrl: nil, rank: index + 1,
                genres: anime.genres, status: anime.status, episode: anime.episode,
                averageRating: anime.averageRating)
        }
        return MockHomeClient.HomeStub(
            trending: .success(trending),
            recommendations: .success(
                RecommendationPage(
                    animes: cards(from: 10, airing: true), referenceAnimeTitle: nil, lastId: nil,
                    lastValue: nil)),
            upcoming: .success(
                UpcomingSeason(season: 1, seasonYear: 2027, animes: cards(from: 20, airing: false))),
            comingSoon: .success(cards(from: 30, airing: false))
        )
    }
}
