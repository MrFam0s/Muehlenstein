# Distribution requirements and open decisions

## iOS 1.6.1 (21)

Source tag `v1.6.1` for `org.amosystems.Muehlenstein` includes local recovery during WLAN setup, safeguards against replacing saved games, and corrections to board selection, feedback and adaptive difficulty. The engine revision and dependencies are unchanged. [Version notes](../CHANGELOG.md)

## iOS 1.6 (20)

The release source is tagged `v1.6` for bundle `org.amosystems.Muehlenstein`. It adds direct dragging alongside tap-to-move, post-game analysis of a player's own moves, and optional adaptive difficulty. The store release is configured for automatic publication after Apple approval. [Submission and verification record](../Store/RELEASE-1.6-20.md) · [Version notes](../CHANGELOG.md) · [User guide](SUPPORT.md)

## iPhone Duo update 1.5 (17)

The signed iOS 27.2 build is tagged `v1.5`. Apple received the external
TestFlight submission on 24 November 2026 at 10:40:54 UTC. The release record
lists the App Store status, the 16 new Duo screenshots and the tests of both
displays. [Releaseprotokoll](../Store/RELEASE-1.5-17.md).

## Distribution release 1.4.1 (14) — 2026-10-11

Version **1.4.1**, build **14**, has been submitted to App Store review at
**16:40:52 UTC** and TestFlight beta review at **16:41:09 UTC** on 2026-10-11.
App Store: **WAITING_FOR_REVIEW**, automatic release after approval.
TestFlight: **WAITING_FOR_BETA_REVIEW**, assigned to **Externe Tests** with
three testers and automatic notification enabled. These are pending
submissions; build 14 is not yet publicly or externally installable.
It includes varied computer search and opening choices plus the unreleased
1.4 features. Source tag **v1.4.1**, commit **e2ea461**; both pushed and verified.
319 Rust checks and 46 Release app checks passed. All eight localized notes
and 80 screenshots are verified. [Current release record](../Store/RELEASE-1.4.1-14.md).

The live check confirms **1.3.1 (11)** as published. The prior **1.4 (13)**
App Store submission was withdrawn and replaced by 1.4.1 (14); older beta
builds remain unexpired. The following sections retain dated historical evidence.

## Distribution release 1.4 (13) — 2026-10-10

Build **13** has been submitted to App Store review and TestFlight with the
existing 1.4 feature set. New source tag: **v1.4-build.13**; the
source-only **v1.4** tag remains fixed at build 12. Product logic, engine and
dependencies are unchanged. The signed archive and App Store IPA have been
verified; eight localized release notes and test instructions are saved and
read back. All 80 current screenshots are processed, with checksums and order
verified. Submitted to App Store review at **2026-10-10 21:50:18 UTC**:
**WAITING_FOR_REVIEW**, automatic release after approval. TestFlight was
submitted at **21:40:29 UTC** and remains **WAITING_FOR_BETA_REVIEW**, assigned
to the existing three testers with automatic notification enabled. These are
pending submissions, not yet public or external-test availability of build 13.
See the [current release record](../Store/RELEASE-1.4-13.md) for submission
and availability evidence.

At the initial 2026-10-10 check, version **1.3.1 (11)** remained published
(`READY_FOR_DISTRIBUTION`) and was also available to external TestFlight
testers (`IN_BETA_TESTING`). The earlier beta-review wait below is historical.

## Source release 1.4 (12) — 2026-10-10

Version **1.4**, build **12**, annotated source tag **v1.4** bundles the graphical
game replay, persistent hint/undo history, the themed result card and optional
capture-target highlights. All eight app languages contain 230 text keys.
Shared version values remain in `Configuration/App.xcconfig`; internal Cargo
package versions are unchanged. See the [changelog](../CHANGELOG.md) and
[release and validation record](../Store/RELEASE-1.4-12.md).

This is a repository release. No signed device archive, Apple upload or review
submission was made for build 12. The dated distribution evidence below still
refers to 1.3.1 (11); Apple status has not been queried again for this source release.

## Published release 1.3.1 (11) — 2026-10-08

That release contains local Wi-Fi play, the deliberately fallible
beginner opponent and stable game setup. Source tag: `v1.3.1`, commit
`36d3f27d7e0acb60ec0f11c35ac34d3bdaf54d94`. Its product logic matches
the fully tested build 10; only version/build configuration differs.
The signed build 11 and its version/license UI checks passed. Submitted on
2026-10-08 at 07:25:09 UTC and published at **08:53:55 UTC** that day.
App Store Connect confirms **`READY_FOR_DISTRIBUTION`** with build 11;
Apple's public German storefront lookup returns version **1.3.1**.
Rechecked on **2026-10-08 at 18:55:38 UTC**. TestFlight separately remains
`WAITING_FOR_BETA_REVIEW`, assigned to the existing three-tester group
with automatic notification enabled. External installation still awaits
Apple's beta approval at that verification. No new build or tag was needed for
that status check. [Dated release and distribution record](../Store/RELEASE-1.3.1-11.md).

The App Store submission of 1.3 (9) was withdrawn for this replacement.
A separate 1.3.1 TestFlight version avoids the already pending beta review
of 1.3 (9); previous TestFlight builds have not been expired.
The following sections retain the earlier, dated release evidence.

## Withdrawn App Store submission — 2026-10-08

Version **1.3 (build 9)** contains the local network mode. It was submitted
at 22:16:57 UTC on 2026-10-07 (00:16:57 Europe/Berlin on 2026-10-08).
Apple confirms `WAITING_FOR_REVIEW`; release is automatic after approval.
Source tag: `v1.3`, commit `6b9a60dfbed4a538a28c9f8ba317db398705d93c`. The signed archive
and App Store IPA were created and their bundle identity, signature, eight
localizations, Bonjour declaration, privacy manifest and system-only encryption
setting verified. Store copy and review instructions now describe two-device
Wi-Fi games and the limitations of hints and undo in this mode.

The prior **1.2 (8)** release is published (`READY_FOR_DISTRIBUTION`, verified
2026-10-07). The completed 1.3 submission and test limits are recorded in
[the release record](../Store/RELEASE-1.3-9.md).

## Previous source release — 2026-10-06

Version **1.2 (build 8)**, annotated source tag
[`v1.2`](https://github.com/MrFam0s/Muehlenstein/tree/v1.2), adds Japanese,
Korean, Chinese, French and Spanish to German and English. Chinese includes
Simplified and Traditional scripts, resulting in eight complete offline
localizations. New players start at level 1; the last confirmed computer
level is remembered for later games and app restarts.

Version and build are maintained in `Configuration/App.xcconfig`; internal
Cargo versions are unchanged. See the [changelog](../CHANGELOG.md),
[localization documentation](LOCALIZATION.md) and [validation record](VALIDATION.md).
Existing source tags remain fixed.

Version **1.2 (8)** has now been archived, uploaded and processed as `VALID`.
It is assigned to the existing external TestFlight group (two testers), with
beta review submitted and automatic notifications enabled. All eight Store
localizations, TestFlight descriptions and test notes have been saved and
read back for verification. There are 64 new original iPhone/iPad screenshots.
All 64 images are processed and their checksums, dimensions and order verified.
App Store review was submitted at **17:16:42 UTC on 2026-10-06**; both version
and submission are `WAITING_FOR_REVIEW`, with automatic release after approval. See the [distribution record](../Store/RELEASE-1.2-8.md)
and [metadata audit](../Store/METADATA-1.2-AUDIT.md).

## Historical TestFlight distribution — 2026-10-02

Version **1.1 (build 7)** was archived, exported and uploaded for TestFlight.
The saved verification reports successful processing (`VALID`), assignment
to **Externe Tests** and beta review submission at 11:53:58 UTC. The state
recorded on that date was `WAITING_FOR_BETA_REVIEW`, with automatic tester
notification enabled and German/English test notes saved. See the dated
[TestFlight record](../Store/TESTFLIGHT-1.1-7.md). This is historical evidence,
not a fresh claim about the current Apple review state.

## Historical App Store submission — 2026-10-01

The user authorized continuation of the App Store submission. Version **1.0.2
(build 6)** contains the latest approved beige/forest-green icon and has been
uploaded and processed successfully by Apple (`VALID`). The corresponding
source tag is **v1.0.2-build.6**; earlier tags remain fixed. All 16 German/English
iPhone/iPad screenshots are processed and verified. App Privacy is published
as no data collected; the German price is EUR 0.99. The complete review contact
and notes are saved. Submitted on **2026-10-01 at 16:31:32 UTC**; Apple then confirmed
**WAITING_FOR_REVIEW**, submission `46d51255-9511-4a14-9814-839a35b050e0`. See the
[build 6 release record](../Store/RELEASE-1.0.2-6.md).

## Historical preparation and research record

The following sections preserve the earlier preparation-only status and
research scope. The source release and dated submission record above supersede their
upload, submission-authorization, screenshot and privacy status statements.

This file carries forward the scoped legal research; it is not a legal opinion or a claim of completed clearance. Local development is authorized. No App Store upload has taken place. The source repository is https://github.com/MrFam0s/Muehlenstein; see LICENSE_REVIEW.md for the 2026-10-01 audit and its scope.

Latest tagged source version: **1.0.2 (build 5)**, annotated Git tag
[`v1.0.2`](https://github.com/MrFam0s/Muehlenstein/tree/v1.0.2), dated 2026-10-01.
The app version/build are maintained in `Configuration/App.xcconfig`; internal
Cargo package versions are independent. See [version notes](../CHANGELOG.md)
and the [local archive record](../Store/README.md). The source tag does not
represent an App Store submission. Keep this tag fixed; any later binary
change needs a new build number and a corresponding source tag. The existing
1.0 (3) device archive and original Store screenshots are historical artifacts;
regenerate them for 1.0.2 before distribution. App Store Connect was last verified
with version 1.0; this source bump does not change that external record.

The working branch additionally contains the approved beige-background,
forest-green standard icon. This change follows `v1.0.2`; it does not alter
that tag. Include it in a new build and source tag before distribution.

## Version numbering — verified 2026-10-01

Apple documents the app version (`CFBundleShortVersionString`) as
**Major.Minor.Patch**; the third integer denotes a maintenance release.
Patch versions such as **1.0.1** and **1.0.2** are therefore valid. A jump to
**1.1** is not required. The version in App Store Connect must match the
binary's app version when that version is prepared for distribution.
The build string (`CFBundleVersion`) separately identifies a particular build
and is incremented before archiving a new build. See Apple's
[version-number definition](https://help.apple.com/xcode/mac/current/en.lproj/devc092854f5.html)
and [version/build instructions](https://help.apple.com/xcode/mac/current/en.lproj/devba7f53ad4.html).

The logo update follows the already published source tag `v1.0.1` (build 4)
as `v1.0.2` (build 5). Existing tags stay fixed.

## Remaining distribution work

1. Publish the exact complete corresponding app source (Swift, Rust wrapper, vendored core, lockfile, build scripts, license notices) for each distributed binary under AGPL-3.0-or-later. Charging for a download is consistent with the chosen open-source plan; recipients can also redistribute under the license.
2. Preserve Sanmill attribution and clearly identify the independent fork. The upstream README contains an explicit AGPL §7 App Store permission, traced to its 2023 introduction and 2026 AGPL update. The remaining question concerns any protected historical contributions carried into `tgf-core`, `tgf-mill`, `tgf-search` and the classical opening oracle; PerfectAI and `perfect-db` are not dependencies of this build. C++-to-Rust migration history prevents assuming a wholly independent rewrite. See `LICENSE_REVIEW.md` and the prepared, unsent `UPSTREAM_LICENSE_INQUIRY.md`. The project owner prefers the existing implementation in the absence of a concrete contrary licensing finding; publication preparation continues on the basis of the express permission. This decision does not establish the missing historical authority. A scoped rights confirmation remains recommended; any actual excluded contribution would need permission or replacement. No external inquiry or submission is authorized by the latest preparation-only instruction.
3. Implemented for the current build: the locked normal/build Cargo graph and Rust standard-library notices are audited and bundled; regeneration is checked by the build. Re-audit notices for every new linked dependency. `Engine/Cargo.lock` fixes resolutions; build/dev dependencies must be distinguished from linked runtime dependencies. Preserve original headers. Review new source/data/assets on every addition.
4. No Sanmill sounds, logo, store screenshots, Human DB or Perfect DB were copied into the app. The classical opening oracle is now included from an explicitly AGPL-licensed source with preserved copyright and reproducible extraction; see `OPENING_AND_DATABASE.md` and `Engine/UPSTREAM.md`. Named-opening prose, imported game transcriptions and learned lines are excluded. The UI and geometric icon are new. Any later audio/content/database import needs its own documented provenance.
5. Public App Store searches found no matching Mühlenstein/Muehlenstein app in DE/AT/CH/US/GB on 2026-09-30. Apple accepted the German app name Mühlenstein when the app record was created on 2026-10-01; the English localization remains to be added. This does not clear trademarks. Perform DPMA/EUIPO similarity review before release.
6. At the user's explicit request, bundle ID `org.amosystems.Muehlenstein` (resource `864J73UNMD`) and App Store Connect app `6818139673` were registered on 2026-10-01 under team `4WHV5UZ8E5`. The account and saved identity were verified; SKU is `Muehlenstein-iOS`, primary locale `de-DE`, iOS version **1.0**, state `PREPARE_FOR_SUBMISSION`. This registration does not authorize or represent a build upload or review submission. Source and provider contact links are in the About screen. The privacy manifest covers local preferences, app-local file metadata and elapsed-time measurements; see `../Store/README.md` for scope and validation. Store privacy answers, export-compliance answers, support/privacy URLs and bilingual product copy are prepared, not submitted.
7. Configure Paid Apps Agreement, taxes/banking and the intended €0.99 German customer price. Regional prices and proceeds differ; no financial setup has been performed.
8. Complete a device and accessibility matrix, source-to-binary reproducibility check and review notes explaining the independent native UI and inherited engine.

Sources and prior findings: `Research/Projektplanung_native_iOS_Muehle.pdf`, `Engine/vendor/Sanmill/Copying.txt`, `Engine/vendor/Sanmill/README.upstream.md`, `Engine/vendor/Sanmill/AUTHORS`.

## Next development milestone — local network play (2026-10-07)

The working source adds local two-device games after tag `v1.2`: explicit
invitations without a pairing code, all four variants, encrypted Apple Multipeer
Connectivity, transcript validation, persistence and reconnection. The feature is assigned to version 1.3 (build 9). Before final submission,
verify the release record, matching complete source and local network permissions
and two-device behavior on physical hardware. The app still collects no game
or usage data on a server. See [LOCAL_NETWORK.md](LOCAL_NETWORK.md).
