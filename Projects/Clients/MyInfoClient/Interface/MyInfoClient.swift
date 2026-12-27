import ClientCore
import Foundation

/// 볼·보는 중·다 본 애니 (서버 `status` 값)
public enum WatchStatus: String, CaseIterable, Sendable {
    case watchList = "WATCHLIST"
    case watching = "WATCHING"
    case finished = "FINISHED"
}

/// 목록의 애니 한 칸 (레거시 `ToWatchAnime`·`LikedAnime`)
public struct MyAnime: Hashable, Sendable {
    public let animeId: Int?
    public let title: String?
    public let coverImageUrl: String?
    /// 다 본 애니에서만 온다
    public let myRating: Double?

    public init(animeId: Int?, title: String?, coverImageUrl: String?, myRating: Double? = nil) {
        self.animeId = animeId
        self.title = title
        self.coverImageUrl = coverImageUrl
        self.myRating = myRating
    }
}

/// 좋아요한 인물 한 칸 (레거시 `LikedRatedPerson`)
public struct MyPerson: Hashable, Sendable {
    public let personId: Int?
    public let name: String?
    public let profileImageUrl: String?

    public init(personId: Int?, name: String?, profileImageUrl: String?) {
        self.personId = personId
        self.name = name
        self.profileImageUrl = profileImageUrl
    }
}

/// 한 페이지. `count`는 전체 개수
public struct MyPage<Item: Hashable & Sendable>: Equatable, Sendable {
    public let count: Int
    public let items: [Item]
    /// 다음 페이지 커서. 서버가 비워 보낼 수 있다
    public let lastId: Int?
    /// `lastId`와 짝인 정렬 기준 값. 다 본 애니는 다음 페이지에 함께 돌려보내야 한다
    public let lastValue: String?

    public init(count: Int, items: [Item], lastId: Int?, lastValue: String? = nil) {
        self.count = count
        self.items = items
        self.lastId = lastId
        self.lastValue = lastValue
    }
}

/// 다 본 애니 정렬 (서버 `sort` 값). 서버 기본값은 latest
public enum FinishedSort: String, CaseIterable, Sendable {
    /// 평가한 시간순 (평가가 없으면 다 본 애니가 된 시간)
    case latest
    /// 방영일순
    case startDate
    case ratingDesc
    case ratingAsc
}

/// 평가한 작품 정렬 (서버 `sort` 값)
public enum RatedSort: String, CaseIterable, Sendable {
    case latest
    case likes
    case ratingDesc
    case ratingAsc
}

/// 평가한 작품 한 칸 (레거시 `MyReview`)
public struct RatedReview: Hashable, Sendable {
    public let animeId: Int?
    public let title: String?
    public let coverImageUrl: String?
    public let rating: Double?
    public let reviewId: Int?
    public let reviewContent: String?
    public let createdAt: String?
    public let likeCount: Int?

    public init(
        animeId: Int?,
        title: String?,
        coverImageUrl: String?,
        rating: Double?,
        reviewId: Int?,
        reviewContent: String?,
        createdAt: String?,
        likeCount: Int?
    ) {
        self.animeId = animeId
        self.title = title
        self.coverImageUrl = coverImageUrl
        self.rating = rating
        self.reviewId = reviewId
        self.reviewContent = reviewContent
        self.createdAt = createdAt
        self.likeCount = likeCount
    }
}

/// 평가한 작품 한 페이지. 개수·커서는 서버가 비워 보낼 수 있다
public struct RatedPage: Equatable, Sendable {
    public let count: Int?
    public let lastId: Int?
    public let reviews: [RatedReview]

    public init(count: Int?, lastId: Int?, reviews: [RatedReview]) {
        self.count = count
        self.lastId = lastId
        self.reviews = reviews
    }
}

/// 내 커뮤니티 게시글 (레거시 `MyCommunityPost`)
public struct MyPost: Hashable, Sendable {
    public let postId: Int
    public let animeTitle: String?
    public let animeCoverImageUrl: String?
    /// 첫 번째 장르 이름
    public let genre: String?
    public let title: String?
    public let content: String?
    /// 첨부 대표 이미지 주소 (인증 필요)
    public let thumbnailURL: URL?
    public let isSpoiler: Bool?
    public let viewCount: Int?
    public let likeCount: Int?
    public let commentCount: Int?
    public let createdAt: String?

    public init(
        postId: Int, animeTitle: String?, animeCoverImageUrl: String?, genre: String?,
        title: String?, content: String?, thumbnailURL: URL?, isSpoiler: Bool?,
        viewCount: Int?, likeCount: Int?, commentCount: Int?, createdAt: String?
    ) {
        self.postId = postId
        self.animeTitle = animeTitle
        self.animeCoverImageUrl = animeCoverImageUrl
        self.genre = genre
        self.title = title
        self.content = content
        self.thumbnailURL = thumbnailURL
        self.isSpoiler = isSpoiler
        self.viewCount = viewCount
        self.likeCount = likeCount
        self.commentCount = commentCount
        self.createdAt = createdAt
    }
}

/// 내 커뮤니티 댓글 (레거시 `MyCommunityComment`)
public struct MyComment: Hashable, Sendable {
    public let commentId: Int
    public let postId: Int?
    public let animeTitle: String?
    public let animeCoverImageUrl: String?
    public let genre: String?
    public let postTitle: String?
    public let content: String?
    public let likeCount: Int?
    public let createdAt: String?

    public init(
        commentId: Int, postId: Int?, animeTitle: String?, animeCoverImageUrl: String?,
        genre: String?, postTitle: String?, content: String?, likeCount: Int?, createdAt: String?
    ) {
        self.commentId = commentId
        self.postId = postId
        self.animeTitle = animeTitle
        self.animeCoverImageUrl = animeCoverImageUrl
        self.genre = genre
        self.postTitle = postTitle
        self.content = content
        self.likeCount = likeCount
        self.createdAt = createdAt
    }
}

/// 내 콘텐츠 한 페이지. 개수·커서는 서버가 비워 보낼 수 있다
public struct ContentPage<Item: Hashable & Sendable>: Equatable, Sendable {
    public let count: Int?
    public let lastId: Int?
    public let items: [Item]

    public init(count: Int?, lastId: Int?, items: [Item]) {
        self.count = count
        self.lastId = lastId
        self.items = items
    }
}

/// 마이페이지 메인 정보 (레거시 `UserProfile`)
public struct MyProfile: Equatable, Sendable {
    public struct WatchCounts: Equatable, Sendable {
        public let watchList: Int?
        public let watching: Int?
        public let finished: Int?

        public init(watchList: Int?, watching: Int?, finished: Int?) {
            self.watchList = watchList
            self.watching = watching
            self.finished = finished
        }
    }

    public let profileImageUrl: String?
    public let watchCounts: WatchCounts?
    /// 최대 10개
    public let likedAnimes: [MyAnime]?

    public init(profileImageUrl: String?, watchCounts: WatchCounts?, likedAnimes: [MyAnime]?) {
        self.profileImageUrl = profileImageUrl
        self.watchCounts = watchCounts
        self.likedAnimes = likedAnimes
    }
}

/// 마이페이지 목록 (레거시 `MyInfoAPI`)
public protocol MyInfoClient: Sendable {
    /// 20개씩. 다음 페이지는 직전 페이지의 `lastId`·`lastValue`를 그대로 넘긴다.
    /// `sort`는 다 본 애니에서만 보낸다 (nil이면 서버 기본값 latest). 커서 값의 형식은 정렬마다 다르다
    func watchList(
        _ status: WatchStatus,
        sort: FinishedSort?,
        lastId: Int?,
        lastValue: String?
    ) async throws(TransportError) -> MyPage<MyAnime>
    /// 20개씩
    func likedAnimes(lastId: Int?) async throws(TransportError) -> MyPage<MyAnime>
    /// 30개씩
    func likedPersons(lastId: Int?) async throws(TransportError) -> MyPage<MyPerson>
    /// 평가한 작품 20개씩. `reviewOnly`는 레거시처럼 항상 false로 보낸다 (리뷰만 보기는 화면에서 거른다)
    func ratedReviews(sort: RatedSort, lastId: Int?, lastLikeCount: Int?, lastRating: Double?)
        async throws(TransportError) -> RatedPage

    /// 내 게시글 20개씩 (`api/mypage/community/posts`)
    func myPosts(lastId: Int?) async throws(TransportError) -> ContentPage<MyPost>
    /// 내 댓글 20개씩 (`api/mypage/community/comments`)
    func myComments(lastId: Int?) async throws(TransportError) -> ContentPage<MyComment>

    /// 마이페이지 메인 (`GET api/mypage`)
    func profile() async throws(TransportError) -> MyProfile
    /// 프로필 이미지 바이트 (`GET api/image/{id}`). HTTP 상태를 보지 않고 본문을 그대로 준다 (레거시)
    func profileImage(id: Int) async throws(TransportError) -> Data
    /// 프로필 이미지 올리기 (multipart `profileImageFile`). 받은 이미지 id를 이 기기에 저장하고 돌려준다
    func uploadProfileImage(jpeg: Data) async throws(TransportError) -> Int
}
