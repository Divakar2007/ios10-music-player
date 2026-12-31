import UIKit

/// The full Now Playing sheet, presented modally from the mini-player or from a library row.
/// It shows large artwork, track info, a seek slider with timestamps, transport controls,
/// and shuffle / repeat buttons.
final class NowPlayingViewController: UIViewController {

    // MARK: - Dependencies

    private let player = AudioPlayerManager.shared

    // MARK: - Views

    private let gradientLayer = CAGradientLayer()
    private let dismissButton = UIButton(type: .custom)
    private let headerLabel = UILabel()
    private let artworkContainer = UIView()
    private let artworkView = UIImageView()
    private let titleLabel = UILabel()
    private let artistLabel = UILabel()
    private let slider = UISlider()
    private let elapsedLabel = UILabel()
    private let remainingLabel = UILabel()
    private let controlsStack = UIStackView()
    private let shuffleButton = UIButton(type: .custom)
    private let previousButton = UIButton(type: .custom)
    private let playPauseButton = UIButton(type: .custom)
    private let nextButton = UIButton(type: .custom)
    private let repeatButton = UIButton(type: .custom)

    // MARK: - Icons (drawn in code, template images)

    private let playIcon = IconRenderer.play(size: 30)
    private let pauseIcon = IconRenderer.pause(size: 30)
    private let shuffleIcon = IconRenderer.shuffle(size: 24)
    private let repeatAllIcon = IconRenderer.repeatAll(size: 24)
    private let repeatOneIcon = IconRenderer.repeatOne(size: 24)

    // MARK: - State

    private var displayedSong: Song?
    private var lastIsPlaying: Bool?
    private var isScrubbing = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        configureBackground()
        configureHeader()
        configureArtwork()
        configureTrackLabels()
        configureSlider()
        configureControls()
        layoutViews()
        observePlayer()
        refreshSong(force: true)
        updatePlaybackState()
        updateModeButtons()
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        gradientLayer.frame = view.bounds
        let cornerRadius = artworkView.layer.cornerRadius
        artworkContainer.layer.shadowPath = UIBezierPath(roundedRect: artworkContainer.bounds, cornerRadius: cornerRadius).cgPath
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func configureBackground() {
        view.backgroundColor = Theme.background
        gradientLayer.colors = [
            UIColor(red: 0.17, green: 0.10, blue: 0.14, alpha: 1.0).cgColor,
            Theme.background.cgColor
        ]
        gradientLayer.locations = [0.0, 0.62]
        gradientLayer.startPoint = CGPoint(x: 0.5, y: 0.0)
        gradientLayer.endPoint = CGPoint(x: 0.5, y: 1.0)
        view.layer.insertSublayer(gradientLayer, at: 0)
    }

    private func configureHeader() {
        dismissButton.translatesAutoresizingMaskIntoConstraints = false
        dismissButton.setImage(IconRenderer.chevronDown(size: 22), for: .normal)
        dismissButton.tintColor = Theme.primaryText
        dismissButton.accessibilityLabel = "Close player"
        dismissButton.addTarget(self, action: #selector(handleDismiss), for: .touchUpInside)

        headerLabel.text = "NOW PLAYING"
        headerLabel.font = UIFont.systemFont(ofSize: 11, weight: .bold)
        headerLabel.textColor = Theme.secondaryText
        headerLabel.textAlignment = .center
        headerLabel.translatesAutoresizingMaskIntoConstraints = false

        let swipe = UISwipeGestureRecognizer(target: self, action: #selector(handleDismiss))
        swipe.direction = .down
        view.addGestureRecognizer(swipe)
    }

    private func configureArtwork() {
        artworkContainer.translatesAutoresizingMaskIntoConstraints = false
        artworkContainer.layer.shadowColor = UIColor.black.cgColor
        artworkContainer.layer.shadowOpacity = 0.6
        artworkContainer.layer.shadowRadius = 20
        artworkContainer.layer.shadowOffset = CGSize(width: 0, height: 14)

        artworkView.translatesAutoresizingMaskIntoConstraints = false
        artworkView.contentMode = .scaleAspectFill
        artworkView.clipsToBounds = true
        artworkView.layer.cornerRadius = 12
        artworkView.backgroundColor = Theme.surface

        artworkContainer.addSubview(artworkView)
    }

    private func configureTrackLabels() {
        titleLabel.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        titleLabel.textColor = Theme.primaryText
        titleLabel.textAlignment = .center
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.7
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        artistLabel.font = UIFont.systemFont(ofSize: 16, weight: .regular)
        artistLabel.textColor = Theme.secondaryText
        artistLabel.textAlignment = .center
        artistLabel.lineBreakMode = .byTruncatingTail
        artistLabel.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configureSlider() {
        slider.translatesAutoresizingMaskIntoConstraints = false
        slider.minimumValue = 0
        slider.maximumValue = 1
        slider.value = 0
        slider.minimumTrackTintColor = Theme.accent
        slider.maximumTrackTintColor = UIColor(white: 1.0, alpha: 0.18)
        slider.thumbTintColor = .white
        slider.addTarget(self, action: #selector(sliderTouchDown), for: .touchDown)
        slider.addTarget(self, action: #selector(sliderValueChanged), for: .valueChanged)
        slider.addTarget(self, action: #selector(sliderTouchEnded), for: [.touchUpInside, .touchUpOutside, .touchCancel])

        let timeFont = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)

        elapsedLabel.font = timeFont
        elapsedLabel.textColor = Theme.secondaryText
        elapsedLabel.text = "0:00"
        elapsedLabel.translatesAutoresizingMaskIntoConstraints = false

        remainingLabel.font = timeFont
        remainingLabel.textColor = Theme.secondaryText
        remainingLabel.text = "-0:00"
        remainingLabel.textAlignment = .right
        remainingLabel.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configureControls() {
        configureButton(shuffleButton, image: shuffleIcon, size: 40, accessibilityLabel: "Shuffle")
        configureButton(previousButton, image: IconRenderer.previous(size: 30), size: 48, accessibilityLabel: "Previous track")
        configureButton(nextButton, image: IconRenderer.next(size: 30), size: 48, accessibilityLabel: "Next track")
        configureButton(repeatButton, image: repeatAllIcon, size: 40, accessibilityLabel: "Repeat")

        playPauseButton.translatesAutoresizingMaskIntoConstraints = false
        playPauseButton.setImage(playIcon, for: .normal)
        playPauseButton.tintColor = .white
        playPauseButton.backgroundColor = Theme.accent
        playPauseButton.layer.cornerRadius = 34
        playPauseButton.accessibilityLabel = "Play or pause"
        playPauseButton.widthAnchor.constraint(equalToConstant: 68).isActive = true
        playPauseButton.heightAnchor.constraint(equalToConstant: 68).isActive = true

        shuffleButton.addTarget(self, action: #selector(handleShuffle), for: .touchUpInside)
        previousButton.addTarget(self, action: #selector(handlePrevious), for: .touchUpInside)
        playPauseButton.addTarget(self, action: #selector(handlePlayPause), for: .touchUpInside)
        nextButton.addTarget(self, action: #selector(handleNext), for: .touchUpInside)
        repeatButton.addTarget(self, action: #selector(handleRepeat), for: .touchUpInside)

        controlsStack.axis = .horizontal
        controlsStack.alignment = .center
        controlsStack.distribution = .equalSpacing
        controlsStack.translatesAutoresizingMaskIntoConstraints = false
        let buttons: [UIButton] = [shuffleButton, previousButton, playPauseButton, nextButton, repeatButton]
        for button in buttons {
            controlsStack.addArrangedSubview(button)
        }
    }

    private func configureButton(_ button: UIButton, image: UIImage, size: CGFloat, accessibilityLabel: String) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setImage(image, for: .normal)
        button.tintColor = Theme.primaryText
        button.accessibilityLabel = accessibilityLabel
        button.widthAnchor.constraint(equalToConstant: size).isActive = true
        button.heightAnchor.constraint(equalToConstant: size).isActive = true
    }

    private func layoutViews() {
        view.addSubview(dismissButton)
        view.addSubview(headerLabel)
        view.addSubview(artworkContainer)
        view.addSubview(titleLabel)
        view.addSubview(artistLabel)
        view.addSubview(slider)
        view.addSubview(elapsedLabel)
        view.addSubview(remainingLabel)
        view.addSubview(controlsStack)

        let artworkAspect = artworkContainer.widthAnchor.constraint(equalTo: artworkContainer.heightAnchor)
        artworkAspect.priority = UILayoutPriority(rawValue: 999)

        NSLayoutConstraint.activate([
            dismissButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 6),
            dismissButton.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor, constant: 2),
            dismissButton.widthAnchor.constraint(equalToConstant: 44),
            dismissButton.heightAnchor.constraint(equalToConstant: 44),

            headerLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            headerLabel.centerYAnchor.constraint(equalTo: dismissButton.centerYAnchor),
            headerLabel.leadingAnchor.constraint(greaterThanOrEqualTo: dismissButton.trailingAnchor, constant: 4),

            artworkContainer.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            artworkContainer.topAnchor.constraint(equalTo: dismissButton.bottomAnchor, constant: 8),
            artworkContainer.widthAnchor.constraint(equalTo: view.widthAnchor, constant: -64),
            artworkAspect,
            artworkContainer.bottomAnchor.constraint(lessThanOrEqualTo: titleLabel.topAnchor, constant: -16),

            artworkView.topAnchor.constraint(equalTo: artworkContainer.topAnchor),
            artworkView.leadingAnchor.constraint(equalTo: artworkContainer.leadingAnchor),
            artworkView.trailingAnchor.constraint(equalTo: artworkContainer.trailingAnchor),
            artworkView.bottomAnchor.constraint(equalTo: artworkContainer.bottomAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            titleLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            titleLabel.topAnchor.constraint(equalTo: artworkContainer.bottomAnchor, constant: 16),

            artistLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            artistLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            artistLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),

            slider.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            slider.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            slider.topAnchor.constraint(equalTo: artistLabel.bottomAnchor, constant: 14),

            elapsedLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 28),
            elapsedLabel.topAnchor.constraint(equalTo: slider.bottomAnchor, constant: 2),

            remainingLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            remainingLabel.topAnchor.constraint(equalTo: elapsedLabel.topAnchor),

            controlsStack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            controlsStack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -18),
            controlsStack.topAnchor.constraint(equalTo: elapsedLabel.bottomAnchor, constant: 16),
            controlsStack.heightAnchor.constraint(equalToConstant: 68),
            controlsStack.bottomAnchor.constraint(lessThanOrEqualTo: bottomLayoutGuide.topAnchor, constant: -10)
        ])
    }

    private func observePlayer() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(handleTrackDidChange), name: .playerTrackDidChange, object: nil)
        center.addObserver(self, selector: #selector(handleStateDidChange), name: .playerStateDidChange, object: nil)
        center.addObserver(self, selector: #selector(handleProgressDidChange), name: .playerProgressDidChange, object: nil)
        center.addObserver(self, selector: #selector(handleModeDidChange), name: .playerModeDidChange, object: nil)
        center.addObserver(self, selector: #selector(handlePlaybackFailed(_:)), name: .playerPlaybackFailed, object: nil)
    }

    // MARK: - Player notifications

    @objc private func handleTrackDidChange() {
        refreshSong(force: true)
        updatePlaybackState()
        updateProgress()
    }

    @objc private func handleStateDidChange() {
        updatePlaybackState()
        updateProgress()
    }

    @objc private func handleProgressDidChange() {
        updatePlaybackState()
        updateProgress()
    }

    @objc private func handleModeDidChange() {
        updateModeButtons()
    }

    @objc private func handlePlaybackFailed(_ notification: Notification) {
        guard let song = notification.object as? Song, presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Cannot Play",
                                      message: "“\(song.displayTitle)” could not be played. The format may not be supported on this device.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
        present(alert, animated: true, completion: nil)
    }

    // MARK: - Refresh

    private func refreshSong(force: Bool) {
        let song = player.currentSong
        if !force && song == displayedSong {
            return
        }
        displayedSong = song
        applySong(song)
    }

    private func applySong(_ song: Song?) {
        if let song = song {
            titleLabel.text = song.displayTitle
            artistLabel.text = song.displayArtist
            if let artwork = song.artworkImage {
                artworkView.image = artwork
                artworkView.contentMode = .scaleAspectFill
            } else {
                artworkView.image = IconRenderer.artworkPlaceholder(size: 92, color: Theme.tertiaryText)
                artworkView.contentMode = .center
            }
        } else {
            titleLabel.text = "Nothing Playing"
            artistLabel.text = "Pick a song from your library"
            artworkView.image = IconRenderer.artworkPlaceholder(size: 92, color: Theme.tertiaryText)
            artworkView.contentMode = .center
        }
        artworkView.backgroundColor = Theme.surface
        updateProgress()
    }

    private func updatePlaybackState() {
        let hasSong = player.currentSong != nil
        let playing = player.isPlaying

        if lastIsPlaying != playing {
            lastIsPlaying = playing
            playPauseButton.setImage(playing ? pauseIcon : playIcon, for: .normal)
        }
        playPauseButton.isEnabled = hasSong
        playPauseButton.alpha = hasSong ? 1.0 : 0.45
        previousButton.isEnabled = hasSong
        previousButton.alpha = hasSong ? 1.0 : 0.45

        let canNext = hasSong && player.canGoNext
        nextButton.isEnabled = canNext
        nextButton.alpha = canNext ? 1.0 : 0.45
    }

    private func updateModeButtons() {
        shuffleButton.tintColor = player.isShuffleEnabled ? Theme.accent : Theme.inactiveControl
        switch player.repeatMode {
        case .off:
            repeatButton.setImage(repeatAllIcon, for: .normal)
            repeatButton.tintColor = Theme.inactiveControl
        case .all:
            repeatButton.setImage(repeatAllIcon, for: .normal)
            repeatButton.tintColor = Theme.accent
        case .one:
            repeatButton.setImage(repeatOneIcon, for: .normal)
            repeatButton.tintColor = Theme.accent
        }
    }

    private func updateProgress() {
        guard player.currentSong != nil else {
            slider.value = 0
            elapsedLabel.text = "0:00"
            remainingLabel.text = "-0:00"
            return
        }
        let total = max(player.duration, 0.001)
        let current = min(max(player.currentTime, 0), total)
        if slider.maximumValue != Float(total) {
            slider.maximumValue = Float(total)
        }
        if !isScrubbing {
            slider.value = Float(current)
        }
        let shown = isScrubbing ? TimeInterval(slider.value) : current
        elapsedLabel.text = Song.format(shown)
        remainingLabel.text = "-" + Song.format(max(total - shown, 0))
    }

    // MARK: - Actions

    @objc private func handleDismiss() {
        dismiss(animated: true, completion: nil)
    }

    @objc private func handlePlayPause() {
        player.togglePlayPause()
    }

    @objc private func handleNext() {
        player.next()
    }

    @objc private func handlePrevious() {
        player.previous()
    }

    @objc private func handleShuffle() {
        _ = player.toggleShuffle()
        updateModeButtons()
    }

    @objc private func handleRepeat() {
        _ = player.cycleRepeatMode()
        updateModeButtons()
    }

    @objc private func sliderTouchDown() {
        isScrubbing = true
    }

    @objc private func sliderValueChanged() {
        guard player.currentSong != nil else { return }
        let total = max(player.duration, 0.001)
        let value = TimeInterval(slider.value)
        elapsedLabel.text = Song.format(value)
        remainingLabel.text = "-" + Song.format(max(total - value, 0))
    }

    @objc private func sliderTouchEnded() {
        guard isScrubbing else { return }
        isScrubbing = false
        player.seek(to: TimeInterval(slider.value))
        updateProgress()
    }
}
