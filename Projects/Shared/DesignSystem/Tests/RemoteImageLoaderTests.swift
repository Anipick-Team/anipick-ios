import Foundation
import Testing
import UIKit
import os

@testable import DesignSystem

/// 크기를 정한 단색 PNG
private func pngData(width: Int, height: Int) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let renderer = UIGraphicsImageRenderer(
        size: CGSize(width: width, height: height), format: format)
    return renderer.pngData { context in
        UIColor.systemTeal.setFill()
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    }
}

@Suite("이미지 다운샘플링")
struct ImageDownsamplerTests {
    @Test("긴 변을 maxPixelSize에 맞춰 비율대로 줄인다")
    func downsamplesToMaxPixelSize() async throws {
        let image = try await ImageDownsampler.downsample(
            pngData(width: 2000, height: 1000), maxPixelSize: 200)

        #expect(image.cgImage?.width == 200)
        #expect(image.cgImage?.height == 100)
    }

    @Test("original이면 줄이지 않고 원본 크기로 둔다")
    func keepsOriginalSize() async throws {
        let image = try await ImageDownsampler.downsample(
            pngData(width: 300, height: 120), maxPixelSize: ImagePixelSize.original)

        #expect(image.cgImage?.width == 300)
        #expect(image.cgImage?.height == 120)
    }

    @Test("이미지가 아닌 데이터는 invalidImageData")
    func rejectsInvalidData() async {
        await #expect(throws: RemoteImageError.invalidImageData) {
            try await ImageDownsampler.downsample(Data("not an image".utf8), maxPixelSize: 200)
        }
    }
}

@Suite("RemoteImageLoader", .timeLimit(.minutes(1)))
struct RemoteImageLoaderTests {
    private let server = ImageStubServer()

    @Test("같은 URL과 크기를 다시 요청하면 메모리 캐시에서 돌려준다")
    func servesFromMemoryCache() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let loader = RemoteImageLoader(session: server.session)

        let first = try await loader.image(for: server.url("a.png"), maxPixelSize: 100)
        let second = try await loader.image(for: server.url("a.png"), maxPixelSize: 100)

        #expect(server.requestCount == 1)
        #expect(first === second)
    }

    @Test("크기가 다르면 따로 받아 줄인다")
    func separatesCacheBySize() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let loader = RemoteImageLoader(session: server.session)

        let small = try await loader.image(for: server.url("a.png"), maxPixelSize: 100)
        let large = try await loader.image(for: server.url("a.png"), maxPixelSize: 300)

        #expect(server.requestCount == 2)
        #expect(small.cgImage?.width == 100)
        #expect(large.cgImage?.width == 300)
    }

    @Test("같은 키를 동시에 10번 요청해도 다운로드는 1번")
    func coalescesConcurrentRequests() async throws {
        server.respond(body: pngData(width: 400, height: 400), delay: .milliseconds(200))
        let loader = RemoteImageLoader(session: server.session)
        let url = server.url("a.png")

        let widths = try await withThrowingTaskGroup(of: Int?.self) { group in
            for _ in 0..<10 {
                group.addTask { try await loader.image(for: url, maxPixelSize: 100).cgImage?.width }
            }
            var widths: [Int?] = []
            for try await width in group {
                widths.append(width)
            }
            return widths
        }

        #expect(widths == Array(repeating: 100, count: 10))
        #expect(server.requestCount == 1)
    }

    @Test("HTTP 실패는 에러를 던지고 캐시하지 않는다")
    func doesNotCacheFailures() async throws {
        server.respond(status: 404, body: Data())
        let loader = RemoteImageLoader(session: server.session)
        let url = server.url("missing.png")

        await #expect(throws: RemoteImageError.http(status: 404)) {
            try await loader.image(for: url, maxPixelSize: 100)
        }
        server.respond(body: pngData(width: 400, height: 400))
        let image = try await loader.image(for: url, maxPixelSize: 100)

        #expect(server.requestCount == 2)
        #expect(image.cgImage?.width == 100)
    }

    @Test("prepare로 요청을 고친다 (인증이 필요한 이미지의 토큰). 없으면 그대로 보낸다")
    func preparesRequest() async throws {
        server.respond(body: pngData(width: 10, height: 10))
        let plain = RemoteImageLoader(session: server.session)
        let protected = RemoteImageLoader(session: server.session) { request in
            var request = request
            request.setValue("Bearer T", forHTTPHeaderField: "Authorization")
            return request
        }

        _ = try await plain.image(for: server.url("a.png"), maxPixelSize: 10)
        _ = try await protected.image(for: server.url("b.png"), maxPixelSize: 10)

        #expect(server.authorizations == [nil, "Bearer T"])
    }

    // MARK: - 디스크 캐시

    private func diskCache(
        clock: OSAllocatedUnfairLock<Date> = OSAllocatedUnfairLock(initialState: Date()),
        maxAge: TimeInterval = 60 * 60
    ) -> ImageDiskCache {
        let directory = FileManager.default.temporaryDirectory.appending(
            path: "RemoteImageLoaderTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        return ImageDiskCache(
            directory: directory, maxAge: maxAge, sizeLimit: 10 * 1024 * 1024,
            now: { clock.withLock { $0 } })
    }

    @Test("받은 원본을 디스크에 두어, 메모리가 빈 새 로더도 네트워크 없이 돌려준다 (앱을 다시 켠 경우)")
    func servesFromDiskCache() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let disk = diskCache()
        let url = server.url("a.png")

        _ = try await RemoteImageLoader(session: server.session, diskCache: disk)
            .image(for: url, maxPixelSize: 100)
        let relaunched = RemoteImageLoader(session: server.session, diskCache: disk)
        let small = try await relaunched.image(for: url, maxPixelSize: 100)
        let large = try await relaunched.image(for: url, maxPixelSize: 300)

        #expect(server.requestCount == 1)
        #expect(small.cgImage?.width == 100)
        #expect(large.cgImage?.width == 300)
    }

    @Test("디스크에 둔 지 maxAge가 지나면 다시 받는다")
    func refetchesAfterDiskExpiry() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let clock = OSAllocatedUnfairLock(initialState: Date(timeIntervalSince1970: 1_800_000_000))
        let disk = diskCache(clock: clock, maxAge: 60)
        let url = server.url("a.png")

        _ = try await RemoteImageLoader(session: server.session, diskCache: disk)
            .image(for: url, maxPixelSize: 100)
        clock.withLock { $0 = $0.addingTimeInterval(61) }
        _ = try await RemoteImageLoader(session: server.session, diskCache: disk)
            .image(for: url, maxPixelSize: 100)

        #expect(server.requestCount == 2)
    }

    @Test("HTTP 실패와 이미지로 읽히지 않는 데이터는 디스크에 두지 않는다")
    func doesNotStoreFailuresOnDisk() async throws {
        let disk = diskCache()
        let loader = RemoteImageLoader(session: server.session, diskCache: disk)
        let missing = server.url("missing.png")
        let broken = server.url("broken.png")

        server.respond(status: 404, body: pngData(width: 10, height: 10))
        await #expect(throws: RemoteImageError.http(status: 404)) {
            try await loader.image(for: missing, maxPixelSize: 100)
        }
        server.respond(body: Data("not an image".utf8))
        await #expect(throws: RemoteImageError.invalidImageData) {
            try await loader.image(for: broken, maxPixelSize: 100)
        }

        #expect(disk.data(for: missing) == nil)
        #expect(disk.data(for: broken) == nil)
    }

    @Test("디스크의 데이터가 이미지로 읽히지 않으면 다시 받는다")
    func refetchesWhenDiskDataIsBroken() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let disk = diskCache()
        let url = server.url("a.png")
        disk.store(Data("broken".utf8), for: url)

        let image = try await RemoteImageLoader(session: server.session, diskCache: disk)
            .image(for: url, maxPixelSize: 100)

        #expect(server.requestCount == 1)
        #expect(image.cgImage?.width == 100)
    }

    @Test("removeCachedImages는 그 주소의 모든 크기를 메모리에서 지운다 (프로필 사진 변경)")
    func removesCachedImagesFromMemory() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let loader = RemoteImageLoader(session: server.session)
        let url = server.url("profile")
        let other = server.url("other")

        _ = try await loader.image(for: url, maxPixelSize: 100)
        _ = try await loader.image(for: url, maxPixelSize: 200)
        _ = try await loader.image(for: other, maxPixelSize: 100)
        await loader.removeCachedImages(for: url)
        _ = try await loader.image(for: url, maxPixelSize: 100)
        _ = try await loader.image(for: url, maxPixelSize: 200)
        _ = try await loader.image(for: other, maxPixelSize: 100)

        #expect(server.requestCount == 5)
    }

    @Test("removeCachedImages는 그 주소만 디스크에서 지운다")
    func removesCachedImagesFromDisk() async throws {
        server.respond(body: pngData(width: 400, height: 400))
        let disk = diskCache()
        let loader = RemoteImageLoader(session: server.session, diskCache: disk)
        let url = server.url("profile")
        let other = server.url("other")

        _ = try await loader.image(for: url, maxPixelSize: 100)
        _ = try await loader.image(for: other, maxPixelSize: 100)
        await loader.removeCachedImages(for: url)

        #expect(disk.data(for: url) == nil)
        #expect(disk.data(for: other) != nil)
    }

    @Test("prepare는 디스크에 없을 때만 부른다 (토큰 받기를 건너뛴다)")
    func skipsPrepareOnDiskHit() async throws {
        server.respond(body: pngData(width: 10, height: 10))
        let disk = diskCache()
        let prepared = OSAllocatedUnfairLock(initialState: 0)
        let makeLoader = { [server] in
            RemoteImageLoader(session: server.session, diskCache: disk) { request in
                prepared.withLock { $0 += 1 }
                return request
            }
        }

        _ = try await makeLoader().image(for: server.url("a.png"), maxPixelSize: 10)
        _ = try await makeLoader().image(for: server.url("a.png"), maxPixelSize: 10)

        #expect(prepared.withLock { $0 } == 1)
        #expect(server.requestCount == 1)
    }
}
