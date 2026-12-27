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

    /// 집계한 시청 상태(metric)별 문구 (Figma 41000_애니 상세). 보는 중만 방영 시작 주간(SEASON_START)을 따로 본다.
    /// 모르는 시청 상태면 그리지 않는다. 5 미만 숨김은 서버가 판정한다
    static func social(_ indicator: AnimeInfo.SocialIndicator?) -> Parts? {
        guard let indicator else {
            return nil
        }
        let count = indicator.count.formatted(
            .number.grouping(.automatic).locale(Locale(identifier: "en_US")))
        switch indicator.metric {
        case "WANT_TO_WATCH":
            return Parts(leading: "", emphasis: count, trailing: "명이 보고 싶어 해요")
        case "COMPLETED":
            return Parts(leading: "", emphasis: count, trailing: "명이 완주한 애니")
        case "WATCHING":
            if indicator.phase == "SEASON_START" {
                return Parts(leading: "", emphasis: count, trailing: "명이 보기 시작했어요!")
            }
            return Parts(leading: "지금 ", emphasis: count, trailing: " 명이 보고 있어요")
        default:
            return nil
        }
    }

    /// 소셜 지표 옆 "N화 방영 중" 표시. 방영 중인 작품을 보는 중으로 집계했을 때만 붙인다.
    /// 회차는 서버 `nextEpisode`를 그대로 쓰고, 값이 없으면 표시 자체를 그리지 않는다
    static func airingBadge(_ indicator: AnimeInfo.SocialIndicator?, nextEpisode: Int?) -> String? {
        guard let indicator, indicator.metric == "WATCHING" else {
            return nil
        }
        guard indicator.phase == "SEASON_START" || indicator.phase == "RELEASING" else {
            return nil
        }
        guard let nextEpisode, nextEpisode > 0 else {
            return nil
        }
        return "\(nextEpisode)화 방영 중"
    }
}
