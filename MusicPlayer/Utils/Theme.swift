import UIKit

/// Shared colors for the dark-first UI. Change these values to re-theme the whole app.
enum Theme {
    /// Accent used for active controls, the slider and the playing track.
    static let accent = UIColor(red: 1.0, green: 0.27, blue: 0.36, alpha: 1.0)
    /// Main screen background.
    static let background = UIColor(red: 0.055, green: 0.055, blue: 0.075, alpha: 1.0)
    /// Navigation bar and search bar background.
    static let barBackground = UIColor(red: 0.075, green: 0.075, blue: 0.095, alpha: 1.0)
    /// Raised surfaces such as empty artwork and selected rows.
    static let surface = UIColor(red: 0.13, green: 0.13, blue: 0.16, alpha: 1.0)
    /// Primary text color.
    static let primaryText = UIColor.white
    /// Artist names and secondary labels.
    static let secondaryText = UIColor(white: 0.66, alpha: 1.0)
    /// Durations, placeholders and inactive icons.
    static let tertiaryText = UIColor(white: 0.46, alpha: 1.0)
    /// Inactive shuffle and repeat buttons.
    static let inactiveControl = UIColor(white: 0.72, alpha: 1.0)
    /// Table view separators and hairline borders.
    static let separator = UIColor(white: 1.0, alpha: 0.08)
}
