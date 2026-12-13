import Foundation
import UIKit

extension URLSession {
    /// 이미지 전용 세션. 디스크 캐시는 `ImageDiskCache`가 맡으므로 `URLCache`는 쓰지 않는다.
    /// (서버가 `no-cache`를 보내면 `URLCache`는 매번 다시 받아 디스크만 차지했다)
    nonisolated public static let imageSession: URLSession = {
        // 예전 URLCache 폴더를 비운다
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        try? FileManager.default.removeItem(
            at: caches.appending(path: "RemoteImage", directoryHint: .isDirectory))

        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()
}

/// 원격 이미지를 받아 줄이고 메모리·디스크에 담아 둔다.
///
/// - 메모리 캐시: `URL + maxPixelSize` → 줄인 이미지 (`NSCache`, 메모리 부족 시 자동 비움)
/// - 디스크 캐시: `URL` → 받은 원본 데이터 (`ImageDiskCache`, 앱을 다시 켜도 남음)
/// - 같은 키를 동시에 요청하면 다운로드는 1번
/// - 실패와 이미지로 읽히지 않는 데이터는 캐시하지 않는다
public actor RemoteImageLoader: ImageLoading {
    public static let shared = RemoteImageLoader(diskCache: .shared)

    private struct CacheKey: Hashable {
        let url: URL
        let maxPixelSize: Int

        var cacheKey: NSString {
            return "\(maxPixelSize)|\(url.absoluteString)" as NSString
        }
    }

    private let session: URLSession
    private let diskCache: ImageDiskCache?
    private let prepare: (@Sendable (URLRequest) async -> URLRequest)?
    private let memory = NSCache<NSString, UIImage>()
    private var inFlight: [CacheKey: Task<UIImage, any Error>] = [:]
    /// 메모리에 담은 크기들. `removeCachedImages(for:)`가 한 주소의 크기별 항목을 모두 지울 때 쓴다
    private var memorySizes: [URL: Set<Int>] = [:]

    /// - Parameters:
    ///   - diskCache: 받은 원본을 담아 둘 디스크 캐시. `nil`이면 메모리에만 둔다
    ///   - memoryCostLimit: 메모리에 둘 디코딩된 이미지의 최대 바이트
    ///   - prepare: 요청을 보내기 전에 고친다 (인증이 필요한 이미지에 토큰 헤더 붙이기 등)
    public init(
        session: URLSession = .imageSession,
        diskCache: ImageDiskCache? = nil,
        memoryCountLimit: Int = 200,
        memoryCostLimit: Int = 100 * 1024 * 1024,
        prepare: (@Sendable (URLRequest) async -> URLRequest)? = nil
    ) {
        self.session = session
        self.diskCache = diskCache
        self.prepare = prepare
        memory.countLimit = memoryCountLimit
        memory.totalCostLimit = memoryCostLimit
    }

    public func image(for url: URL, maxPixelSize: Int) async throws -> UIImage {
        let key = CacheKey(url: url, maxPixelSize: maxPixelSize)
        if let cached = memory.object(forKey: key.cacheKey) {
            return cached
        }
        if let running = inFlight[key] {
            return try await running.value
        }

        let task = Task { [session, diskCache, prepare] in
            return try await Self.load(
                url, maxPixelSize: maxPixelSize, session: session, diskCache: diskCache,
                prepare: prepare)
        }
        inFlight[key] = task
        defer { inFlight[key] = nil }

        let image = try await task.value
        memory.setObject(image, forKey: key.cacheKey, cost: Self.cost(of: image))
        memorySizes[url, default: []].insert(maxPixelSize)
        return image
    }

    /// 이 주소의 이미지를 메모리·디스크에서 지운다. 주소는 같은데 내용이 바뀌었을 때 부른다 (프로필 사진 변경)
    public func removeCachedImages(for url: URL) {
        for size in memorySizes.removeValue(forKey: url) ?? [] {
            memory.removeObject(forKey: CacheKey(url: url, maxPixelSize: size).cacheKey)
        }
        diskCache?.remove(for: url)
    }

    @concurrent
    private static func load(
        _ url: URL,
        maxPixelSize: Int,
        session: URLSession,
        diskCache: ImageDiskCache?,
        prepare: (@Sendable (URLRequest) async -> URLRequest)?
    ) async throws -> UIImage {
        // 디스크에 있으면 네트워크 없이 줄인다. 읽을 수 없으면 다시 받는다
        if let data = diskCache?.data(for: url),
            let image = try? await ImageDownsampler.downsample(data, maxPixelSize: maxPixelSize)
        {
            return image
        }

        var request = URLRequest(url: url)
        if let prepare {
            request = await prepare(request)
        }
        let (data, response) = try await session.data(for: request)
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            throw RemoteImageError.http(status: http.statusCode)
        }
        let image = try await ImageDownsampler.downsample(data, maxPixelSize: maxPixelSize)
        // 이미지로 읽힌 데이터만 디스크에 둔다
        diskCache?.store(data, for: url)
        return image
    }

    /// 디코딩된 이미지가 메모리에서 차지하는 대략의 바이트
    private static func cost(of image: UIImage) -> Int {
        guard let cgImage = image.cgImage else {
            return 0
        }
        return cgImage.bytesPerRow * cgImage.height
    }
}
