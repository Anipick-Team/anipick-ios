import ClientCore

/// 상세 목록의 작품 한 칸 (레거시 `Anime`·`SeriesAnime`). 서버가 비워 보낼 수 있는 값은 모두 선택값이다
public struct DetailAnime: Hashable, Sendable {
    public let animeId: Int?
    public let title: String?
    public let coverImageUrl: String?

    public init(animeId: Int?, title: String?, coverImageUrl: String?) {
        self.animeId = animeId
        self.title = title
        self.coverImageUrl = coverImageUrl
    }
}

/// 관련 작품 한 페이지 (레거시 `SeriesAnimeResult`)
public struct SeriesPage: Equatable, Sendable {
    public let animes: [DetailAnime]
    /// 전체 개수
    public let count: Int
    public let lastId: Int?

    public init(animes: [DetailAnime], count: Int, lastId: Int?) {
        self.animes = animes
        self.count = count
        self.lastId = lastId
    }
}

/// 함께 볼만한 작품 한 페이지 (레거시 `RecommendationResult`)
public struct AnimeRecommendationPage: Equatable, Sendable {
    public let animes: [DetailAnime]
    public let referenceAnimeTitle: String?
    public let lastId: Int?

    public init(animes: [DetailAnime], referenceAnimeTitle: String?, lastId: Int?) {
        self.animes = animes
        self.referenceAnimeTitle = referenceAnimeTitle
        self.lastId = lastId
    }
}

/// 제작사 작품 한 칸 (레거시 `AnimeWithSeasonYear`). 방영 연도는 문자열이다
public struct StudioAnime: Hashable, Sendable {
    public let animeId: Int?
    public let title: String?
    public let coverImageUrl: String?
    public let seasonYear: String

    public init(animeId: Int?, title: String?, coverImageUrl: String?, seasonYear: String) {
        self.animeId = animeId
        self.title = title
        self.coverImageUrl = coverImageUrl
        self.seasonYear = seasonYear
    }
}

/// 제작사 상세 한 페이지 (레거시 `StudioDetailResult`)
public struct StudioPage: Equatable, Sendable {
    public let studioName: String
    public let animes: [StudioAnime]
    public let lastId: Int?
    public let lastValue: String?

    public init(studioName: String, animes: [StudioAnime], lastId: Int?, lastValue: String?) {
        self.studioName = studioName
        self.animes = animes
        self.lastId = lastId
        self.lastValue = lastValue
    }
}

/// 캐릭터나 성우 한 명 (레거시 `AnimeCharacter`·`VoiceActor`)
public struct CastPerson: Hashable, Sendable {
    public let id: Int
    public let name: String
    public let imageUrl: String?

    public init(id: Int, name: String, imageUrl: String?) {
        self.id = id
        self.name = name
        self.imageUrl = imageUrl
    }
}

/// 캐릭터와 성우 한 쌍 (레거시 `CharacterAndVoiceActorInfo`)
public struct CastMember: Hashable, Sendable {
    public let character: CastPerson?
    public let voiceActor: CastPerson?

    public init(character: CastPerson?, voiceActor: CastPerson?) {
        self.character = character
        self.voiceActor = voiceActor
    }
}

/// 성우가 맡은 배역 하나 (레거시 `PersonWork`)
public struct PersonWork: Hashable, Sendable {
    public let animeId: Int
    public let animeTitle: String
    public let characterId: Int
    public let characterName: String
    public let characterImageUrl: String?

    public init(
        animeId: Int, animeTitle: String, characterId: Int, characterName: String,
        characterImageUrl: String?
    ) {
        self.animeId = animeId
        self.animeTitle = animeTitle
        self.characterId = characterId
        self.characterName = characterName
        self.characterImageUrl = characterImageUrl
    }
}

/// 성우 상세 한 페이지 (레거시 `PersonDetailResult`)
public struct PersonPage: Equatable, Sendable {
    public let name: String
    public let profileImageUrl: String?
    public let isLiked: Bool
    /// 참여 작품 전체 개수
    public let count: Int
    public let lastId: Int
    public let works: [PersonWork]

    public init(
        name: String, profileImageUrl: String?, isLiked: Bool, count: Int, lastId: Int,
        works: [PersonWork]
    ) {
        self.name = name
        self.profileImageUrl = profileImageUrl
        self.isLiked = isLiked
        self.count = count
        self.lastId = lastId
        self.works = works
    }
}

/// 애니 상세 정보 (레거시 `AnimeDetail`). animeId 말고는 모두 선택값이다
public struct AnimeInfo: Equatable, Sendable {
    public struct Studio: Hashable, Sendable {
        public let studioId: Int?
        public let name: String?

        public init(studioId: Int?, name: String?) {
            self.studioId = studioId
            self.name = name
        }
    }

    /// 연도·분기 인기 순위 (예: 2025년 3분기 4위). 서버가 랭킹 제외 대상이면 키를 빼고 보낸다
    public struct YearSeasonRanking: Hashable, Sendable {
        public let year: Int
        /// 1~4 분기
        public let season: Int
        public let rank: Int

        public init(year: Int, season: Int, rank: Int) {
            self.year = year
            self.season = season
            self.rank = rank
        }
    }

    /// 소셜 지표 (방영 상태에 따라 "N명이 보는 중" 같은 시청 상태 수). 서버가 미노출로 판정하면 nil
    public struct SocialIndicator: Hashable, Sendable {
        /// 노출 단계. NOT_YET_RELEASED·SEASON_START·RELEASING·FINISHED
        public let phase: String
        /// 집계 기준. WANT_TO_WATCH(볼 애니)·WATCHING(보는 중)·COMPLETED(다 본 애니)
        public let metric: String
        /// 서버 기준 5 이상만 내려온다
        public let count: Int

        public init(phase: String, metric: String, count: Int) {
            self.phase = phase
            self.metric = metric
            self.count = count
        }
    }

    /// 시청 가능한 OTT 한 곳. 서버가 링크 없이 보낸 곳은 목록에 넣지 않는다
    public struct Ott: Hashable, Sendable {
        /// netflix·laftel·disneyplus·crunchyroll·coupangplay·watcha·wavve·tving
        public let domainKey: String
        public let linkUrl: String

        public init(domainKey: String, linkUrl: String) {
            self.domainKey = domainKey
            self.linkUrl = linkUrl
        }
    }

    /// 외부 사이트 평점 하나. 서버가 점수 없이 보낸 곳은 목록에 넣지 않는다
    public struct GlobalRating: Hashable, Sendable {
        /// imdb·myanimelist·anilist·ann·laftel
        public let sourceKey: String
        public let score: Double
        /// 서버가 10점 만점으로 환산해 보낸다
        public let maxScore: Double

        public init(sourceKey: String, score: Double, maxScore: Double) {
            self.sourceKey = sourceKey
            self.score = score
            self.maxScore = maxScore
        }
    }

    public let animeId: Int
    public let title: String?
    public let coverImageUrl: String?
    public let bannerImageUrl: String?
    public let description: String?
    public let averageRating: String?
    public let isLiked: Bool?
    /// WATCHLIST·WATCHING·FINISHED 또는 nil
    public let watchStatus: String?
    public let type: String?
    public let reviewCount: Int?
    public let genres: [String]?
    public let episode: Int?
    public let airDate: String?
    public let status: String?
    public let age: String?
    public let studios: [Studio]?
    public let yearSeasonRanking: YearSeasonRanking?
    /// 방영 상태 원문 (NOT_YET_RELEASED·RELEASING·FINISHED·CANCELLED·HIATUS). 한글 표기는 status
    public let airingStatus: String?
    public let socialIndicator: SocialIndicator?
    /// 다음 방영 회차 (서버 `nextEpisode`). 상세 응답에 키가 없거나 null이면 nil
    public let nextEpisode: Int?
    /// 서버가 키를 보내지 않으면 nil, 보냈는데 링크가 하나도 없으면 빈 배열
    public let otts: [Ott]?
    /// 서버가 키를 보내지 않으면 nil, 보냈는데 점수가 하나도 없으면 빈 배열
    public let globalRatings: [GlobalRating]?

    public init(
        animeId: Int, title: String?, coverImageUrl: String?, bannerImageUrl: String?,
        description: String?,
        averageRating: String?, isLiked: Bool?, watchStatus: String?, type: String?,
        reviewCount: Int?,
        genres: [String]?, episode: Int?, airDate: String?, status: String?, age: String?,
        studios: [Studio]?, yearSeasonRanking: YearSeasonRanking? = nil,
        airingStatus: String? = nil, socialIndicator: SocialIndicator? = nil,
        otts: [Ott]? = nil, globalRatings: [GlobalRating]? = nil, nextEpisode: Int? = nil
    ) {
        self.animeId = animeId
        self.title = title
        self.coverImageUrl = coverImageUrl
        self.bannerImageUrl = bannerImageUrl
        self.description = description
        self.averageRating = averageRating
        self.isLiked = isLiked
        self.watchStatus = watchStatus
        self.type = type
        self.reviewCount = reviewCount
        self.genres = genres
        self.episode = episode
        self.airDate = airDate
        self.status = status
        self.age = age
        self.studios = studios
        self.yearSeasonRanking = yearSeasonRanking
        self.airingStatus = airingStatus
        self.socialIndicator = socialIndicator
        self.otts = otts
        self.globalRatings = globalRatings
        self.nextEpisode = nextEpisode
    }
}

public protocol DetailClient: Sendable {
    /// 관련 작품 (`GET api/animes/{id}/series`, size=10). 결과가 없으면 nil
    func series(animeId: Int, lastId: Int?) async throws(TransportError) -> SeriesPage?
    /// 함께 볼만한 작품 (`GET api/animes/{id}/recommendations`, size=10). 결과나 목록이 없으면 nil
    func recommendations(animeId: Int, lastId: Int?) async throws(TransportError)
        -> AnimeRecommendationPage?
    /// 제작사 작품 (`GET api/studios/{id}/animes`, size=20). 이름·커서·목록은 필수 값 (없으면 `.decoding`)
    func studio(id: Int, lastId: Int?, lastValue: String?) async throws(TransportError)
        -> StudioPage
    /// 캐릭터·성우진 첫 20명 (`GET api/animes/{id}/characters`). 필수 값이 없으면 `.decoding`
    func characters(animeId: Int) async throws(TransportError) -> [CastMember]
    /// 성우 상세 (`GET api/person/{id}`, lastId·size=20). 모든 값이 필수 (없으면 `.decoding`)
    func person(id: Int, lastId: Int?) async throws(TransportError) -> PersonPage
    /// 인물 좋아요 (`POST`·`DELETE api/persons/{id}/like`). 응답은 보지 않는다
    func setPersonLike(id: Int, liked: Bool) async throws(TransportError)
    /// 애니 상세 (`GET api/animes/{id}/detail/info`). 결과가 없으면 `.decoding`.
    /// 연도·분기 순위와 소셜 지표는 값이 하나라도 비면 nil
    func animeInfo(id: Int) async throws(TransportError) -> AnimeInfo
    /// 상세의 캐스트 (`GET api/animes/{id}/detail/actor`)
    func detailCast(animeId: Int) async throws(TransportError) -> [CastMember]
    /// 상세의 관련 작품 (`GET api/animes/{id}/detail/series`)
    func detailSeries(animeId: Int) async throws(TransportError) -> [DetailAnime]
    /// 상세의 함께 볼만한 작품 (`GET api/animes/{id}/detail/recommendation`)
    func detailRecommendations(animeId: Int) async throws(TransportError) -> [DetailAnime]
    /// 애니 좋아요 (`POST api/animes/{id}/like` JSON {animeId}) / 취소 (`DELETE`).
    /// 레거시처럼 HTTP 상태를 보지 않고 본문을 읽으면 성공이다
    func setAnimeLike(id: Int, liked: Bool) async throws(TransportError)
    /// 볼 애니·보는 중·다 본 애니 (`POST api/users/{id}/status` JSON {status}). 본문 code를 돌려준다 (128: 이미 상태가 있음)
    func setWatchStatus(animeId: Int, status: String) async throws(TransportError) -> Int
    /// 시청 상태 지우기 (`DELETE api/users/{id}/status`)
    func deleteWatchStatus(animeId: Int) async throws(TransportError)
}
