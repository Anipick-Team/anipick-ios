import Foundation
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
        self.genres = Array(
            (genres ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.prefix(3))
        self.statusText = Self.statusText(status, episode: episode)
        self.ratingText = averageRating.map { String(format: "%.1f", $0) } ?? "-"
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

    /// 서버 표기(영문 enum·"방영 중" 등)를 시안 표기로 바꾸고, 방영예정이 아니면 회차를 붙인다
    private static func statusText(_ status: String?, episode: Int?) -> String? {
        guard let status = status?.trimmingCharacters(in: .whitespaces), !status.isEmpty else {
            return nil
        }
        let label: String
        switch status.uppercased().replacingOccurrences(of: " ", with: "") {
        case "RELEASING", "방영중":
            label = "방영중"
        case "FINISHED", "방영종료":
            label = "방영종료"
        case "NOT_YET_RELEASED", "방영예정":
            return "방영예정"
        default:
            label = status
        }
        guard let episode, episode > 0 else {
            return label
        }
        return "\(label) \(episode)화"
    }
}
