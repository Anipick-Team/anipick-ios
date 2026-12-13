import ImageIO
import UIKit

/// 원본을 디코딩하지 않고 표시 크기로 줄인다 (WWDC18 "Image and Graphics Best Practices").
/// `maxPixelSize`가 원본보다 크면 원본 크기 그대로 둔다 (키우지 않는다).
nonisolated enum ImageDownsampler {
    @concurrent
    static func downsample(
        _ data: Data,
        maxPixelSize: Int
    ) async throws(RemoteImageError) -> UIImage {
        let sourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
        guard let source = CGImageSourceCreateWithData(data as CFData, sourceOptions) else {
            throw .invalidImageData
        }
        let thumbnailOptions =
            [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceShouldCacheImmediately: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: min(maxPixelSize, longSide(of: source)),
            ] as CFDictionary
        guard
            let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, thumbnailOptions)
        else {
            throw .invalidImageData
        }
        return UIImage(cgImage: thumbnail)
    }

    /// 원본의 긴 변 픽셀 수. 읽을 수 없으면 `Int.max` (`maxPixelSize`를 그대로 쓴다)
    private static func longSide(of source: CGImageSource) -> Int {
        guard
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
                as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int,
            max(width, height) > 0
        else {
            return Int.max
        }
        return max(width, height)
    }
}
