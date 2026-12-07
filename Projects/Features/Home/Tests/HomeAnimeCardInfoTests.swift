import HomeClientInterface
import Testing

@testable import HomeFeature

/// 홈 카드 정보 블록 표시 규칙 — Specs/2026-12-07-home-card-info.md CI1~CI3, D1~D10
@Suite("홈 카드 정보")
struct HomeAnimeCardInfoTests {
    private func info(
        genres: [String]? = nil, status: String? = nil, episode: Int? = nil,
        rating: Double? = nil
    ) -> HomeAnimeCardInfo {
        return HomeAnimeCardInfo(
            genres: genres, status: status, episode: episode, averageRating: rating)
    }

    // MARK: - 장르

    @Test("CI1. 장르는 앞 3개, 순서 유지")
    func genresFirstThree() {
        #expect(
            info(genres: ["로맨스", "미스터리", "마법소녀", "판타지"]).genres == [
                "로맨스", "미스터리", "마법소녀",
            ])
    }

    @Test("D1. 장르가 nil·빈 배열이면 없음", arguments: [nil, []] as [[String]?])
    func genresEmpty(genres: [String]?) {
        #expect(info(genres: genres).genres.isEmpty)
    }

    @Test("D2. 장르 1~2개는 있는 만큼")
    func genresFewer() {
        #expect(info(genres: ["액션"]).genres == ["액션"])
        #expect(info(genres: ["액션", "모험"]).genres == ["액션", "모험"])
    }

    @Test("D3. 빈 문자열 장르는 빼고 앞 3개")
    func genresSkipBlank() {
        #expect(info(genres: ["", "액션", " ", "모험", "코미디", "드라마"]).genres == ["액션", "모험", "코미디"])
    }

    // MARK: - 방영 상태

    @Test(
        "CI2. 방영중은 현재 회차를 붙인다",
        arguments: ["방영 중", "방영중", "RELEASING"])
    func airing(status: String) {
        #expect(info(status: status, episode: 3).statusText == "방영중 3화")
    }

    @Test(
        "CI2. 방영종료는 총 회차를 붙인다",
        arguments: ["방영 종료", "방영종료", "FINISHED"])
    func finished(status: String) {
        #expect(info(status: status, episode: 32).statusText == "방영종료 32화")
    }

    @Test(
        "CI2. 방영예정은 회차를 붙이지 않는다",
        arguments: ["방영 예정", "방영예정", "NOT_YET_RELEASED"])
    func upcoming(status: String) {
        #expect(info(status: status, episode: 5).statusText == "방영예정")
    }

    @Test("D4. 상태가 없으면 회차가 있어도 줄을 숨긴다")
    func statusMissing() {
        #expect(info(status: nil, episode: 3).statusText == nil)
    }

    @Test("D5. 회차가 없으면 상태만")
    func episodeMissing() {
        #expect(info(status: "방영 중").statusText == "방영중")
        #expect(info(status: "FINISHED").statusText == "방영종료")
    }

    @Test("D6. 회차 0·음수는 없음으로 취급", arguments: [0, -1])
    func episodeNonPositive(episode: Int) {
        #expect(info(status: "방영 중", episode: episode).statusText == "방영중")
    }

    @Test("D7. 모르는 상태는 받은 값 그대로, 회차가 있으면 붙인다")
    func unknownStatus() {
        #expect(info(status: "CANCELLED").statusText == "CANCELLED")
        #expect(info(status: "휴방", episode: 7).statusText == "휴방 7화")
    }

    @Test("D8. 앞뒤 공백·소문자도 인식한다")
    func statusNormalized() {
        #expect(info(status: " releasing ", episode: 2).statusText == "방영중 2화")
    }

    // MARK: - 평점

    @Test("CI3. 평점은 소수 첫째 자리, 없으면 -")
    func rating() {
        #expect(info(rating: 2.3).ratingText == "2.3")
        #expect(info(rating: nil).ratingText == "-")
    }

    @Test("D9. 정수·긴 소수도 소수 첫째 자리", arguments: [(4, "4.0"), (3.66, "3.7"), (4.04, "4.0")])
    func ratingRounded(rating: Double, text: String) {
        #expect(info(rating: rating).ratingText == text)
    }

    @Test("D10. 0.0 은 그대로 (평가 없음 판단은 서버 몫)")
    func ratingZero() {
        #expect(info(rating: 0).ratingText == "0.0")
    }

    // MARK: - 모델에서 만들기

    @Test("HomeAnime·TrendingAnime 에서 같은 값을 읽는다")
    func fromModels() {
        let expected = HomeAnimeCardInfo(
            genres: ["액션"], status: "방영 중", episode: 3, averageRating: 4.1)
        #expect(
            HomeAnimeCardInfo(
                HomeAnime(
                    animeId: 1, title: nil, coverImageUrl: nil, genres: ["액션"], status: "방영 중",
                    episode: 3, averageRating: 4.1)) == expected)
        #expect(
            HomeAnimeCardInfo(
                TrendingAnime(
                    animeId: 1, title: nil, coverImageUrl: nil, rank: 1, genres: ["액션"],
                    status: "방영 중", episode: 3, averageRating: 4.1)) == expected)
    }
}
