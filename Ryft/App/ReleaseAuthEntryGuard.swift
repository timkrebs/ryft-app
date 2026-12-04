// Release builds offer Continue with Apple and Continue with Google only (RFT-195). Config/Production.xcconfig sets
// RYFT_AUTH_ENTRY per configuration and passes it to Swift as the condition RYFT_AUTH_ENTRY_<value>. A non-Debug build
// that resolves to anything else, such as a local Config/Release.xcconfig overriding it, stops here instead of
// archiving email sign-in. scripts/check-release-auth-entry.sh tests this file.

#if !DEBUG && !RYFT_AUTH_ENTRY_social
#error("Release must build with RYFT_AUTH_ENTRY = social (Config/Production.xcconfig, docs/AUTH_ROLLOUT.md).")
#endif
