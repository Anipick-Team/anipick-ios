import Foundation
import Testing
import os

@testable import DesignSystem

/// 테스트마다 새 임시 폴더와 움직일 수 있는 시계를 쓴다
private struct DiskFixture {
    let directory = FileManager.default.temporaryDirectory
        .appending(path: "ImageDiskCacheTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    let clock = OSAllocatedUnfairLock(initialState: Date(timeIntervalSince1970: 1_800_000_000))

    func cache(
        maxAge: TimeInterval = 60 * 60, sizeLimit: Int = 10 * 1024 * 1024,
        trimInterval: Int = 1000
    ) -> ImageDiskCache {
        return ImageDiskCache(
            directory: directory, maxAge: maxAge, sizeLimit: sizeLimit,
            trimInterval: trimInterval, now: { [clock] in clock.withLock { $0 } })
    }

    func advance(_ seconds: TimeInterval) {
        clock.withLock { $0 = $0.addingTimeInterval(seconds) }
    }
}

@Suite("이미지 디스크 캐시")
struct ImageDiskCacheTests {
    private let fixture = DiskFixture()
    private let url = URL(string: "https://anipick.test/api/image/1")!

    @Test("저장한 데이터를 같은 주소로 다시 읽는다. 다른 인스턴스에서도 읽힌다")
    func storesAndReads() {
        let data = Data("cover".utf8)
        fixture.cache().store(data, for: url)

        #expect(fixture.cache().data(for: url) == data)
        #expect(fixture.cache().data(for: URL(string: "https://anipick.test/api/image/2")!) == nil)
    }

    @Test("maxAge가 지나면 없는 것으로 보고 파일을 지운다")
    func expires() {
        let cache = fixture.cache(maxAge: 60)
        cache.store(Data("cover".utf8), for: url)

        fixture.advance(59)
        #expect(cache.data(for: url) != nil)

        fixture.advance(2)
        #expect(cache.data(for: url) == nil)
        #expect(!FileManager.default.fileExists(atPath: cache.fileURL(for: url).path()))
    }

    @Test("다시 저장하면 만료 시각을 새로 센다")
    func restoreResetsAge() {
        let cache = fixture.cache(maxAge: 60)
        cache.store(Data("old".utf8), for: url)
        fixture.advance(50)
        cache.store(Data("new".utf8), for: url)
        fixture.advance(50)

        #expect(cache.data(for: url) == Data("new".utf8))
    }

    @Test("용량을 넘으면 오래 안 쓴 것부터 지운다 (읽으면 최근에 쓴 것이 된다)")
    func trimsLeastRecentlyUsed() {
        let cache = fixture.cache(sizeLimit: 25_000)
        let a = URL(string: "https://anipick.test/a")!
        let b = URL(string: "https://anipick.test/b")!
        let c = URL(string: "https://anipick.test/c")!
        let body = Data(repeating: 7, count: 10_000)

        cache.store(body, for: a)
        fixture.advance(60)
        cache.store(body, for: b)
        fixture.advance(60)
        _ = cache.data(for: a)
        fixture.advance(60)
        cache.store(body, for: c)
        cache.trim()

        #expect(cache.data(for: a) != nil)
        #expect(cache.data(for: b) == nil)
        #expect(cache.data(for: c) != nil)
    }

    @Test("remove는 한 주소만, removeAll은 모두 지운다")
    func removes() {
        let cache = fixture.cache()
        let other = URL(string: "https://anipick.test/other")!
        cache.store(Data("1".utf8), for: url)
        cache.store(Data("2".utf8), for: other)

        cache.remove(for: url)
        #expect(cache.data(for: url) == nil)
        #expect(cache.data(for: other) != nil)

        cache.removeAll()
        #expect(cache.data(for: other) == nil)
    }
}
