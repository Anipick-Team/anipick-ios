import Foundation
import HomeClientInterface

/// 홈 카드 제목 아래 정보 블록에 보일 값 (장르·방영 상태·애니픽 평점)
struct HomeAnimeCardInfo: Equatable {
    /// 보일 장르 (앞 3개)
    let genres: [String]
    /// 시안 표기의 방영 상태 ("방영중"·"방영종료"·"방영예정" 또는 모르는 서버 값). 없으면 줄을 숨긴다
    let statusLabel: String?
    /// 상태 뒤에 붙일 회차. 방영예정이거나 0 이하면 nil
    let episode: Int?
    /// 애니픽 평점 (소수 첫째 자리). 없으면 "-"
    let ratingText: String

    /// "방영중 3화"·"방영종료 32화"·"방영예정". 상태가 없으면 nil
    var statusText: String? {
        guard let statusLabel else {
            return nil
        }
        guard let episode else {
            return statusLabel
        }
        return "\(statusLabel) \(episode)화"
    }

    init(genres: [String]?, status: String?, episode: Int?, averageRating: Double?) {
        self.genres = Array(
            (genres ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.prefix(3))
        let label = Self.statusLabel(status)
        self.statusLabel = label
        if let label, label != Self.upcoming, let episode, episode > 0 {
            self.episode = episode
        } else {
            self.episode = nil
        }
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

    private static let upcoming = "방영예정"

    /// 서버 표기(영문 enum·"방영 중" 등)를 시안 표기로 바꾼다. 모르는 값은 그대로
    private static func statusLabel(_ status: String?) -> String? {
        guard let status = status?.trimmingCharacters(in: .whitespaces), !status.isEmpty else {
            return nil
        }
        switch status.uppercased().replacingOccurrences(of: " ", with: "") {
        case "RELEASING", "방영중":
            return "방영중"
        case "FINISHED", "방영종료":
            return "방영종료"
        case "NOT_YET_RELEASED", "방영예정":
            return upcoming
        default:
            return status
        }
    }
}
