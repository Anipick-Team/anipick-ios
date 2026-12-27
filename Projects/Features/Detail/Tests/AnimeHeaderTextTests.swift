import DetailClientInterface
import Testing

@testable import DetailFeature

/// 인수 기준 B1~C3 (Specs/2026-12-13-3rd-plan-section2.md)
@Suite("상세 헤더 랭킹·소셜 지표 문구")
struct AnimeHeaderTextTests {
    @Test("B1. 연도는 뒤 두 자리, 순위 숫자만 강조한다")
    func ranking() {
        let parts = AnimeHeaderText.ranking(.init(year: 2020, season: 4, rank: 2))

        #expect(parts == .init(leading: "20년 4분기 랭킹 ", emphasis: "2", trailing: "위"))
        #expect(parts?.plain == "20년 4분기 랭킹 2위")
        #expect(
            AnimeHeaderText.ranking(.init(year: 2005, season: 1, rank: 13))?.plain
                == "05년 1분기 랭킹 13위")
    }

    @Test("B2. 순위 정보가 없으면 그리지 않는다")
    func noRanking() {
        #expect(AnimeHeaderText.ranking(nil) == nil)
    }

    @Test(
        "C1·C2. 문구는 집계한 시청 상태(metric)로 고르고, 보는 중만 방영 시작 주간을 따로 본다. 숫자는 세 자리마다 쉼표",
        arguments: [
            ("NOT_YET_RELEASED", "WANT_TO_WATCH", "1,230명이 보고 싶어 해요"),
            ("SEASON_START", "WATCHING", "1,230명이 보기 시작했어요!"),
            ("RELEASING", "WATCHING", "지금 1,230 명이 보고 있어요"),
            ("RELEASING", "COMPLETED", "1,230명이 완주한 애니"),
            ("FINISHED", "COMPLETED", "1,230명이 완주한 애니"),
            ("FINISHED", "WATCHING", "지금 1,230 명이 보고 있어요"),
        ])
    func social(phase: String, metric: String, expected: String) {
        let parts = AnimeHeaderText.social(.init(phase: phase, metric: metric, count: 1230))

        #expect(parts?.plain == expected)
        #expect(parts?.emphasis == "1,230")
    }

    @Test(
        "C4. 'N화 방영 중' 표시는 방영 중인 작품을 보는 중으로 집계했고 서버가 회차를 줬을 때만 붙는다",
        arguments: [
            ("SEASON_START", "WATCHING", 1, "1화 방영 중"),
            ("RELEASING", "WATCHING", 4, "4화 방영 중"),
            ("RELEASING", "WATCHING", nil, nil),
            ("RELEASING", "WATCHING", 0, nil),
            ("RELEASING", "COMPLETED", 4, nil),
            ("NOT_YET_RELEASED", "WANT_TO_WATCH", 1, nil),
            ("FINISHED", "WATCHING", 12, nil),
            ("FINISHED", "COMPLETED", 12, nil),
        ] as [(String, String, Int?, String?)])
    func airingBadge(phase: String, metric: String, nextEpisode: Int?, expected: String?) {
        let badge = AnimeHeaderText.airingBadge(
            .init(phase: phase, metric: metric, count: 1230), nextEpisode: nextEpisode)

        #expect(badge == expected)
    }

    @Test("C1. 천 미만은 쉼표 없이, 백만 이상은 쉼표 두 개")
    func socialCount() {
        #expect(
            AnimeHeaderText.social(.init(phase: "FINISHED", metric: "COMPLETED", count: 5))?
                .emphasis == "5")
        #expect(
            AnimeHeaderText.social(.init(phase: "FINISHED", metric: "COMPLETED", count: 1_234_567))?
                .emphasis == "1,234,567")
    }

    @Test("C3. 지표가 없거나 모르는 시청 상태면 문구도 '방영 중' 표시도 그리지 않는다")
    func noSocial() {
        #expect(AnimeHeaderText.social(nil) == nil)
        #expect(AnimeHeaderText.airingBadge(nil, nextEpisode: 4) == nil)
        #expect(
            AnimeHeaderText.social(.init(phase: "RELEASING", metric: "DROPPED", count: 99)) == nil)
        #expect(
            AnimeHeaderText.airingBadge(
                .init(phase: "RELEASING", metric: "DROPPED", count: 99), nextEpisode: 4) == nil)
    }
}
