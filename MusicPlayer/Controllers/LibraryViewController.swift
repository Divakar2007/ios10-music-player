import UIKit

/// The library screen: a search bar, a dark table of songs from the Documents directory,
/// pull-to-refresh, and the floating mini-player pinned above the bottom edge.
final class LibraryViewController: UIViewController {

    // MARK: - Dependencies

    private let player = AudioPlayerManager.shared
    private let scanner = LibraryScanner.shared

    // MARK: - Views

    private let searchBar = UISearchBar()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private let refreshControl = UIRefreshControl()
    private let miniPlayer = MiniPlayerView()
    private let activityIndicator = UIActivityIndicatorView(activityIndicatorStyle: .white)

    private let emptyStateView = UIView()
    private let emptyIconView = UIImageView()
    private let emptyTitleLabel = UILabel()
    private let emptyDetailLabel = UILabel()

    // MARK: - Data

    private var allSongs: [Song] = []
    private var filteredSongs: [Song] = []
    private var searchText: String = ""
    private var isScanning = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Library"
        view.backgroundColor = Theme.background
        configureSearchBar()
        configureTable()
        configureMiniPlayer()
        configureEmptyState()
        layoutViews()
        observePlayer()
        refreshMiniPlayer()
        reloadLibrary(showActivityIndicator: true, fromRefreshControl: false)
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        return .lightContent
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Setup

    private func configureSearchBar() {
        searchBar.delegate = self
        searchBar.placeholder = "Search songs, artists, albums"
        searchBar.searchBarStyle = .minimal
        searchBar.barStyle = .black
        searchBar.barTintColor = Theme.barBackground
        searchBar.backgroundColor = Theme.barBackground
        searchBar.tintColor = Theme.accent
        searchBar.keyboardAppearance = .dark
        searchBar.autocapitalizationType = .none
        searchBar.autocorrectionType = .no
        searchBar.translatesAutoresizingMaskIntoConstraints = false
    }

    private func configureTable() {
        tableView.backgroundColor = Theme.background
        tableView.separatorColor = Theme.separator
        tableView.separatorInset = UIEdgeInsets(top: 0, left: 76, bottom: 0, right: 0)
        tableView.rowHeight = SongCell.rowHeight
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(SongCell.self, forCellReuseIdentifier: SongCell.reuseIdentifier)
        tableView.alwaysBounceVertical = true
        tableView.keyboardDismissMode = .onDrag
        tableView.indicatorStyle = .white
        tableView.tableFooterView = UIView(frame: .zero)
        tableView.translatesAutoresizingMaskIntoConstraints = false

        refreshControl.tintColor = .white
        refreshControl.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        tableView.refreshControl = refreshControl

        activityIndicator.hidesWhenStopped = true
    }

    private func configureMiniPlayer() {
        miniPlayer.translatesAutoresizingMaskIntoConstraints = false
        miniPlayer.onTap = { [weak self] in
            self?.presentNowPlaying()
        }
        miniPlayer.onPlayPause = { [weak self] in
            self?.player.togglePlayPause()
        }
    }

    private func configureEmptyState() {
        emptyStateView.backgroundColor = .clear

        emptyIconView.image = IconRenderer.artworkPlaceholder(size: 56, color: Theme.tertiaryText)
        emptyIconView.contentMode = .center
        emptyIconView.translatesAutoresizingMaskIntoConstraints = false

        emptyTitleLabel.font = UIFont.systemFont(ofSize: 17, weight: .semibold)
        emptyTitleLabel.textColor = Theme.primaryText
        emptyTitleLabel.textAlignment = .center
        emptyTitleLabel.translatesAutoresizingMaskIntoConstraints = false

        emptyDetailLabel.font = UIFont.systemFont(ofSize: 13, weight: .regular)
        emptyDetailLabel.textColor = Theme.secondaryText
        emptyDetailLabel.textAlignment = .center
        emptyDetailLabel.numberOfLines = 0
        emptyDetailLabel.translatesAutoresizingMaskIntoConstraints = false

        emptyStateView.addSubview(emptyIconView)
        emptyStateView.addSubview(emptyTitleLabel)
        emptyStateView.addSubview(emptyDetailLabel)

        NSLayoutConstraint.activate([
            emptyIconView.centerXAnchor.constraint(equalTo: emptyStateView.centerXAnchor),
            emptyIconView.centerYAnchor.constraint(equalTo: emptyStateView.centerYAnchor, constant: -96),
            emptyIconView.widthAnchor.constraint(equalToConstant: 56),
            emptyIconView.heightAnchor.constraint(equalToConstant: 56),

            emptyTitleLabel.topAnchor.constraint(equalTo: emptyIconView.bottomAnchor, constant: 14),
            emptyTitleLabel.leadingAnchor.constraint(equalTo: emptyStateView.leadingAnchor, constant: 32),
            emptyTitleLabel.trailingAnchor.constraint(equalTo: emptyStateView.trailingAnchor, constant: -32),

            emptyDetailLabel.topAnchor.constraint(equalTo: emptyTitleLabel.bottomAnchor, constant: 8),
            emptyDetailLabel.leadingAnchor.constraint(equalTo: emptyStateView.leadingAnchor, constant: 36),
            emptyDetailLabel.trailingAnchor.constraint(equalTo: emptyStateView.trailingAnchor, constant: -36)
        ])
    }

    private func layoutViews() {
        view.addSubview(searchBar)
        view.addSubview(tableView)
        view.addSubview(miniPlayer)

        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(equalTo: topLayoutGuide.bottomAnchor),
            searchBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            searchBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            tableView.topAnchor.constraint(equalTo: searchBar.bottomAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: miniPlayer.topAnchor),

            miniPlayer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            miniPlayer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            miniPlayer.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            miniPlayer.heightAnchor.constraint(equalToConstant: MiniPlayerView.height)
        ])
    }

    private func observePlayer() {
        let center = NotificationCenter.default
        center.addObserver(self, selector: #selector(handleTrackDidChange), name: .playerTrackDidChange, object: nil)
        center.addObserver(self, selector: #selector(handleStateDidChange), name: .playerStateDidChange, object: nil)
        center.addObserver(self, selector: #selector(handleProgressDidChange), name: .playerProgressDidChange, object: nil)
        center.addObserver(self, selector: #selector(handlePlaybackFailed(_:)), name: .playerPlaybackFailed, object: nil)
    }

    // MARK: - Library scanning

    @objc private func handleRefresh() {
        reloadLibrary(showActivityIndicator: false, fromRefreshControl: true)
    }

    private func reloadLibrary(showActivityIndicator: Bool, fromRefreshControl: Bool) {
        guard !isScanning else {
            if fromRefreshControl {
                refreshControl.endRefreshing()
            }
            return
        }
        isScanning = true
        if showActivityIndicator {
            navigationItem.rightBarButtonItem = UIBarButtonItem(customView: activityIndicator)
            activityIndicator.startAnimating()
        }
        scanner.scan { [weak self] songs in
            // Swift 4.0 does not allow rebinding `self`; use a renamed strong reference.
            guard let strongSelf = self else { return }
            strongSelf.isScanning = false
            strongSelf.activityIndicator.stopAnimating()
            strongSelf.navigationItem.rightBarButtonItem = nil
            strongSelf.refreshControl.endRefreshing()
            strongSelf.allSongs = songs
            strongSelf.applyFilter()
            strongSelf.refreshMiniPlayer()
        }
    }

    // MARK: - Filtering

    private func applyFilter() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if query.isEmpty {
            filteredSongs = allSongs
        } else {
            filteredSongs = allSongs.filter { $0.searchText.contains(query) }
        }
        updateEmptyState()
        tableView.reloadData()
    }

    private func updateEmptyState() {
        if filteredSongs.isEmpty {
            if allSongs.isEmpty {
                emptyTitleLabel.text = "Your library is empty"
                emptyDetailLabel.text = "Add .mp3, .m4a, .wav or .flac files to Music Player with iTunes File Sharing or the Files app. Then pull down to refresh."
            } else {
                emptyTitleLabel.text = "No results"
                emptyDetailLabel.text = "No songs match “\(searchText)”. Try a different title, artist or album."
            }
            tableView.backgroundView = emptyStateView
        } else {
            tableView.backgroundView = nil
        }
    }

    // MARK: - Player updates

    private func refreshMiniPlayer() {
        miniPlayer.update(song: player.currentSong, isPlaying: player.isPlaying, progress: player.progress)
    }

    /// Re-configures the visible rows without reloading the table, so the highlight
    /// follows the current track without interrupting scrolling or selection.
    private func updateVisibleCells() {
        for indexPath in tableView.indexPathsForVisibleRows ?? [] {
            guard indexPath.row < filteredSongs.count,
                  let cell = tableView.cellForRow(at: indexPath) as? SongCell else { continue }
            let song = filteredSongs[indexPath.row]
            cell.configure(with: song, isCurrent: song == player.currentSong, isPlaying: player.isPlaying)
        }
    }

    @objc private func handleTrackDidChange() {
        refreshMiniPlayer()
        updateVisibleCells()
    }

    @objc private func handleStateDidChange() {
        refreshMiniPlayer()
        updateVisibleCells()
    }

    @objc private func handleProgressDidChange() {
        refreshMiniPlayer()
    }

    @objc private func handlePlaybackFailed(_ notification: Notification) {
        guard let song = notification.object as? Song, presentedViewController == nil else { return }
        presentPlaybackError(for: song)
    }

    private func presentPlaybackError(for song: Song) {
        let alert = UIAlertController(title: "Cannot Play",
                                      message: "“\(song.displayTitle)” could not be played. The format may not be supported on this device.",
                                      preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default, handler: nil))
        present(alert, animated: true, completion: nil)
    }

    // MARK: - Navigation

    private func presentNowPlaying() {
        guard presentedViewController == nil else { return }
        searchBar.resignFirstResponder()
        let nowPlaying = NowPlayingViewController()
        nowPlaying.modalPresentationStyle = .fullScreen
        nowPlaying.modalTransitionStyle = .coverVertical
        present(nowPlaying, animated: true, completion: nil)
    }
}

// MARK: - UITableViewDataSource

extension LibraryViewController: UITableViewDataSource {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return filteredSongs.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: SongCell.reuseIdentifier, for: indexPath) as! SongCell
        let song = filteredSongs[indexPath.row]
        cell.configure(with: song, isCurrent: song == player.currentSong, isPlaying: player.isPlaying)
        return cell
    }
}

// MARK: - UITableViewDelegate

extension LibraryViewController: UITableViewDelegate {

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        searchBar.resignFirstResponder()
        let songs = filteredSongs
        guard indexPath.row < songs.count else { return }
        player.play(songs, startingAt: indexPath.row)
        if player.isPlaying {
            presentNowPlaying()
        }
    }
}

// MARK: - UISearchBarDelegate

extension LibraryViewController: UISearchBarDelegate {

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        self.searchText = searchText
        applyFilter()
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = ""
        searchText = ""
        searchBar.resignFirstResponder()
        applyFilter()
    }
}
