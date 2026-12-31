import UIKit

/// A single row in the library table: artwork thumbnail, title, artist and duration.
final class SongCell: UITableViewCell {

    static let reuseIdentifier = "SongCell"
    static let rowHeight: CGFloat = 64

    // MARK: - Views

    private let artworkView = UIImageView()
    private let titleLabel = UILabel()
    private let artistLabel = UILabel()
    private let durationLabel = UILabel()
    private let placeholderImage = IconRenderer.artworkPlaceholder(size: 26, color: Theme.tertiaryText)

    // MARK: - Init

    override init(style: UITableViewCellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setup()
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
        setup()
    }

    // MARK: - Setup

    private func setup() {
        backgroundColor = .clear
        contentView.backgroundColor = Theme.background

        let selectedBackground = UIView()
        selectedBackground.backgroundColor = Theme.surface
        selectedBackgroundView = selectedBackground

        artworkView.translatesAutoresizingMaskIntoConstraints = false
        artworkView.contentMode = .scaleAspectFill
        artworkView.clipsToBounds = true
        artworkView.layer.cornerRadius = 6
        artworkView.backgroundColor = Theme.surface

        titleLabel.font = UIFont.systemFont(ofSize: 15, weight: .semibold)
        titleLabel.textColor = Theme.primaryText
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        artistLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        artistLabel.textColor = Theme.secondaryText
        artistLabel.lineBreakMode = .byTruncatingTail
        artistLabel.translatesAutoresizingMaskIntoConstraints = false

        durationLabel.font = UIFont.monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        durationLabel.textColor = Theme.tertiaryText
        durationLabel.textAlignment = .right
        durationLabel.translatesAutoresizingMaskIntoConstraints = false
        durationLabel.setContentHuggingPriority(UILayoutPriority(rawValue: 751), for: .horizontal)
        durationLabel.setContentCompressionResistancePriority(UILayoutPriority(rawValue: 751), for: .horizontal)

        contentView.addSubview(artworkView)
        contentView.addSubview(titleLabel)
        contentView.addSubview(artistLabel)
        contentView.addSubview(durationLabel)

        NSLayoutConstraint.activate([
            artworkView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            artworkView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            artworkView.widthAnchor.constraint(equalToConstant: 48),
            artworkView.heightAnchor.constraint(equalToConstant: 48),

            titleLabel.leadingAnchor.constraint(equalTo: artworkView.trailingAnchor, constant: 12),
            titleLabel.trailingAnchor.constraint(equalTo: durationLabel.leadingAnchor, constant: -10),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),

            artistLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            artistLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            artistLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 3),

            durationLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -16),
            durationLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            durationLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 34)
        ])
    }

    // MARK: - Configuration

    func configure(with song: Song, isCurrent: Bool, isPlaying: Bool) {
        titleLabel.text = song.displayTitle
        artistLabel.text = song.displayArtist
        durationLabel.text = song.formattedDuration

        if let artwork = song.artworkImage {
            artworkView.image = artwork
            artworkView.contentMode = .scaleAspectFill
        } else {
            artworkView.image = placeholderImage
            artworkView.contentMode = .center
        }

        if isCurrent {
            titleLabel.textColor = Theme.accent
            artworkView.layer.borderWidth = 1.5
            artworkView.layer.borderColor = Theme.accent.cgColor
            artworkView.alpha = isPlaying ? 1.0 : 0.6
        } else {
            titleLabel.textColor = Theme.primaryText
            artworkView.layer.borderWidth = 0
            artworkView.alpha = 1.0
        }
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        artworkView.layer.borderWidth = 0
        artworkView.alpha = 1.0
        titleLabel.textColor = Theme.primaryText
    }
}
