# Contributing

Use macOS 26, Xcode 26 and Swift 6. Open a focused change against the default branch. Include the behavior you observed, the expected behavior, your macOS version and the input device. Please omit private paths, unredacted logs, recordings and signing data.

## Development

- Run `make check` from the root. It runs the release tests and packages a locally signed app. No GUI session, permissions or real keyboard operations are needed for unit tests.
- Format Swift changes with `xcrun swift-format format --in-place --recursive Sources Tests Tools`.
- Keep input filtering and burst logic testable without posting events. Add regression tests for timing, direction, display changes and invalid snapshots.
- Keep automatic launch, the overlay and session recording opt-in. Do not add credentials, generated builds or personal data to the repository.

## Manual checks before publishing a binary

Use a machine where you have permission to run the app. Close other copies. Test the native keyboard shortcuts first. Use a non-editable window and record initial desktop positions.

- Confirm the first launch flow and Automation denial handling. Verify pause, resume, configuration persistence and quit.
- Check each display with the pointer over it and the keyboard focus elsewhere. Confirm only the intended display moves. Try both edges, two quick steps, an immediate reversal and ordinary scrolling without Control.
- Confirm that the overlay and CSV recording start off. Check export and discard independently. Never attach personal traces to an issue.
- Verify login registration and removal only on a test account. Restore prior desktop and access settings after testing.
- Test each advertised architecture on hardware. A local ad hoc signature is not a notarized distribution build.

## Release contents

Keep the tag, Info.plist version and changelog aligned. Ship source separately from any signed app. Verify the packaged license, app identity, architecture and signature before uploading.
