# FlightTimeCalculator — Swift 5 → Swift 6 Migration Review

## Review: Swift 5 → Swift 6 migration

> **Migration status: Completed.** All findings below were applied and verified. `build-for-testing` and `xcodebuild test` now both succeed, including the 4 unit tests and the UI launch test.

First, the good news: the **app target is already on Swift 6.0** (`SWIFT_VERSION = 6.0`, effective Swift 6 language mode) and `xcodebuild build` succeeds with no concurrency warnings. So this isn't a code-compilation migration — the real work is in the **test targets**, plus adopting Swift 6 idioms.

At review time this was verified by building:

- `build` → `** BUILD SUCCEEDED **` (only app-icon asset warnings)
- `build-for-testing` → `** TEST BUILD FAILED **` (deployment-target mismatch, below)

---

### FlightTimeCalculator.xcodeproj/project.pbxproj

**Lines 487/496, 509/518, 530/539, 551/560: Test targets are still Swift 5.0 and use a lower deployment target than the app.**

**Status: Completed** — both test targets now use `SWIFT_VERSION = 6.0` and `IPHONEOS_DEPLOYMENT_TARGET = 17.6`.

This is the actual blocker. `RECOMMENDED_IPHONEOS_DEPLOYMENT_TARGET` resolved to `17.0`, but the app target is `17.6`, so the test bundle couldn't import the app module:

```
error: compiling for iOS 17.0, but module 'FlightTimeCalculator' has a minimum deployment target of iOS 17.6
```

Unit tests (`FlightTimeCalculatorTests`) and UI tests (`FlightTimeCalculatorUITests`), Debug and Release, all need:

```diff
- SWIFT_VERSION = 5.0;
+ SWIFT_VERSION = 6.0;

- IPHONEOS_DEPLOYMENT_TARGET = "$(RECOMMENDED_IPHONEOS_DEPLOYMENT_TARGET)";
+ IPHONEOS_DEPLOYMENT_TARGET = 17.6;
```

(Setting the test deployment up to `17.6` is also the cleanest fix for the mismatch; keeping `$(RECOMMENDED...)` will break again whenever Xcode's recommended value drifts below the app.)

---

### ViewModel/FlightTimesViewModel.swift

**Lines 10–12: Consider migrating `ObservableObject`/`@Published` to `@Observable`.**

**Status: Completed** — migrated to `@MainActor @Observable` with a plain `var pilotTimes`.

The `@MainActor` annotation is already correct and is what makes this file Swift 6-safe. But `ObservableObject` is the legacy pattern; `@Observable` removes `@Published` and works with plain `@State`.

```swift
// Before
@MainActor
final class FlightTimesViewModel: ObservableObject {
    @Published var pilotTimes = [...]
}

// After
@MainActor
@Observable
final class FlightTimesViewModel {
    var pilotTimes = [...]
}
```

If you keep `ObservableObject`, add `import Combine` explicitly (per SwiftUI guidance, it's no longer guaranteed to be re-exported).

**Lines 52–62: `NumbersOnly` is dead code and is a Swift 6 concurrency liability.**

**Status: Completed** — the `NumbersOnly` class was deleted.

It's marked "not being used" and is a non-`@MainActor` class with mutable `@Published` state. Delete it — if it's ever referenced from a view under Swift 6 you'll get actor-isolation/Sendable diagnostics.

```swift
// Delete the entire NumbersOnly class.
```

**Lines 14–49: `calculateTimes` duplicates `ThreePilotFlightCalc` in `Calculate.swift`.**

**Status: Completed** — `calculateTimes` now delegates to `ThreePilotFlightCalc` instead of reimplementing the rounding logic.

Two copies of the same rounding logic will drift. Have the view model call the existing calculator instead of reimplementing it (and add a unit test — see the test file note).

---

### Views/ButtonView.swift

**Lines 18–34: `validTime` is a computed property with side effects.**

**Status: Completed** — replaced with `private func validate() -> Bool`.

Reading it mutates four pieces of state (`alertText`, `showAlert`, `timeInput`, `isFocused`). It works only because it's currently read from the button action. Any future read from `body` will trigger "Modifying state during view update". Make it an explicit function:

```swift
// Before
private var validTime: Bool { /* mutates state, returns Bool */ }

// After
private func validate() -> Bool {
    if timeInput.isEmpty {
        alertText = "Please enter your flight time."
        showAlert = true
        isFocused = true
        return false
    }
    guard (Double(timeInput) ?? 0) < 100.0 else {
        alertText = "Please enter a time less than 99.9"
        showAlert = true
        timeInput = ""
        isFocused = true
        return false
    }
    return true
}
```

Then `if !validate() { return }`.

**Line 47 and line 59: `cornerRadius()` is deprecated.**

**Status: Completed** — both usages now use `.clipShape(.rect(cornerRadius: 10))`.

```swift
// Before
.cornerRadius(10)

// After
.clipShape(.rect(cornerRadius: 10))
```

**Line 13: Migrate `@ObservedObject` once the view model is `@Observable`.**

**Status: Completed** — now declared as `let flightTimes: FlightTimesViewModel`.

```swift
// Before
@ObservedObject var flightTimes: FlightTimesViewModel

// After
let flightTimes: FlightTimesViewModel   // @Observable tracks reads automatically
```

---

### Views/TimeInputView.swift

**Lines 12–13, 62–63: The alert is dead — it can never appear.**

**Status: Completed** — the unused `showAlert`/`alertText` state and the `.alert(...)` modifier were removed.

`showAlert` is never set to `true` and `alertText` is never assigned in this view (the working alert lives in `ButtonView`). Remove the two `@State` properties and the `.alert(...)` modifier, or wire them up intentionally.

**Lines 27–51: The `onChange` filter can leave invalid text.**

**Status: Completed** — replaced with a single-pass `sanitize(_:)` helper that enforces the rules and fixes the `1..2` → `1..` bug.

When `isValidNumber` fails it rewrites `timeInput`, but the subsequent checks still inspect the original `newValue`. Typing `1..2` ends up as `1..` (double dot retained). Refilter the corrected value once instead of chaining raw-string checks:

```swift
.onChange(of: timeInput) { _, newValue in
    let sanitized = sanitize(newValue)
    if sanitized != newValue {
        timeInput = sanitized
    }
}
```

**Line 21: Give the `TextField` an accessibility label.**

**Status: Completed** — added `.accessibilityLabel("Flight time")`.

The only label is the placeholder `" 0.0"`, which VoiceOver reads as a value, not a purpose.

```swift
TextField(" 0.0", text: $timeInput)
    .accessibilityLabel("Flight time")
```

**Line 64: The airplane `Image` is decorative — hide it from VoiceOver.**

**Status: Completed** — added `.accessibilityHidden(true)`.

```swift
Image(systemName: "airplane")
    .font(.title2)
    .accessibilityHidden(true)
```

---

### ContentView.swift

**Line 15: Migrate `@StateObject` to `@State` (with `@Observable`).**

**Status: Completed** — now `@State private var flightTime = FlightTimesViewModel()`.

```swift
// Before
@StateObject var flightTime = FlightTimesViewModel()

// After
@State private var flightTime = FlightTimesViewModel()
```

Also mark `@State var timeInput` (line 12) and `@FocusState var isFocused` (line 13) `private` — they're local view state. Neither is a Swift 6 error, but they're the modern convention.

**Status: Completed** — both properties are now `private`.

**Lines 27–29 + App file lines 21–36: Replace the UIKit keyboard-dismissal hack with `@FocusState`.**

**Status: Completed** — `dismissKeyboard()` and the `#if canImport(UIKit)` extension were removed; callers now set `isFocused = false`.

`dismissKeyboard()` traverses `UIApplication.shared.connectedScenes` and `isKeyWindow`, which is fragile and UIKit-dependent. You already have `isFocused` in scope, and `TimeInputView`/`ButtonView` receive it as `@FocusState.Binding`, so the whole extension can go:

```swift
// ContentView
.onTapGesture { isFocused = false }

// TimeInputView "Done" button
Button("Done") { isFocused = false }

// After that, delete this from FlightTimeCalculatorApp.swift:
// extension View { func dismissKeyboard() { ... } }
```

This also removes the `#if canImport(UIKit)` block from `FlightTimeCalculatorApp.swift` entirely.

---

### Views/FlightTimeView.swift

**Lines 23–73: Three near-identical `GridRow`s and direct index access.**

**Status: Completed** — replaced the three duplicated rows with a single `ForEach` over `pilotTimes`.

This is fine today because `pilotTimes` always has exactly three elements, but `pilotTimes[0...2]` will crash if that invariant ever changes, and the repeated rows are hard to maintain. Iterating also gives you free VoiceOver grouping:

```swift
ForEach(Array(flightTimes.pilotTimes.enumerated()), id: \.element.id) { index, pilot in
    GridRow {
        Text("Pilot \(index + 1):")
        Text(pilot.pic)
        Text(pilot.sic)
        Text(pilot.crew)
    }
}
```

(Also note line 12 will become `let flightTimes:` rather than `@ObservedObject` after the `@Observable` migration.)

---

### Calculate.swift / Pilot.swift

**Calculate.swift lines 10–122: Pure value types, already `Sendable`, no Swift 6 concerns.** `ThreePilotFlightCalc` and `FourPilotTimeCalc` also duplicate their rounding loops — worth extracting a shared helper when you touch them. `FourPilotTimeCalc` isn't referenced anywhere yet.

**Status: No change required** — already Swift 6-safe. The optional shared-helper refactor was not performed.

**Pilot.swift: Already correct for Swift 6.** `Pilot` is an immutable `Sendable` struct, and `MockData`'s static `let`s are safe.

**Status: No change required** — already Swift 6-safe.

---

### FlightTimeCalculatorTests/FlightTimeCalculatorTests.swift

**Line 13: The only unit test is empty.** The `Calculate.swift` rounding logic is the app's core behavior (and easy to get wrong), so this is the ideal place to lock in the Swift 6 migration. Example:

**Status: Completed** — added tests for the three-pilot split, zero flight time, total reconciliation, and ViewModel defaults. All pass.

```swift
@Test("Three pilots split 5.5 evenly")
func threePilots() {
    let result = ThreePilotFlightCalc().calculateFlightTime(flightTime: 5.5)
    #expect(result == ("1.9", "1.8", "1.8"))
}
```

(The empty test also currently has no body, which will trigger an "unused result"/no-op review comment.)

---

### Summary

1. **High — Tests won't build:** Unit and UI test targets are still `SWIFT_VERSION = 5.0` and target iOS 17.0, while the app module requires 17.6. Set both to Swift 6.0 and iOS 17.6. This is the actual migration blocker. — **Status: Completed**
2. **Medium — Delete `NumbersOnly`:** Dead code and an unisolated mutable `ObservableObject`, exactly the pattern Swift 6 rejects. — **Status: Completed**
3. **Medium — Migrate to `@Observable`:** Convert `FlightTimesViewModel`, then `@StateObject`/`@ObservedObject` → `@State`/plain property. Removes the last legacy data-flow pattern. — **Status: Completed**
4. **Medium — De-side-effect `ButtonView.validTime`:** Convert to `validate() -> Bool` so validation can never mutate state during `body` evaluation. — **Status: Completed**
5. **Medium — Fix `TimeInputView` input filtering:** The alert is unreachable and `1..2` → `1..` slips through; refilter the corrected value once. — **Status: Completed**
6. **Low — Modern API:** Replace `.cornerRadius(10)` with `.clipShape(.rect(cornerRadius: 10))`; drop the UIKit `dismissKeyboard()` in favor of `isFocused = false`. — **Status: Completed**
7. **Low — Accessibility:** Add a label to the flight-time `TextField` and hide the decorative airplane image. — **Status: Completed**
8. **Low — Tests:** Fill in `FlightTimeCalculatorTests` to lock in the calculation behavior before/after the migration. — **Status: Completed**
