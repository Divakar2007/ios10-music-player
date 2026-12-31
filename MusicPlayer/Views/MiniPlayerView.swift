import UIKit

/// The persistent mini-player bar pinned above the bottom edge of the library screen.
/// It shows the current track, a play/pause button and a thin progress bar.
/// Tapping the bar opens the full Now Playing screen; the play button toggles playback.
final class MiniPlayerView: UIView {

    /// Height of the bar, used by the library screen for layout.
    static let height: CGFloat = 64

    /// Called when the user taps anywhere on the bar except the play/pause button.
    var onTap: (() -> Void)?
    /// Called when the user taps the play/pause button.
    var onPlayPause: (() -> Void)?

    // MARK: - Views

    private let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .dark))
    private let progressView = UIProgressView(progressViewStyle: .bar)
    private let artworkView = UIImageView()
    private let titleLabel = UILabel()
    private let artistLabel = UILabel()
    private let playPauseButton = UIButton(type: .custom)
    private let placeholderImage = IconRenderer.artworkPlaceholder(size: 28, color: Theme.tertiaryText)

    // MARK: - State

    private var displayedSong: Song?
    private var lastIsPlaying: Bool?

    // MARK: - Init

    override init(frame: CGRect) {
        super.init(frame: frame)
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setup()
    }

    // MARK: - Setup

    private func setup() {
        clipsToBounds = true
        // The blur effect is translucent; this color shows through while the blur renders.
        backgroundColor = UIColor(white: 0.07, alpha: 0.72)

        blurView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(blurView)

        progressView.translatesAutoresizingMaskIntoConstraints = false
        progressView.trackTintColor = UIColor(white: 1.0, alpha: 0.12)
        progressView.progressTintColor = Theme.accent
        progressView.progress = 0

        artworkView.translatesAutoresizingMaskIntoConstraints = false
        artworkView.contentMode = .scaleAspectFill
        artworkView.clipsToBounds = true
        artworkView.layer.cornerRadius = 7
        artworkView.backgroundColor = Theme.surface
        artworkView.layer.borderWidth = 0.5
        artworkView.layer.borderColor = UIColor(white: 1.0, alpha: 0.10).cgColor

        titleLabel.font = UIFont.systemFont(ofSize: 14, weight: .semibold)
        titleLabel.textColor = Theme.primaryText
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.setContentCompressionResistancePriority(UILayoutPriority(rawValue: 749), for: .vertical)
        titleLabel.setContentHuggingPriority(UILayoutPriority(rawValue: 251), for: .vertical)

        artistLabel.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        artistLabel.textColor = Theme.secondaryText
        artistLabel.lineBreakMode = .byTruncatingTail
        artistLabel.translatesAutoresizingMaskIntoConstraints = false
        artistLabel.setContentCompressionResistancePriority(UILayoutPriority(rawValue: 749), for: .vertical)
        artistLabel.setContentHuggingPriority(UILayoutPriority(rawValue: 251), for: .vertical)

        playPauseButton.translatesAutoresizingMaskIntoConstraints = false
        playPauseButton.tintColor = Theme.primaryText
        playPauseButton.accessibilityLabel = "Play or pause"
        playPauseButton.addTarget(self, action: #selector(handlePlayPauseTap), for: .touchUpInside)

        addSubview(progressView)
        addSubview(artworkView)
        addSubview(titleLabel)
        addSubview(artistLabel)
        addSubview(playPauseButton)

        NSLayoutConstraint.activate([
            blurView.topAnchor.constraint(equalTo: topAnchor),
            blurView.leadingAnchor.constraint(equalTo: leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: trailingAnchor),
            blurView.bottomAnchor.constraint(equalTo: bottomAnchor),

            progressView.topAnchor.constraint(equalTo: topAnchor),
            progressView.leadingAnchor.constraint(equalTo: leadingAnchor),
            progressView.trailingAnchor.constraint(equalTo: trailingAnchor),
            progressView.heightAnchor.constraint(equalToConstant: 3),

            artworkView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            artworkView.centerYAnchor.constraint(equalTo: centerYAnchor, constant: 1.5),
            artworkView.widthAnchor.constraint(equalToConstant: 46),
            artworkView.heightAnchor.constraint(equalToConstant: 46),

            playPauseButton.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            playPauseButton.centerYAnchor.constraint(equalTo: centerYAnchor, constant: 1.5),
            playPauseButton.widthAnchor.constraint(equalToConstant: 44),
            playPauseButton.heightAnchor.constraint(equalToConstant: 44),

            titleLabel.leadingAnchor.constraint(equalTo: artworkView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: playPauseButton.leadingAnchor, constant: -8),
            titleLabel.topAnchor.constraint(equalTo: artworkView.topAnchor, constant: 3),

            artistLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            artistLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            artistLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2),
            artistLabel.bottomAnchor.constraint(lessThanOrEqualTo: artworkView.bottomAnchor, constant: -3)
        ])

        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        tap.delegate = self
        addGestureRecognizer(tap)

        applySong(nil)
        applyPlaybackState(isPlaying: false, hasSong: false)
    }

    // MARK: - Public update

    /// Updates the bar with the current player state. Safe to call often (for example on every progress tick).
    func update(song: Song?, isPlaying: Bool, progress: Float) {
        if displayedSong != song {
            displayedSong = song
            applySong(song)
        }
        applyPlaybackState(isPlaying: isPlaying, hasSong: song != nil)
        let clamped = min(max(progress, 0), 1)
        if progressView.progress != clamped {
            progressView.setProgress(clamped, animated: false)
        }
    }

    // MARK: - Private update helpers

    private func applySong(_ song: Song?) {
        if let song = song {
            titleLabel.text = song.displayTitle
            artistLabel.text = song.displayArtist
            if let artwork = song.artworkImage {
                artworkView.image = artwork
                artworkView.contentMode = .scaleAspectFill
            } else {
                artworkView.image = placeholderImage
                artworkView.contentMode = .center
            }
        } else {
            titleLabel.text = "No music playing"
            artistLabel.text = "Add songs to your library"
            artworkView.image = placeholderImage
            artworkView.contentMode = .center
        }
    }

    private func applyPlaybackState(isPlaying: Bool, hasSong: Bool) {
        playPauseButton.isEnabled = hasSong
        playPauseButton.tintColor = hasSong ? Theme.primaryText : Theme.tertiaryText
        if lastIsPlaying != isPlaying {
            lastIsPlaying = isPlaying
            let icon = isPlaying ? IconRenderer.pause(size: 22) : IconRenderer.play(size: 22)
            playPauseButton.setImage(icon, for: .normal)
        }
    }

    // MARK: - Actions

    @objc private func handleTap() {
        onTap?()
    }

    @objc private func handlePlayPauseTap() {
        onPlayPause?()
    }
}

// MARK: - UIGestureRecognizerDelegate

extension MiniPlayerView: UIGestureRecognizerDelegate {

    /// Lets the play/pause button handle its own taps so they do not open the full player.
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard let touchedView = touch.view else { return true }
        if touchedView === playPauseButton || touchedView.isDescendant(of: playPauseButton) {
            return false
        }
        return true
    }
}
