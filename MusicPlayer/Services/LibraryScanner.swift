import Foundation
import AVFoundation

/// Scans the app's Documents directory for audio files and reads their embedded metadata
/// (title, artist, album, duration, artwork) with AVAsset.
final class LibraryScanner {

    // MARK: - Shared instance

    static let shared = LibraryScanner()

    /// File extensions the library accepts. Matching is case-insensitive.
    static let supportedExtensions: Set<String> = ["mp3", "m4a", "wav", "flac"]

    private let fileManager = FileManager.default
    private let scanQueue = DispatchQueue(label: "com.example.musicplayer.library-scanner", qos: .userInitiated)

    private init() {}

    // MARK: - Public API

    /// The directory that File Sharing exposes to iTunes/Finder and to the Files app.
    var documentsURL: URL {
        return fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
    }

    /// Scans Documents on a background queue. `completion` is always called on the main queue
    /// with the songs sorted by title.
    func scan(completion: @escaping ([Song]) -> Void) {
        scanQueue.async {
            let songs = self.scanSynchronously()
            DispatchQueue.main.async {
                completion(songs)
            }
        }
    }

    // MARK: - Private

    private func scanSynchronously() -> [Song] {
        let urls = audioFileURLs()
        var songs: [Song] = []
        songs.reserveCapacity(urls.count)
        for url in urls {
            songs.append(makeSong(for: url))
        }
        songs.sort { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        return songs
    }

    private func audioFileURLs() -> [URL] {
        let root = documentsURL
        guard let enumerator = fileManager.enumerator(at: root,
                                                      includingPropertiesForKeys: [.isRegularFileKey],
                                                      options: [.skipsHiddenFiles]) else {
            return []
        }
        var urls: [URL] = []
        while let item = enumerator.nextObject() as? URL {
            guard LibraryScanner.supportedExtensions.contains(item.pathExtension.lowercased()) else { continue }
            let values = try? item.resourceValues(forKeys: [.isRegularFileKey])
            if let isRegularFile = values?.isRegularFile, !isRegularFile { continue }
            urls.append(item)
        }
        return urls
    }

    private func makeSong(for url: URL) -> Song {
        let asset = AVURLAsset(url: url)
        let keys = ["commonMetadata", "duration"]
        let semaphore = DispatchSemaphore(value: 0)
        var allKeysLoaded = false

        asset.loadValuesAsynchronously(forKeys: keys) {
            var loaded = true
            for key in keys {
                var error: NSError?
                if asset.statusOfValue(forKey: key, error: &error) != .loaded {
                    loaded = false
                    break
                }
            }
            allKeysLoaded = loaded
            semaphore.signal()
        }
        // This method runs on `scanQueue`, so waiting here never blocks the main thread.
        semaphore.wait()

        var title: String?
        var artist: String?
        var album: String?
        var artworkData: Data?
        var duration: TimeInterval = 0

        if allKeysLoaded {
            let seconds = CMTimeGetSeconds(asset.duration)
            if seconds.isFinite && seconds > 0 {
                duration = seconds
            }
            for item in asset.commonMetadata {
                // Compare raw common-key values so this works on every iOS 10 SDK build.
                guard let commonKey = item.commonKey?.rawValue else { continue }
                switch commonKey {
                case "title":
                    title = item.stringValue
                case "artist":
                    artist = item.stringValue
                case "albumName":
                    album = item.stringValue
                case "artwork":
                    artworkData = item.dataValue
                default:
                    break
                }
            }
        }

        // Even when tags cannot be read (for example FLAC on iOS 10) the file is still listed,
        // with clean fallback values, so the user can see it in the library.
        return Song(url: url,
                   title: title,
                   artist: artist,
                   album: album,
                   duration: duration,
                   artworkData: artworkData)
    }
}
