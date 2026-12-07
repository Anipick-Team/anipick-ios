import HomeClientInterface

/// 홈 카드 제목 아래 정보 블록에 보일 값 (장르·방영 상태·애니픽 평점)
struct HomeAnimeCardInfo: Equatable {
    /// 보일 장르 (앞 3개)
    let genres: [String]
    /// "방영중 3화"·"방영종료 32화"·"방영예정". 상태가 없으면 nil (줄을 숨긴다)
    let statusText: String?
    /// 애니픽 평점 (소수 첫째 자리). 없으면 "-"
    let ratingText: String

    init(genres: [String]?, status: String?, episode: Int?, averageRating: Double?) {
        self.genres = []
        self.statusText = nil
        self.ratingText = ""
    }

    init(_ anime: HomeAnime) {
        self.init(
            genres: anime.genres, status: anime.status, episode: anime.episode,
            averageRating: anime.averageRating)
    }

    init(_ anime: TrendingAnime) {
        self.init(
            genres: anime.genres, status: anime.status, episode: anime.episode,
            averageRating: anime.averageRating)
    }
}
