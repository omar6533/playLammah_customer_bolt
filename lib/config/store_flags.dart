/// True for the App Store build (`--dart-define=APPLE_STORE_BUILD=true`).
///
/// It's a compile-time constant, so everything behind `if (!kAppleStoreBuild)`
/// (the website's Moyasar checkout, its key and endpoints) is left out of the
/// iOS binary entirely rather than just hidden: Apple scans the binary and
/// rejects payment code that never shows during review (guideline 5.6).
const bool kAppleStoreBuild = bool.fromEnvironment('APPLE_STORE_BUILD');

/// Game packages sold through In-App Purchase, by number of games. Each needs a
/// consumable product `com.play.playLammh.games<N>` in App Store Connect.
const List<int> kAppleGamePackages = [1, 3, 5, 10];
