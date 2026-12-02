# Safety Review

This checklist covers release review for Copy-Paste х 6. It is adapted from [the Blob project’s safety checklist](https://github.com/olyavinogradova/blob/blob/070ad5b9fd1c4d0a5e5c7bbdf5d3d5b29231f20e/safety.md).

## Release scope

Review the complete source tree, build configuration, tests, dependencies, assets, external connections, and any artifacts to be distributed. Review the Git history included in the release and verify the destination and who can access it.

## Required checks

### Confidentiality and repository hygiene

Check the source tree, generated artifacts, and included history for credentials, personal information, private notes, local settings, logs, backups, user snippets, and unnecessary internal links. A file deleted from the latest commit can still be present in earlier commits.

### Clipboard and storage

- Trace when the app reads and writes the system clipboard. Check that previewing preserves clipboard contents and that clipboard writes follow a user action.
- Verify what is persisted, where it is written, and when it is cleared. Check error handling and protection against overwriting unreadable slot data.
- Review network connections, clipboard logging, and telemetry. Document what stays on the Mac and any data that leaves it.
- Treat saved snippets as user data. Use synthetic text in tests and examples.

### Assets and licensing

Check the origin and license of third-party assets and dependencies. Include any required attribution and flag uncertain rights or identifying information for human review.

### Build and release integrity

Check that the Xcode project builds the intended app and configuration. Run applicable automated tests and scans. Record the results of macOS checks for clipboard preservation, focus and paste, persistence, and shortcut behavior. Identify any verification that remains open. Check that release documentation matches the app’s actual behavior.

### Git history and code comments

Inspect the history included in the release. Preserve existing history unless its owner explicitly approves a rewrite. Read all code comments and remove private feedback, abandoned approaches, and other development notes that do not explain the current code.

## Release report and approval

Record the exact commit or artifact, the files and history reviewed, blockers and warnings, passed checks, test and scan results, licensing and data-flow uncertainties, and any comment changes. Give one recommendation.

- **BLOCK** if there is a confirmed critical issue.
- **REVIEW REQUIRED** if a material risk or release check remains open.
- **PASS WITH LIMITATIONS** if the applicable checks found no known blocker and the report documents the remaining limitations.

A human approves the release after reviewing the report. The review documents its scope and findings without establishing legal compliance or eliminating risk.
