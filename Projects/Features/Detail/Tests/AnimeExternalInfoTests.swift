import DetailClientInterface
import Foundation
import Testing

@testable import DetailFeature

/// 3차 기획 Section 2의 글로벌 평점(F)·시청 가능한 OTT(G)
@Suite("상세 글로벌 평점·OTT 표시 값")
struct AnimeExternalInfoTests {
    @Test("F1. 글로벌 평점은 시안의 다섯 곳을 IMDB·MyAnimeList·AniList·ANN·라프텔 순으로, 점수는 소수 한 자리/만점")
    func ratingCards() {
        let cards = AnimeExternalInfo.ratingCards([
            .init(sourceKey: "laftel", score: 9.1, maxScore: 10),
            .init(sourceKey: "ann", score: 7.9, maxScore: 10),
            .init(sourceKey: "imdb", score: 7.8, maxScore: 10),
            .init(sourceKey: "anilist", score: 8.8, maxScore: 10),
            .init(sourceKey: "myanimelist", score: 8.72, maxScore: 10),
        ])

        #expect(
            cards == [
                .init(sourceKey: "imdb", title: "IMDB", score: "7.8/10"),
                .init(sourceKey: "myanimelist", title: "MyAnimeList", score: "8.7/10"),
                .init(sourceKey: "anilist", title: "AniList", score: "8.8/10"),
                .init(
                    sourceKey: "ann", title: "ANN", score: "7.9/10",
                    subtitle: "(Anime News Network)"),
                .init(sourceKey: "laftel", title: "라프텔", score: "9.1/10"),
            ])
    }

    @Test("F2. 정수 점수도 소수 한 자리로, 만점이 정수가 아니면 그대로 보인다")
    func ratingScoreFormat() {
        #expect(
            AnimeExternalInfo.ratingCards([.init(sourceKey: "imdb", score: 8, maxScore: 10)])
                .first?.score == "8.0/10")
        #expect(
            AnimeExternalInfo.ratingCards([.init(sourceKey: "imdb", score: 4.26, maxScore: 5.5)])
                .first?.score == "4.3/5.5")
    }

    @Test("F3. 모르는 출처는 그리지 않고, 값이 없으면 빈 목록이다")
    func ratingUnknownSources() {
        #expect(
            AnimeExternalInfo.ratingCards([
                .init(sourceKey: "rottentomatoes", score: 9.1, maxScore: 10)
            ]).isEmpty)

        // 2차 업데이트 QA: 라프텔 평점만 와도 카드를 그린다
        #expect(
            AnimeExternalInfo.ratingCards([.init(sourceKey: "laftel", score: 9.1, maxScore: 10)])
                == [.init(sourceKey: "laftel", title: "라프텔", score: "9.1/10")])
        #expect(AnimeExternalInfo.ratingCards(nil).isEmpty)
        #expect(AnimeExternalInfo.ratingCards([]).isEmpty)
    }

    @Test("G1. OTT는 서버 순서대로 한글 이름과 링크를 보인다")
    func ottRows() throws {
        let rows = AnimeExternalInfo.ottRows([
            .init(domainKey: "netflix", linkUrl: "https://www.netflix.com/title/1"),
            .init(domainKey: "tving", linkUrl: "https://www.tving.com/contents/1"),
        ])

        #expect(rows.map(\.name) == ["넷플릭스", "티빙"])
        #expect(rows.map(\.domainKey) == ["netflix", "tving"])
        #expect(try #require(rows.first).url.absoluteString == "https://www.netflix.com/title/1")
    }

    @Test(
        "G2. OTT 8곳의 한글 이름",
        arguments: [
            ("netflix", "넷플릭스"), ("laftel", "라프텔"), ("disneyplus", "디즈니 +"),
            ("crunchyroll", "크런치롤"), ("coupangplay", "쿠팡플레이"), ("watcha", "왓챠"),
            ("wavve", "웨이브"), ("tving", "티빙"),
        ])
    func ottNames(key: String, name: String) {
        #expect(
            AnimeExternalInfo.ottRows([.init(domainKey: key, linkUrl: "https://example.com")])
                .first?.name == name)
    }

    @Test("G3. 모르는 OTT와 열 수 없는 링크는 그리지 않는다")
    func ottUnknown() {
        #expect(
            AnimeExternalInfo.ottRows([
                .init(domainKey: "appletv", linkUrl: "https://tv.apple.com/1"),
                .init(domainKey: "netflix", linkUrl: "javascript:alert(1)"),
                .init(domainKey: "laftel", linkUrl: "laftel.net/item/1"),
            ]).isEmpty)
    }

    @Test("G4. 응답에 OTT 키가 없으면 영역을 숨기고, 있는데 비었으면 빈 상태를 보인다")
    func ottSection() {
        #expect(AnimeExternalInfo.ottSection(nil) == .hidden)
        #expect(AnimeExternalInfo.ottSection([]) == .empty)
        #expect(
            AnimeExternalInfo.ottSection([.init(domainKey: "appletv", linkUrl: "https://a.b")])
                == .empty)
        let section = AnimeExternalInfo.ottSection([
            .init(domainKey: "wavve", linkUrl: "https://www.wavve.com/player/1")
        ])
        #expect(
            section
                == .rows([
                    .init(
                        domainKey: "wavve", name: "웨이브",
                        url: URL(string: "https://www.wavve.com/player/1")!)
                ]))
    }
}
