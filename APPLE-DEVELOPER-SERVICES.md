# Apple developer services: TestFlight, Xcode Cloud and WeatherKit

Status, 2026-12-08: team **M86Q5S763K** (Bassam S Faraj Jr) is in the paid
Apple Developer Program, as confirmed by the owner. That makes these available:

- TestFlight and App Store distribution;
- 25 Xcode Cloud compute hours a month;
- 500,000 WeatherKit calls a month.

The Xcode Cloud hours and WeatherKit calls reset monthly and don't roll over.
This plan spends them only on real work: tests that catch regressions, betas
that testers install, and forecasts that someone reads. Nothing here runs
builds or calls just to use up an allowance.

## What can use what

| Product | Where it lives | What it is | Uses |
|---|---|---|---|
| The Network Beyond | `TheNetworkBeyond.swiftpm` on branch `claude/magical-mendel-oimj85` | iPhone and iPad app (Swift Playgrounds app package), bundle ID `com.phoenixhovan.thenetworkbeyond` | TestFlight now. Xcode Cloud and WeatherKit once it is in an Xcode app project. |
| Executive workflow core | `Bassam S Faraj Jr CEO.xcodeproj` on `master` | Framework and unit tests for iOS, macOS and visionOS (deployment target 27.0) | Xcode Cloud test workflows now. Not an app, so no TestFlight. |
| BSFJ Studio OS | the private BSFJ-Studio repository | Flask web app | WeatherKit REST API: the Weather page is built and waits for its key. |

## TestFlight: The Network Beyond

### Before the first upload

1. **Replace the placeholder icon** (`appIcon: .placeholder(icon: .sparkle)` in
   `Package.swift`). Apple won't take a preset icon for submission.
2. **Create the app record.** In App Store Connect, go to *Apps*, press **+**,
   then *New App*. Choose iOS, the name *The Network Beyond* and the bundle ID
   `com.phoenixhovan.thenetworkbeyond`. If the bundle ID isn't offered,
   register it under *Identifiers* in Certificates, Identifiers & Profiles.
3. **App Privacy.** The app keeps everything on the phone (UserDefaults) and
   sends nothing, so it collects no data. If the waitlist ever moves to a
   server, add a privacy notice and update this answer first. That is the app
   README's last step.
4. **Encryption.** App Store Connect asks about encryption for each build. The
   app does no networking of its own. Apple's export compliance help explains
   the choices.

### Upload a build

Choose either:

- **Swift Playgrounds** (Mac or iPad): open `TheNetworkBeyond.swiftpm`, open
  the app settings and choose **Upload to App Store Connect**.
- **Xcode**: choose *File › Open* and pick `TheNetworkBeyond.swiftpm`. Select
  *Any iOS Device*, then *Product › Archive*. In the Organizer, choose
  *Distribute App* and send it to App Store Connect.

A build appears in App Store Connect once it has finished processing.

### Testers

- **Internal testing** covers you and up to 100 App Store Connect users. A
  build is available as soon as processing ends, with no review.
- **External testing** reaches up to 10,000 people by email or a public link.
  The first build needs Beta App Review. Inviting fans is an outside action,
  so it stays the owner's decision; nothing here sends invitations or posts
  the link.
- **Builds expire 90 days after upload.** A December build expires in March,
  around the March 26, 2027 launch, so upload a fresh build in January or
  February.

The app README's first step before the App Store ("check that team M86Q5S763K
is in the paid Apple Developer Program") is now done. That README is on
`claude/magical-mendel-oimj85`, so mark the step done the next time that
branch is edited.

## Xcode Cloud: 25 compute hours a month

- The membership includes **25 compute hours a month**. More hours are a
  monthly subscription that the Account Holder buys in the Apple Developer
  app. At the time of writing: 100 hours for US$49.99, 250 for US$99.99 and
  1,000 for US$399.99.
- Compute hours count the time each action runs (build, test, analyze,
  archive).
- Xcode Cloud builds Xcode projects and workspaces. Apple's documentation says
  a Swift package or Swift Playgrounds app must be added to an Xcode project
  before Xcode Cloud can build it.
- Workflows are created in Xcode on the Mac (*Integrate › Create Workflow…*).
  That also connects the GitHub repository and the product in App Store
  Connect.

### Before connecting the repository

1. **Make the repository private.** It is public. Xcode Cloud works with
   private GitHub repositories through Apple's GitHub app.
2. **Remove the app bundles** (`*.app`, about 207 MB) from the branch Xcode
   Cloud builds. The project itself is under 1 MB, and every build downloads
   the whole repository, which costs time on every run. Removing them from the
   history as well means rewriting it, which is the owner's call.
3. **Choose the branch for the Swift code.** `master` has the framework
   project. The Network Beyond and the root `Package.swift` are only on
   `claude/magical-mendel-oimj85`, which doesn't share history with `master`.

### Workflows sized to the allowance

| Workflow | Starts on | Actions | Minutes per run | Runs a month | Minutes a month |
|---|---|---|---|---|---|
| Pull request checks | Pull requests into `master` | Test the framework on iOS Simulator and macOS | ~10 | ~30 | ~300 |
| Master | Every push to `master` | Test on iOS Simulator, macOS and visionOS Simulator | ~15 | ~30 | ~450 |
| Weekly compatibility | Once a week: the latest Xcode, plus the Xcode beta when there is one | The same three tests | ~15 to 30 | 4 to 5 | ~75 to 150 |
| TestFlight beta | A tag such as `beta-*`, once The Network Beyond is in an Xcode project | Archive for iOS, then TestFlight internal testing | ~15 | ~8 | ~120 |
| **Total** | | | | | **~950 to 1,020 (about 16 to 17 of 25 hours)** |

The minutes are estimates. After the first week, check the usage in the
Xcode Cloud section of App Store Connect and adjust:

- **Over the budget:** drop visionOS from the master workflow, or run the
  weekly check every other week.
- **Hours left over:** spend them on work that pays off. UI tests for The
  Network Beyond can save App Store screenshots on several device sizes. Tests
  against the next Xcode beta give early warning before an OS release.

## WeatherKit: 500,000 calls a month

- The membership includes up to **500,000 calls a month**. Apple counts them
  per membership, across all your apps and services. A paid WeatherKit plan
  (from 1 million calls a month) replaces the included calls while it lasts;
  it doesn't add to them. Apple shows the usage in your developer account.
- **BSFJ Studio (REST API).** The Weather page is built and tested in the
  BSFJ-Studio repository (branch `agents/bsfj-studio-work-transfer`). For each
  place it shows current conditions and a 10-day Good / Fair / Poor outlook for
  outdoor shoots.
  - It caches each forecast until WeatherKit's own expiry and stops at a
    monthly budget.
  - At its busiest (12 places, each refreshed at every expiry, all day and
    night) it uses about 18,000 calls a month.
  - To turn it on, create the WeatherKit key and a Services ID on the Mac,
    following `docs/WEATHERKIT.md` in that repository.
- **Apps (WeatherKit framework).** Calls from apps draw on the same allowance.
  Weather in The Network Beyond needs:
  - an App ID with WeatherKit enabled under *Capabilities* and *App Services*;
  - the WeatherKit capability under *Signing & Capabilities*, which an Xcode
    app project provides. Xcode Cloud needs that project too.
- **Weather for fans is a product decision.** It needs a reason in the app,
  either a location permission or a fixed place (for example the launch-night
  sky over Columbus), and an App Privacy update. It also needs a budget, because
  fans' calls count too. For example:
  - 10,000 daily users fetching 3 times a day come to about 900,000 calls a
    month, over the allowance;
  - one fetch a day per device keeps the same audience near 300,000.
- **Never put the WeatherKit private key in an app.** Apps use the framework,
  which signs requests through the app's entitlement. The `.p8` key is for
  servers such as the Studio, and only on the computer that runs it.

## Owner steps

1. Make this repository private.
2. On the Mac, create the WeatherKit key and Services ID and fill in the
   Studio's `.env` (`docs/WEATHERKIT.md` in BSFJ-Studio).
3. Replace The Network Beyond's placeholder icon, create its App Store Connect
   record, upload a build and add internal testers.
4. Remove the app bundles from the branch Xcode Cloud will build. Then create
   the pull request, master and weekly workflows in Xcode. Check the usage
   after a week.
5. Decide whether to move The Network Beyond into an Xcode app project
   (needed for TestFlight builds from Xcode Cloud and for WeatherKit) and
   whether weather belongs in the app.

## Sources

- [25 hours of Xcode Cloud now included with the Apple Developer Program](https://developer.apple.com/news/?id=ik9z4ll6)
- [Get started with Xcode Cloud](https://developer.apple.com/xcode-cloud/get-started/) and [Xcode Cloud overview](https://developer.apple.com/xcode-cloud/)
- [Xcode Cloud documentation](https://developer.apple.com/documentation/xcode/xcode-cloud)
- [App Store Connect Help: upload builds](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/)
- [Share a playground in Swift Playgrounds on Mac](https://support.apple.com/en-sg/guide/playgrounds/itc65b2d9a15/mac)
- [Get started with WeatherKit](https://developer.apple.com/weatherkit/) and [WeatherKit in Account Help](https://developer.apple.com/help/account/services/weatherkit/)
