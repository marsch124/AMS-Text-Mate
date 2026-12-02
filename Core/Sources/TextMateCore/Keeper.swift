import Foundation

/// Only one copy of the app runs, and the keeper (a second start order with the Mac) keeps it alive.
public enum OneCopy {
    public struct Copy: Equatable {
        public let started: Double
        public let pid: Int32
        public init(started: Double, pid: Int32) { self.started = started; self.pid = pid }
    }

    /// The copies that started before `me`. Same start time: the smaller process number counts as earlier.
    public static func earlier(than me: Copy, among others: [Copy]) -> [Copy] {
        others.filter { $0.started < me.started || ($0.started == me.started && $0.pid < me.pid) }
    }
}

/// The keeper: a second start order with the Mac, apart from the Mac's own login list. It opens the app at
/// every login and opens it again when it stops unexpectedly.
public enum Keeper {
    public static let label = "com.schabbauer.AMSTextMate.keeper"
    /// How a copy knows the keeper opened it.
    public static let argument = "--keeper"
    /// For checks: a copy opened with this never hands itself over to the keeper.
    public static let plainArgument = "--plain"

    /// The start order as the Mac wants it written down.
    public static func plist(executable: String, bundleID: String) -> [String: Any] {
        [
            "Label": label,
            "ProgramArguments": [executable, argument],
            "RunAtLoad": true,
            // Opened again after an unexpected stop, but not after Quit (a clean end).
            "KeepAlive": ["SuccessfulExit": false],
            "ProcessType": "Interactive",
            "LimitLoadToSessionType": "Aqua",
            "AssociatedBundleIdentifiers": [bundleID],
        ]
    }

    /// A copy opened by hand (or by the Mac's login list) gives way to the keeper, so the app is always looked
    /// after — but only while "Open at login" is on and the app sits in an Applications folder.
    public static func handsOver(wanted: Bool, openedByKeeper: Bool, plain: Bool, inApplications: Bool) -> Bool {
        wanted && !openedByKeeper && !plain && inApplications
    }
}
