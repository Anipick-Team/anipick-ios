import DetailClientInterface
import Foundation

/// 상세의 글로벌 평점·시청 가능한 OTT 표시 값 (3차 기획 Section 2의 F·G)
enum AnimeExternalInfo {
    struct RatingCard: Equatable {
        let sourceKey: String
        let title: String
        /// "7.8/10"
        let score: String
        /// 이름 아래 작은 글씨 (ANN의 "(Anime News Network)")
        var subtitle: String?
    }

    struct OttRow: Equatable {
        let domainKey: String
        let name: String
        let url: URL
    }

    enum OttSection: Equatable {
        /// 응답에 OTT 키가 없다 (서버가 아직 내려주지 않는다)
        case hidden
        case empty
        case rows([OttRow])
    }

    /// 시안(Figma `41000_애니 상세-리뷰` 4895:72390)이 정한 출처와 순서
    private static let ratingSources = [
        ("imdb", "IMDB"), ("myanimelist", "MyAnimeList"), ("anilist", "AniList"), ("ann", "ANN"),
        ("laftel", "라프텔"),
    ]

    private static let ratingSubtitles = ["ann": "(Anime News Network)"]

    private static let ottNames = [
        "netflix": "넷플릭스", "laftel": "라프텔", "disneyplus": "디즈니 +", "crunchyroll": "크런치롤",
        "coupangplay": "쿠팡플레이", "watcha": "왓챠", "wavve": "웨이브", "tving": "티빙",
    ]

    static func ratingCards(_ ratings: [AnimeInfo.GlobalRating]?) -> [RatingCard] {
        guard let ratings else {
            return []
        }
        return ratingSources.compactMap { key, title in
            guard let rating = ratings.first(where: { $0.sourceKey == key }) else {
                return nil
            }
            let score = String(format: "%.1f", rating.score)
            return RatingCard(
                sourceKey: key, title: title, score: "\(score)/\(maxScoreText(rating.maxScore))",
                subtitle: ratingSubtitles[key])
        }
    }

    /// 10.0은 "10", 5.5는 "5.5"
    private static func maxScoreText(_ value: Double) -> String {
        if value == value.rounded() {
            return String(Int(value))
        }
        return String(format: "%.1f", value)
    }

    /// 이름을 모르는 곳과 http(s)가 아닌 링크는 뺀다
    static func ottRows(_ otts: [AnimeInfo.Ott]) -> [OttRow] {
        return otts.compactMap { ott in
            guard let name = ottNames[ott.domainKey], let url = URL(string: ott.linkUrl),
                let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http"
            else {
                return nil
            }
            return OttRow(domainKey: ott.domainKey, name: name, url: url)
        }
    }

    static func ottSection(_ otts: [AnimeInfo.Ott]?) -> OttSection {
        guard let otts else {
            return .hidden
        }
        let rows = ottRows(otts)
        return rows.isEmpty ? .empty : .rows(rows)
    }

    /// 오류 제보 구글 폼 (기획 "시청 가능한 OTT 노출" 3번)
    static let ottReportURL = URL(string: "https://forms.gle/Buef81ULVswmr4n16")
    static let ottNotice = "시청 가능 여부는 변경될 수 있습니다. 정확한 정보는 해당 플랫폼에서 확인해 주세요."
}
