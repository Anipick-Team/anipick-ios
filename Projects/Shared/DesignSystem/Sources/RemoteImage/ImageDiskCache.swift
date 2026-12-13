import CryptoKit
import Foundation
import os

/// 받은 원본 이미지 데이터를 디스크에 담아 둔다.
///
/// 서버 캐시 헤더와 상관없이 `maxAge` 동안은 네트워크 없이 쓴다.
/// 애니픽 서버의 `api/image/{id}`는 `Cache-Control: no-cache`에 ETag·Last-Modified가 없어
/// `URLCache`로는 매번 처음부터 다시 받기 때문이다.
///
/// - 파일 이름: URL의 SHA-256
/// - 만료: 저장한 시각(생성일)부터 `maxAge`가 지나면 없는 것으로 보고 지운다
/// - 용량: 파일 크기 합이 `sizeLimit`을 넘으면 오래 안 쓴 것(수정일)부터 지운다. 읽을 때 수정일을 갱신한다
nonisolated public final class ImageDiskCache: Sendable {
    /// 표지·배너 등 공개 이미지. 주소가 바뀌지 않으면 내용도 거의 바뀌지 않아 7일 둔다
    public static let shared = ImageDiskCache(name: "RemoteImageData")

    public let directory: URL
    public let maxAge: TimeInterval
    public let sizeLimit: Int
    private let now: @Sendable () -> Date
    /// 저장 몇 번마다 용량을 정리할지
    private let trimInterval: Int
    private let writesSinceTrim = OSAllocatedUnfairLock(initialState: Int.max)

    /// - Parameters:
    ///   - name: Caches 디렉터리 아래 폴더 이름
    ///   - maxAge: 저장 후 이 시간(초)이 지나면 다시 받는다
    ///   - sizeLimit: 디스크에 둘 최대 바이트
    public convenience init(
        name: String,
        maxAge: TimeInterval = 7 * 24 * 60 * 60,
        sizeLimit: Int = 200 * 1024 * 1024
    ) {
        let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        self.init(
            directory: caches.appending(path: name, directoryHint: .isDirectory),
            maxAge: maxAge,
            sizeLimit: sizeLimit
        )
    }

    init(
        directory: URL,
        maxAge: TimeInterval,
        sizeLimit: Int,
        trimInterval: Int = 20,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.directory = directory
        self.maxAge = maxAge
        self.sizeLimit = sizeLimit
        self.trimInterval = trimInterval
        self.now = now
    }

    /// 만료되지 않은 데이터. 없거나 만료됐으면 `nil` (만료된 파일은 지운다)
    public func data(for url: URL) -> Data? {
        let file = fileURL(for: url)
        let path = file.path(percentEncoded: false)
        let fileManager = FileManager.default
        guard
            let attributes = try? fileManager.attributesOfItem(atPath: path),
            let created = attributes[.creationDate] as? Date
        else {
            return nil
        }
        guard now().timeIntervalSince(created) < maxAge else {
            try? fileManager.removeItem(at: file)
            return nil
        }
        guard let data = try? Data(contentsOf: file) else {
            return nil
        }
        // 최근에 쓴 것으로 표시 (용량 정리 순서)
        try? fileManager.setAttributes([.modificationDate: now()], ofItemAtPath: path)
        return data
    }

    public func store(_ data: Data, for url: URL) {
        let fileManager = FileManager.default
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        let file = fileURL(for: url)
        // 덮어쓰면 생성일이 남으므로 지우고 새로 쓴다 (만료 시각을 다시 센다)
        try? fileManager.removeItem(at: file)
        guard (try? data.write(to: file, options: .atomic)) != nil else {
            return
        }
        let stamp = now()
        try? fileManager.setAttributes(
            [.creationDate: stamp, .modificationDate: stamp],
            ofItemAtPath: file.path(percentEncoded: false))

        let shouldTrim = writesSinceTrim.withLock { (count: inout Int) -> Bool in
            if count >= trimInterval {
                count = 0
                return true
            }
            count += 1
            return false
        }
        if shouldTrim {
            trim()
        }
    }

    public func remove(for url: URL) {
        try? FileManager.default.removeItem(at: fileURL(for: url))
    }

    public func removeAll() {
        try? FileManager.default.removeItem(at: directory)
    }

    /// 만료된 파일을 지우고, 남은 용량이 `sizeLimit`을 넘으면 오래 안 쓴 것부터 지운다
    func trim() {
        let fileManager = FileManager.default
        let keys: [URLResourceKey] = [.creationDateKey, .contentModificationDateKey, .fileSizeKey]
        guard
            let files = try? fileManager.contentsOfDirectory(
                at: directory, includingPropertiesForKeys: keys)
        else {
            return
        }
        let current = now()
        var entries: [(file: URL, used: Date, size: Int)] = []
        for file in files {
            guard let values = try? file.resourceValues(forKeys: Set(keys)) else {
                continue
            }
            if let created = values.creationDate, current.timeIntervalSince(created) >= maxAge {
                try? fileManager.removeItem(at: file)
                continue
            }
            let size = values.fileSize ?? 0
            entries.append((file, values.contentModificationDate ?? .distantPast, size))
        }

        var total = entries.reduce(0) { $0 + $1.size }
        guard total > sizeLimit else {
            return
        }
        for entry in entries.sorted(by: { $0.used < $1.used }) {
            try? fileManager.removeItem(at: entry.file)
            total -= entry.size
            if total <= sizeLimit {
                break
            }
        }
    }

    func fileURL(for url: URL) -> URL {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory.appending(path: name, directoryHint: .notDirectory)
    }
}
