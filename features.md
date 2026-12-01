# Features (Gherkin)

Feature: Project feature tracking

  Scenario: Create and maintain feature specs
    Given the team is building product functionality
    When a feature is added, changed, or removed
    Then this file is updated first using Gherkin scenarios
    And each scenario reflects user-visible behavior
    And the status is "completed"

Feature: Keep implementation aligned with specs

  Scenario: Prevent drift between code and product intent
    Given implementation work is in progress
    When behavior differs from this file
    Then the code is brought into alignment with this spec
    Or the spec is updated with explicit approval
    And the status is "completed"

Feature: Continuous integration reliability

  Scenario: Keep Swift compiler state out of dependency caches
    Given GitHub-hosted macOS runners can update Xcode and SDK files independently of project dependencies
    When Swift dependencies are restored from the CI cache
    Then DerivedData and Clang module files are not restored from that cache
    And Swift tests build against the SDK installed on the current runner
    And the status is "completed"

  Scenario: Keep test-only dependencies out of consuming apps
    Given an app adds the Onboarding Swift package
    When Xcode resolves the app's package dependencies
    Then the Onboarding package contributes no dependencies of its own
    And the iOS tests run from a separate package that depends on Onboarding
    And the status is "completed"

Feature: Cross-platform behavior parity

  Scenario: Deliver every shared behavior on iOS and Android
    Given Onboarding is delivered as native SwiftUI and Jetpack Compose libraries
    When user-visible behavior or a public capability is added, changed, or removed on either platform
    Then equivalent observable behavior is implemented on both platforms in the same change
    And equivalent automated tests cover both platforms, including paired snapshots for visual changes
    And native API shapes may differ while their capabilities remain equivalent
    And the change is not completed until both platform suites pass
    And the status is "completed"

  Scenario: Match the standard theme highlight color
    Given an app uses the standard onboarding theme on iOS and Android
    When the highlight color is rendered or read through the public theme API
    Then both platforms use #1D4ED8 at 20 percent opacity
    And the status is "completed"

Feature: Onboarding completion controls

  Scenario: Require users to complete every onboarding page
    Given an app configures onboarding with skipping disabled
    When the onboarding flow is shown before the final page
    Then the skip action is not available
    And the status is "completed"

Feature: Onboarding page composition

  Scenario: Configure any number of onboarding screens
    Given an app passes a pages array to the onboarding flow
    When the flow is displayed
    Then each page in the array is available as an onboarding screen
    And the status is "completed"

  Scenario: Show page media without an extra container
    Given an onboarding page uses image or video media
    When the page is displayed
    Then the media is shown directly in a tall portrait viewport without a placeholder card around it
    And image and video media fill the viewport without side letterboxing
    And image and video media are prepared before the active page displays them
    And video media shows a first-frame poster while playback warms up when extraction fits the platform's memory-safe bounds
    And the title and subtitle wrap without being clipped
    And the status is "completed"

Feature: Onboarding theming and accessibility

  Scenario: Theme the primary button label
    Given an app supplies a button text color in its onboarding theme
    When the primary action is displayed
    Then its label uses that color on iOS and Android
    And the standard theme and themes that omit the color keep a white label
    And the status is "completed"

  Scenario: Announce onboarding progress in the app's language
    Given an app supplies a progress description for the current page and page count
    When assistive technology focuses the progress indicator on iOS or Android
    Then it announces the app-supplied description
    And flows that omit the description announce "Page 1 of 3" style English text
    And the status is "completed"

  Scenario: Describe page media to assistive technology
    Given an onboarding page supplies a media description
    When assistive technology focuses the page media on iOS or Android
    Then it announces that description
    And media without a description is hidden from assistive technology
    And the status is "completed"

Feature: Android onboarding support

  Scenario: Build Android support from the intended development hosts
    Given a contributor uses macOS or Linux
    When they build the Android onboarding library with the checked-in Gradle wrapper
    Then the Unix launcher is available without a Windows launcher
    And the status is "completed"

  Scenario: Integrate a native onboarding flow in an Android app
    Given an app targets Android API 23 or newer and uses Jetpack Compose
    When the app adds the onboarding-android library from a source checkout or the local Maven repository
    Then it can configure pages, themes, button titles, skipping, and completion behavior with Android-native APIs
    And page media accepts a Compose ImageVector, an Android drawable resource, or an Android Uri
    And the documented video resource URI uses the runtime application package without requiring BuildConfig generation
    And the existing Swift Package Manager product remains available for iOS apps
    And the status is "completed"

  Scenario: Preserve Android onboarding state
    Given an Android onboarding flow is visible
    When the activity is recreated after a configuration or process state change
    Then the selected onboarding page is restored when saved state is available
    And the default completion store keeps completed onboarding hidden using the caller-provided storage key
    And callers can inject a completion store for testing or custom persistence
    And the status is "completed"

  Scenario: Present Android onboarding media safely
    Given an Android onboarding page uses an ImageVector icon, drawable resource, or video Uri
    When the page becomes active
    Then the media fills the same tall portrait viewport used by the onboarding design
    And video playback is muted, loops, pauses while inactive, and releases resources when removed
    And drawable decoding and poster extraction do not block the UI thread
    And configuration-qualified drawables reload automatically after configuration or context changes
    And callers can increment a drawable resource theme version after mutating the same context theme in place
    And API 23 through 26 skips unbounded poster extraction and falls through to the player-rendered first frame
    And the status is "completed"

  Scenario: Detect Android visual regressions
    Given approved Android reference images for the onboarding flow
    When host-side screenshot validation runs on macOS or Linux
    Then the initial multi-page flow, single-page completion state, and completed gate content match their references
    And the status is "completed"

  Scenario: Consume the Android library from an older app toolchain
    Given an app builds with Kotlin 2.1 and Jetpack Compose 1.8
    When it adds the onboarding-android library
    Then the app compiles without upgrading its Kotlin compiler or standard library
    And the library does not raise the app's Compose or lifecycle versions
    And the status is "completed"

  Scenario: Install the Android library from JitPack
    Given a release tag has been pushed to the public repository
    When an app adds the JitPack repository and the com.github.Vadimkomis:onboarding coordinate
    Then Gradle resolves the Android library without a local Maven publication
    And the status is "in-progress"

Feature: Custom onboarding pages

  Scenario: Present a custom page inside the onboarding flow
    Given an app supplies page IDs and its own page content
    When a user enters or returns to the flow
    Then the flow opens on the requested page and announces progress through the remaining steps
    And the user can swipe or use the navigation controls while the app renders the active page
    And completion hands control back to the app
    And the status is "completed"
