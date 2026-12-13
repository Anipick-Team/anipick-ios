import SwiftUI

/// `AsyncImage`와 같은 모양으로 쓰되 `imageLoader`(메모리·디스크 캐시)로 받는다.
///
/// 받기 전에 크기를 정할 수 없는 칸(표지 비율로 너비가 정해지는 칸 등)에 쓴다.
/// 기본은 원본 크기로 받는다. 정해진 크기를 채우는 칸은 표시 크기로 줄여 받는
/// `RemoteImage`가 메모리를 덜 쓴다.
///
/// ```swift
/// CachedAsyncImage(url: URL(string: review.coverImageUrl)) { phase in
///     switch phase {
///     case .success(let image):
///         image.resizable().scaledToFit()
///     default:
///         Image(.animeThumbnail).resizable().scaledToFit()
///     }
/// }
/// .frame(height: 72)
/// ```
public struct CachedAsyncImage<Content: View>: View {
    private let url: URL?
    private let maxPixelSize: Int
    private let content: (AsyncImagePhase) -> Content

    @Environment(\.imageLoader) private var loader
    @State private var loaded: (url: URL, phase: AsyncImagePhase)?

    /// - Parameter maxPixelSize: 긴 변의 최대 픽셀 수. 기본은 줄이지 않는다
    public init(
        url: URL?,
        maxPixelSize: Int = ImagePixelSize.original,
        @ViewBuilder content: @escaping (AsyncImagePhase) -> Content
    ) {
        self.url = url
        self.maxPixelSize = maxPixelSize
        self.content = content
    }

    public var body: some View {
        content(phase)
            .task(id: url) {
                await load()
            }
    }

    private var phase: AsyncImagePhase {
        guard let url else {
            return .failure(URLError(.badURL))
        }
        if let loaded, loaded.url == url {
            return loaded.phase
        }
        return .empty
    }

    private func load() async {
        guard let url else {
            return
        }
        do {
            let image = try await loader.image(for: url, maxPixelSize: maxPixelSize)
            loaded = (url, .success(Image(uiImage: image)))
        } catch is CancellationError {
            // 화면에서 사라져 취소됐다. 다시 보이면 새로 받는다(캐시에 있으면 바로 나온다)
        } catch {
            loaded = (url, .failure(error))
        }
    }
}

#Preview("불러옴 · 실패") {
    let url = URL(string: "https://example.com/cover.png")
    VStack(spacing: 16) {
        CachedAsyncImage(url: url) { phase in
            if case .success(let image) = phase {
                image.resizable().scaledToFit()
            } else {
                Color.gray.opacity(0.2)
            }
        }
        .frame(height: 120)
        .environment(\.imageLoader, StaticImageLoader(image: UIImage(systemName: "photo")))

        CachedAsyncImage(url: url) { phase in
            if case .success(let image) = phase {
                image.resizable().scaledToFit()
            } else {
                Color.gray.opacity(0.2)
            }
        }
        .frame(width: 120, height: 120)
        .environment(\.imageLoader, StaticImageLoader(image: nil))
    }
}
