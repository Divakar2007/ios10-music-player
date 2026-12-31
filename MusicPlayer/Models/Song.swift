import UIKit

/// A single audio track found in the app's Documents directory.
/// v2 features (playlists, lyrics, equalizer presets) can attach data to a Song without
/// changing the scanner or the player.
final class Song {

    // MARK: - Stored properties

    /// Location of the audio file on disk.
    let url: URL
    /// Track title. Falls back to the file name when the file has no title tag.
    let title: String
    /// Track artist. Falls back to "Unknown Artist".
    let artist: String
    /// Album name. Falls back to "Unknown Album".
    let album: String
    /// Duration in seconds. Zero when the file could not be read.
    let duration: TimeInterval
    /// Raw embedded artwork bytes, if the file has any.
    let artworkData: Data?

    // MARK: - Lazy artwork cache

    private var cachedArtwork: UIImage?
    private var didLoadArtwork = false

    // MARK: - Init

    init(url: URL, title: String?, artist: String?, album: String?, duration: TimeInterval, artworkData: Data?) {
        self.url = url
        self.title = Song.cleaned(title) ?? Song.fallbackTitle(for: url)
        self.artist = Song.cleaned(artist) ?? "Unknown Artist"
        self.album = Song.cleaned(album) ?? "Unknown Album"
        self.duration = (duration.isFinite && duration > 0) ? duration : 0
        self.artworkData = artworkData
    }

    // MARK: - Display helpers

    var displayTitle: String {
        return title
    }

    var displayArtist: String {
        return artist
    }

    var displayAlbum: String {
        return album
    }

    /// Decoded album artwork. Decoding happens once, on first use.
    var artworkImage: UIImage? {
        if !didLoadArtwork {
            didLoadArtwork = true
            if let data = artworkData {
                cachedArtwork = UIImage(data: data)
            }
        }
        return cachedArtwork
    }

    var formattedDuration: String {
        return Song.format(duration)
    }

    /// Lowercased text used by the local search filter.
    var searchText: String {
        return "\(title) \(artist) \(album)".lowercased()
    }

    // MARK: - Formatting

    /// Formats seconds as "m:ss", or "h:mm:ss" for tracks of one hour or more.
    static func format(_ time: TimeInterval) -> String {
        guard time.isFinite && time > 0 else { return "0:00" }
        let totalSeconds = Int(time.rounded())
        if totalSeconds >= 3600 {
            let hours = totalSeconds / 3600
            let minutes = (totalSeconds % 3600) / 60
            let seconds = totalSeconds % 60
            return String(format: "%ld:%02ld:%02ld", hours, minutes, seconds)
        }
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%ld:%02ld", minutes, seconds)
    }

    // MARK: - Private helpers

    private static func cleaned(_ value: String?) -> String? {
        guard let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private static func fallbackTitle(for url: URL) -> String {
        let base = url.deletingPathExtension().lastPathComponent
        return base.isEmpty ? "Untitled Track" : base
    }
}

extension Song: Equatable {
    static func == (lhs: Song, rhs: Song) -> Bool {
        return lhs.url.standardizedFileURL == rhs.url.standardizedFileURL
    }
}
