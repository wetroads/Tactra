// Tactra/Models/RecipientModel.swift — 25 Apr 2026 a2
import SwiftUI
import SwiftData
import ImageIO
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

@Model
final class Recipient {
    var name: String?
    var type: String?
    var company: String?
    var email: String?
    var phone: String?
    var links: String?
    @Attribute(.externalStorage) var photoData: Data?
    @Relationship(deleteRule: .cascade) var submissions: [Submission]?

    init(name: String = "", type: String = "", company: String = "", email: String = "", phone: String = "", links: String = "", photoData: Data? = nil) {
        self.name = name
        self.type = type
        self.company = company
        self.email = email
        self.phone = phone
        self.links = links
        self.photoData = photoData
        self.submissions = []
    }
}

extension Recipient {
    var displayName: String {
        let trimmed = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Unknown" : trimmed
    }

    var searchableText: String {
        let ownFields = [
            name,
            type,
            company,
            email,
            phone,
            links
        ]
        .compactMap { $0 }

        let submissionFields = (submissions ?? [])
            .filter { $0.isArchived != true }
            .map(\.searchableText)

        return (ownFields + submissionFields).joined(separator: "\n")
    }

    func matchesSearch(_ query: String) -> Bool {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return true }
        return searchableText.normalizedForSearch.contains(trimmed.normalizedForSearch)
    }
}

struct RecipientAvatarView: View {
    let photoData: Data?
    let name: String
    var size: CGFloat = 52

    init(photoData: Data?, name: String, size: CGFloat = 52) {
        self.photoData = photoData
        self.name = name
        self.size = size
    }

    init(recipient: Recipient, size: CGFloat = 52) {
        self.init(photoData: recipient.photoData, name: recipient.displayName, size: size)
    }

    private var initials: String {
        let parts = name
            .split(separator: " ")
            .prefix(2)
            .map { String($0.prefix(1)).uppercased() }
        return parts.isEmpty ? "?" : parts.joined()
    }

    #if os(iOS)
    private var platformImage: UIImage? {
        guard let photoData else { return nil }
        return RecipientPhotoThumbnailCache.shared.image(for: photoData, pointSize: size)
    }
    #elseif os(macOS)
    private var platformImage: NSImage? {
        guard let photoData else { return nil }
        return RecipientPhotoThumbnailCache.shared.image(for: photoData, pointSize: size)
    }
    #endif

    var body: some View {
        Group {
            if let platformImage {
                Image(platformImage: platformImage)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [Color.recipientGreen.opacity(0.28), Color.dashboardGold.opacity(0.24)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    Text(initials)
                        .font(.system(size: max(14, size * 0.34), weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.black)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1))
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }
}

private final class RecipientPhotoThumbnailCache {
    static let shared = RecipientPhotoThumbnailCache()

    #if os(iOS)
    private let cache = NSCache<NSString, UIImage>()

    func image(for data: Data, pointSize: CGFloat) -> UIImage? {
        let key = cacheKey(for: data, pointSize: pointSize)
        if let image = cache.object(forKey: key) {
            return image
        }
        guard let cgImage = thumbnailImage(from: data, pointSize: pointSize) else {
            return UIImage(data: data)
        }
        let image = UIImage(cgImage: cgImage)
        cache.setObject(image, forKey: key)
        return image
    }
    #elseif os(macOS)
    private let cache = NSCache<NSString, NSImage>()

    func image(for data: Data, pointSize: CGFloat) -> NSImage? {
        let key = cacheKey(for: data, pointSize: pointSize)
        if let image = cache.object(forKey: key) {
            return image
        }
        guard let cgImage = thumbnailImage(from: data, pointSize: pointSize) else {
            return NSImage(data: data)
        }
        let image = NSImage(cgImage: cgImage, size: NSSize(width: pointSize, height: pointSize))
        cache.setObject(image, forKey: key)
        return image
    }
    #endif

    private func thumbnailImage(from data: Data, pointSize: CGFloat) -> CGImage? {
        guard let imageSource = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let maxPixelSize = max(128, Int(pointSize * 3))
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        return CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options as CFDictionary)
    }

    private func cacheKey(for data: Data, pointSize: CGFloat) -> NSString {
        let prefixHash = sampledHash(data.prefix(128))
        let suffixHash = sampledHash(data.suffix(128))
        return "\(data.count)-\(Int(pointSize * 3))-\(prefixHash)-\(suffixHash)" as NSString
    }

    private func sampledHash<S: Sequence>(_ bytes: S) -> Int where S.Element == UInt8 {
        bytes.reduce(5381) { (($0 << 5) &+ $0) &+ Int($1) }
    }
}

#if os(iOS)
private extension Image {
    init(platformImage: UIImage) {
        self = Image(uiImage: platformImage)
    }
}
#elseif os(macOS)
private extension Image {
    init(platformImage: NSImage) {
        self = Image(nsImage: platformImage)
    }
}
#endif
