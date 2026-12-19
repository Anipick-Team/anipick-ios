import DetailClientInterface
import Foundation

/// 상세 헤더의 랭킹·소셜 지표 문구. 인수 기준 B1~C3 (Specs/2026-12-13-3rd-plan-section2.md)
enum AnimeHeaderText {
    /// 가운데 숫자만 강조색으로 그린다
    struct Parts: Equatable {
        let leading: String
        let emphasis: String
        let trailing: String

        var plain: String {
            return leading + emphasis + trailing
        }
    }

    /// "20년 4분기 랭킹 2위". 순위 정보가 없으면 그리지 않는다
    static func ranking(_ ranking: AnimeInfo.YearSeasonRanking?) -> Parts? {
        guard let ranking else {
            return nil
        }
        let year = String(format: "%02d", ranking.year % 100)
        return Parts(
            leading: "\(year)년 \(ranking.season)분기 랭킹 ", emphasis: "\(ranking.rank)",
            trailing: "위")
    }

    /// 방영 단계별 문구 (Figma 41000_애니 상세). 모르는 단계면 그리지 않는다. 5 미만 숨김은 서버가 판정한다
    static func social(_ indicator: AnimeInfo.SocialIndicator?) -> Parts? {
        guard let indicator else {
            return nil
        }
        let count = indicator.count.formatted(
            .number.grouping(.automatic).locale(Locale(identifier: "en_US")))
        switch indicator.phase {
        case "NOT_YET_RELEASED":
            return Parts(leading: "", emphasis: count, trailing: "명이 보고 싶어 해요")
        case "SEASON_START":
            return Parts(leading: "", emphasis: count, trailing: "명이 보기 시작했어요!")
        case "RELEASING":
            return Parts(leading: "지금 ", emphasis: count, trailing: " 명이 보고 있어요")
        case "FINISHED":
            return Parts(leading: "", emphasis: count, trailing: "명이 완주한 애니")
        default:
            return nil
        }
    }
}
