// Release builds offer Continue with Apple and Continue with Google only (RFT-195). Config/Production.xcconfig sets
// RYFT_AUTH_ENTRY per configuration and passes it to Swift as the condition RYFT_AUTH_ENTRY_<value>. A non-Debug build
// that resolves to anything else, such as a local Config/Release.xcconfig overriding it, stops here instead of
// archiving email sign-in. scripts/check-release-auth-entry.sh tests this file.

#if !DEBUG && !RYFT_AUTH_ENTRY_social
#error("Release must build with RYFT_AUTH_ENTRY = social (Config/Production.xcconfig, docs/AUTH_ROLLOUT.md).")
#endif

// Any archive, from Organizer or a direct `xcodebuild archive`, in any configuration and with DEBUG or without: the app
// target's archive build (ACTION install; archive in -showBuildSettings) stops unless the entry is `social`. Both come
// from OTHER_SWIFT_FLAGS (Config/Production.xcconfig), which Debug's project-level conditions don't replace.
#if (RYFT_ACTION_install || RYFT_ACTION_archive) && !RYFT_ENTRY_social
#error("An archive must build with RYFT_AUTH_ENTRY = social, in every configuration (docs/AUTH_ROLLOUT.md).")
#endif
