import Foundation
import AVFoundation
import MediaPlayer
import UIKit

extension Notification.Name {
    /// Posted when a new track becomes current. Object is the manager.
    static let playerTrackDidChange = Notification.Name("MusicPlayer.playerTrackDidChange")
    /// Posted when playback starts or pauses. Object is the manager.
    static let playerStateDidChange = Notification.Name("MusicPlayer.playerStateDidChange")
    /// Posted several times per second while playing, and after each seek. Object is the manager.
    static let playerProgressDidChange = Notification.Name("MusicPlayer.playerProgressDidChange")
    /// Posted when shuffle or repeat mode changes. Object is the manager.
    static let playerModeDidChange = Notification.Name("MusicPlayer.playerModeDidChange")
    /// Posted when a file cannot be decoded or played. Object is the Song.
    static let playerPlaybackFailed = Notification.Name("MusicPlayer.playerPlaybackFailed")
}

/// Repeat modes, cycled with `AudioPlayerManager.cycleRepeatMode()`.
enum RepeatMode: Int {
    case off
    case all
    case one
}

/// The playback engine. A singleton that owns the AVAudioPlayer, the audio session,
/// the Lock Screen / Control Center commands and the Now Playing info.
///
/// Observers listen to the notifications declared at the top of this file, so views never
/// need a direct reference to the player.
final class AudioPlayerManager: NSObject {

    // MARK: - Singleton

    static let shared = AudioPlayerManager()

    // MARK: - Public read-only state

    /// Tracks in library order. `playOrder` maps playback position to an index in this array.
    private(set) var queue: [Song] = []
    /// Queue indices in playback order. Equal to 0..<queue.count when shuffle is off.
    private(set) var playOrder: [Int] = []
    /// Position inside `playOrder`.
    private(set) var currentOrderIndex: Int = -1
    private(set) var isPlaying: Bool = false
    private(set) var repeatMode: RepeatMode = .off
    private(set) var isShuffleEnabled: Bool = false

    // MARK: - Private state

    private var player: AVAudioPlayer?
    private var progressTimer: Timer?
    private var interruptionObserver: NSObjectProtocol?
    private var lastNowPlayingUpdate: TimeInterval = 0
    private let nowPlayingInfoCenter = MPNowPlayingInfoCenter.default()
    private let remoteCommandCenter = MPRemoteCommandCenter.shared()

    // Raw names keep interruption handling independent of SDK naming changes.
    private let interruptionNotificationName = Notification.Name("AVAudioSessionInterruptionNotification")
    private let interruptionTypeKey = "AVAudioSessionInterruptionTypeKey"
    private let interruptionOptionKey = "AVAudioSessionInterruptionOptionKey"

    // MARK: - Computed state

    /// The track that is loaded or will be loaded on the next `play()`.
    var currentSong: Song? {
        guard currentOrderIndex >= 0, currentOrderIndex < playOrder.count else { return nil }
        let queueIndex = playOrder[currentOrderIndex]
        guard queueIndex >= 0, queueIndex < queue.count else { return nil }
        return queue[queueIndex]
    }

    var currentTime: TimeInterval {
        return player?.currentTime ?? 0
    }

    var duration: TimeInterval {
        if let player = player, player.duration > 0 {
            return player.duration
        }
        return currentSong?.duration ?? 0
    }

    /// Playback position from 0.0 to 1.0.
    var progress: Float {
        let total = duration
        guard total > 0 else { return 0 }
        return Float(min(max(currentTime / total, 0), 1))
    }

    /// True when `next()` will move to another track.
    var canGoNext: Bool {
        guard currentSong != nil else { return false }
        return currentOrderIndex + 1 < playOrder.count || repeatMode == .all
    }

    // MARK: - Lifecycle

    private override init() {
        super.init()
        configureAudioSession()
        configureRemoteCommands()
        observeInterruptions()
        UIApplication.shared.beginReceivingRemoteControlEvents()
    }

    deinit {
        if let observer = interruptionObserver {
            NotificationCenter.default.removeObserver(observer)
        }
        progressTimer?.invalidate()
    }

    // MARK: - Audio session

    /// Configures the shared audio session for background playback. Safe to call repeatedly.
    func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(AVAudioSessionCategoryPlayback)
            try session.setActive(true)
        } catch {
            print("AudioPlayerManager: could not configure audio session: \(error)")
        }
    }

    private func observeInterruptions() {
        interruptionObserver = NotificationCenter.default.addObserver(forName: interruptionNotificationName,
                                                                      object: nil,
                                                                      queue: .main) { [weak self] notification in
            // Swift 4.0 does not allow rebinding `self`; use a renamed strong reference.
            guard let strongSelf = self, let userInfo = notification.userInfo else { return }
            guard let rawType = userInfo[strongSelf.interruptionTypeKey] as? UInt,
                  let type = AVAudioSessionInterruptionType(rawValue: rawType) else { return }
            switch type {
            case .began:
                if strongSelf.isPlaying {
                    strongSelf.pause()
                }
            case .ended:
                if let rawOptions = userInfo[strongSelf.interruptionOptionKey] as? UInt {
                    let options = AVAudioSessionInterruptionOptions(rawValue: rawOptions)
                    if options.contains(.shouldResume) && strongSelf.currentSong != nil && !strongSelf.isPlaying {
                        strongSelf.play()
                    }
                }
            }
        }
    }

    // MARK: - Queue control

    /// Replaces the queue with `songs` and starts playback at `index` in that array.
    /// The queue is a snapshot: changing the library later does not change the songs in it.
    func play(_ songs: [Song], startingAt index: Int) {
        guard !songs.isEmpty, index >= 0, index < songs.count else { return }
        queue = songs
        if isShuffleEnabled {
            var order = shuffledIndices(Array(0..<songs.count))
            if let pivotPosition = order.index(of: index) {
                order.remove(at: pivotPosition)
                order.insert(index, at: 0)
            }
            playOrder = order
            currentOrderIndex = 0
        } else {
            playOrder = Array(0..<songs.count)
            currentOrderIndex = index
        }
        startCurrentTrack()
    }

    // MARK: - Transport

    @objc func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    /// Starts or resumes playback. If the current file failed to load earlier, it is loaded again.
    func play() {
        guard currentSong != nil else { return }
        guard let player = player else {
            startCurrentTrack()
            return
        }
        configureAudioSession()
        if player.play() {
            isPlaying = true
            startProgressTimer()
            notify(.playerStateDidChange)
            updateNowPlayingInfo()
            updateRemoteCommandStates()
        }
    }

    func pause() {
        guard isPlaying else { return }
        player?.pause()
        isPlaying = false
        stopProgressTimer()
        notify(.playerStateDidChange)
        updateNowPlayingInfo()
        updateRemoteCommandStates()
    }

    /// Moves to the next track in playback order. Does nothing when there is no next track.
    @objc func next() {
        guard currentSong != nil else { return }
        if currentOrderIndex + 1 < playOrder.count {
            currentOrderIndex += 1
            startCurrentTrack()
        } else if repeatMode == .all && !playOrder.isEmpty {
            currentOrderIndex = 0
            startCurrentTrack()
        }
    }

    /// Restarts the current track when it has played for more than 3 seconds,
    /// otherwise moves to the previous track in playback order.
    @objc func previous() {
        guard currentSong != nil else { return }
        if currentTime > 3.0 {
            seek(to: 0)
            return
        }
        if currentOrderIndex > 0 {
            currentOrderIndex -= 1
            startCurrentTrack()
        } else if repeatMode == .all && !playOrder.isEmpty {
            currentOrderIndex = playOrder.count - 1
            startCurrentTrack()
        } else {
            seek(to: 0)
        }
    }

    /// Moves the playback position. Works while playing or paused.
    func seek(to time: TimeInterval) {
        guard let player = player else { return }
        let upperBound = max(player.duration, 0)
        player.currentTime = min(max(time, 0), upperBound)
        lastNowPlayingUpdate = player.currentTime
        notify(.playerProgressDidChange)
        updateNowPlayingInfo()
    }

    // MARK: - Playback modes

    /// Turns shuffle on or off. The current track keeps playing and becomes the first
    /// track of the new playback order.
    @discardableResult
    func toggleShuffle() -> Bool {
        isShuffleEnabled = !isShuffleEnabled
        let currentQueueIndex: Int? = (currentOrderIndex >= 0 && currentOrderIndex < playOrder.count) ? playOrder[currentOrderIndex] : nil

        if !queue.isEmpty {
            if isShuffleEnabled {
                var order = shuffledIndices(Array(0..<queue.count))
                if let current = currentQueueIndex, let position = order.index(of: current) {
                    order.remove(at: position)
                    order.insert(current, at: 0)
                }
                playOrder = order
                currentOrderIndex = currentQueueIndex == nil ? -1 : 0
            } else {
                playOrder = Array(0..<queue.count)
                if let current = currentQueueIndex {
                    currentOrderIndex = current
                }
            }
        }
        notify(.playerModeDidChange)
        updateRemoteCommandStates()
        return isShuffleEnabled
    }

    /// Cycles Off -> Repeat All -> Repeat One -> Off.
    @discardableResult
    func cycleRepeatMode() -> RepeatMode {
        switch repeatMode {
        case .off:
            repeatMode = .all
        case .all:
            repeatMode = .one
        case .one:
            repeatMode = .off
        }
        notify(.playerModeDidChange)
        updateRemoteCommandStates()
        return repeatMode
    }

    // MARK: - Track loading

    private func startCurrentTrack() {
        guard let song = currentSong else {
            stopPlayback(resetTime: true)
            return
        }

        stopProgressTimer()
        player?.stop()
        player = nil
        isPlaying = false
        lastNowPlayingUpdate = -1

        configureAudioSession()

        var failure: Error?
        do {
            let newPlayer = try AVAudioPlayer(contentsOf: song.url)
            newPlayer.delegate = self
            newPlayer.numberOfLoops = 0
            newPlayer.prepareToPlay()
            player = newPlayer
            if newPlayer.play() {
                isPlaying = true
            } else {
                failure = NSError(domain: "MusicPlayer", code: 1, userInfo: [NSLocalizedDescriptionKey: "Playback could not start."])
            }
        } catch {
            failure = error
        }

        if failure != nil {
            player?.stop()
            player = nil
            isPlaying = false
        }

        notify(.playerTrackDidChange)
        notify(.playerStateDidChange)
        notify(.playerProgressDidChange)
        updateNowPlayingInfo()
        updateRemoteCommandStates()

        if isPlaying {
            startProgressTimer()
        } else if failure != nil {
            notify(.playerPlaybackFailed, object: song)
        }
    }

    private func handleTrackFinished() {
        guard currentSong != nil else { return }

        if repeatMode == .one {
            player?.currentTime = 0
            if player?.play() == true {
                isPlaying = true
                lastNowPlayingUpdate = -1
                startProgressTimer()
                notify(.playerProgressDidChange)
                notify(.playerStateDidChange)
                updateNowPlayingInfo()
                updateRemoteCommandStates()
            } else {
                stopPlayback(resetTime: true)
            }
            return
        }

        if currentOrderIndex + 1 < playOrder.count {
            currentOrderIndex += 1
            startCurrentTrack()
        } else if repeatMode == .all && !playOrder.isEmpty {
            currentOrderIndex = 0
            startCurrentTrack()
        } else {
            stopPlayback(resetTime: true)
        }
    }

    private func stopPlayback(resetTime: Bool) {
        stopProgressTimer()
        player?.stop()
        if resetTime {
            player?.currentTime = 0
        }
        isPlaying = false
        notify(.playerStateDidChange)
        notify(.playerProgressDidChange)
        updateNowPlayingInfo()
        updateRemoteCommandStates()
    }

    /// Called on the main queue by the AVAudioPlayer delegate callbacks.
    fileprivate func processPlayerCompletion(_ finishedPlayer: AVAudioPlayer, success: Bool) {
        // Ignore callbacks from a player that was already replaced.
        guard player === finishedPlayer else { return }
        if success {
            handleTrackFinished()
        } else {
            let song = currentSong
            stopPlayback(resetTime: true)
            if let song = song {
                notify(.playerPlaybackFailed, object: song)
            }
        }
    }

    // MARK: - Progress timer

    private func startProgressTimer() {
        stopProgressTimer()
        let timer = Timer(timeInterval: 0.25, repeats: true) { [weak self] _ in
            self?.handleProgressTick()
        }
        // Common modes keep the progress updates running while a table view scrolls.
        RunLoop.main.add(timer, forMode: .commonModes)
        progressTimer = timer
    }

    private func stopProgressTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func handleProgressTick() {
        guard let player = player, player.isPlaying else { return }
        notify(.playerProgressDidChange)
        let current = player.currentTime
        // Refresh the Lock Screen elapsed time about once per second.
        if abs(current - lastNowPlayingUpdate) >= 1.0 {
            lastNowPlayingUpdate = current
            updateNowPlayingInfo()
        }
    }

    // MARK: - Now Playing info

    /// Pushes the current track and position to the Lock Screen and Control Center.
    func updateNowPlayingInfo() {
        guard let song = currentSong else {
            nowPlayingInfoCenter.nowPlayingInfo = nil
            return
        }
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: song.displayTitle,
            MPMediaItemPropertyArtist: song.displayArtist,
            MPMediaItemPropertyAlbumTitle: song.displayAlbum,
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]
        if let artwork = song.artworkImage {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: artwork.size, requestHandler: { _ in artwork })
        }
        nowPlayingInfoCenter.nowPlayingInfo = info
    }

    // MARK: - Remote commands

    private func configureRemoteCommands() {
        _ = remoteCommandCenter.playCommand.addTarget(self, action: #selector(handlePlayCommand(_:)))
        _ = remoteCommandCenter.pauseCommand.addTarget(self, action: #selector(handlePauseCommand(_:)))
        _ = remoteCommandCenter.togglePlayPauseCommand.addTarget(self, action: #selector(handleToggleCommand(_:)))
        _ = remoteCommandCenter.nextTrackCommand.addTarget(self, action: #selector(handleNextCommand(_:)))
        _ = remoteCommandCenter.previousTrackCommand.addTarget(self, action: #selector(handlePreviousCommand(_:)))
        _ = remoteCommandCenter.changePlaybackPositionCommand.addTarget(self, action: #selector(handleChangePositionCommand(_:)))
        updateRemoteCommandStates()
    }

    private func updateRemoteCommandStates() {
        let hasSong = currentSong != nil
        remoteCommandCenter.playCommand.isEnabled = hasSong && !isPlaying
        remoteCommandCenter.pauseCommand.isEnabled = hasSong && isPlaying
        remoteCommandCenter.togglePlayPauseCommand.isEnabled = hasSong
        remoteCommandCenter.nextTrackCommand.isEnabled = hasSong && canGoNext
        remoteCommandCenter.previousTrackCommand.isEnabled = hasSong
        remoteCommandCenter.changePlaybackPositionCommand.isEnabled = hasSong
    }

    @objc private func handlePlayCommand(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard currentSong != nil else { return .noActionableNowPlayingItem }
        play()
        return isPlaying ? .success : .commandFailed
    }

    @objc private func handlePauseCommand(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard currentSong != nil else { return .noActionableNowPlayingItem }
        pause()
        return .success
    }

    @objc private func handleToggleCommand(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard currentSong != nil else { return .noActionableNowPlayingItem }
        togglePlayPause()
        return .success
    }

    @objc private func handleNextCommand(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard canGoNext else { return .noActionableNowPlayingItem }
        next()
        return .success
    }

    @objc private func handlePreviousCommand(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard currentSong != nil else { return .noActionableNowPlayingItem }
        previous()
        return .success
    }

    @objc private func handleChangePositionCommand(_ event: MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus {
        guard let positionEvent = event as? MPChangePlaybackPositionCommandEvent else { return .commandFailed }
        seek(to: positionEvent.positionTime)
        return .success
    }

    // MARK: - Helpers

    private func notify(_ name: Notification.Name, object: Any? = nil) {
        let deliver = {
            NotificationCenter.default.post(name: name, object: object ?? self)
        }
        if Thread.isMainThread {
            deliver()
        } else {
            DispatchQueue.main.async {
                deliver()
            }
        }
    }

    /// Fisher-Yates shuffle. Used instead of `Array.shuffled()`, which is not in Swift 4.0.
    private func shuffledIndices(_ indices: [Int]) -> [Int] {
        var result = indices
        guard result.count > 1 else { return result }
        var i = result.count - 1
        while i > 0 {
            let j = Int(arc4random_uniform(UInt32(i + 1)))
            if i != j {
                result.swapAt(i, j)
            }
            i -= 1
        }
        return result
    }
}

// MARK: - AVAudioPlayerDelegate

extension AudioPlayerManager: AVAudioPlayerDelegate {

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            self?.processPlayerCompletion(player, success: flag)
        }
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        DispatchQueue.main.async { [weak self] in
            self?.processPlayerCompletion(player, success: false)
        }
    }
}
