# ADR-0056: Sibyl's first Windows round — scoped transactions, lazy List rows, popover shadow, first frame before show

Date: 2026-12-02. Status: accepted; awaiting the Windows PC round.

## Context

Evan ran Sibyl (ClockworksTech/Sibyl, main 87bb301) from the tester bundle of ADR-0055 on
the Windows PC and reported eight things. Reproduced on the macOS host backend where the
port's own behaviour was at fault, read in the code where only Windows shows it:

| # | Report | Owner | Cause | Change |
|---|--------|-------|-------|--------|
| 1 | Audio meter's peak-hold line jumps to random positions as it falls | port | `withAnimation` set one `transactionAnimation` on the root for the whole pass; Sibyl scrolls to every new transcript line under a spring, and the meter's unrelated `offset` change in the same pass took the spring (overshoot, then a retargeted spring from mid-flight). A plain change also left a running animation of the same property in place. | A node's own value changes (a decoration's offset, opacity, scale, rotation) take the animation of the invalidation that explains its re-run: the nearest `.animation(_:value:)` scope, else the transaction recorded on the node (or an ancestor) by `setNeedsUpdate`; a `withAnimation` elsewhere in the pass no longer reaches it. A plain change ends a running animation of that property and lands. Frame animations (`place`) keep the root-wide transaction: siblings pushed by an animated insertion still move with it. |
| 2 | Popover under the matrix's ellipsis button has a "weird transparent shadow" | port | `_NSPopoverWindow` was a transparent borderless window with `hasShadow`; on Windows the DWM shadow follows the HWND rectangle (body plus the arrow strip), so a rectangular shadow showed under the transparent strip beside the arrow. | `hasShadow = false`; the frame view draws a soft shadow around its outline inside a 14 pt band (`_NSPopoverPlacement.shadowMargin`) added around body and arrow. Body, arrow tip and anchor keep their screen positions; the window, band included, stays on screen. Where the window system has no transparency (X11, `opaqueBacking`) the band is 0 and nothing changes. |
| 3 | "Mute transcription" label clipped by the switch | port, not reproduced | On the host the grouped-form row lays out as 274 pt with the label at 116 pt and the switch at 236: nothing overlaps. Windows text metrics (Segoe UI through DirectWrite) must put the label's measured width and its drawn width apart, or the `NSSwitch` beside it wider than its intrinsic size. | No code change; the PC round reports the frames (`APPKITWIN_TRACE=1` view frames for `_SwiftUISwitchRow`, its label and its switch) so the next round can fix the right measurement. |
| 4 | A one-frame white rectangle the size of a dropdown menu before it opens | port (Win32) | `show()` called `ShowWindow` before the first frame was presented; DWM composed the shadow-framed (WS_THICKFRAME) pop-up for a frame with nothing of ours in it, and the frame's default fill is white in the light theme. | When the HWND is not yet visible, `show()` draws and presents the whole first frame (`paint(pixels:)`, the WM_PAINT path without BeginPaint) and validates the client area before `ShowWindow`. Compiles only on Windows; verified by the PC round. |
| 5 | Post-show "Label speakers" and double-height channel chips clipped top and bottom | port, not reproduced | Host: chips are 20 pt tall in a 20 pt horizontal scroll view, one line each; "Label speakers" is the same grouped-form switch row as 3. macOS keeps the chips on one line in a horizontal `ScrollView` (they do not wrap). "Double height" means the chip's caption text wrapped onto two lines on Windows while the scroll view kept the one-line height it measured: a measurement/placement disagreement under Windows text metrics. | No code change; the PC round reports the chip's `_TextView` frames and the scroll view's height. |
| 6, 8 | Loading a long chat history slows the app; the live transcript slows as text is logged | port | `List` was not lazy: every row's body ran at first render (3,000 rows: 19 s in a debug host build) and again for every appended line (1 ms per row). | `ForEach` elements that supply a `List`'s rows directly are *deferred* until they come within two screens of the visible rows: the node exists (so identity, `scrollTo` and selection by `ForEach` id work) with no body, primitive or backing views, and the list sizes it by the mean realized row height. Rows are realized in the list's `sizeThatFits`/`place` (the body runs there), the clip view's bounds change invalidates the list's measurement when deferred rows enter the band, and `scrollTo` on a deferred row scrolls to its estimated slot and again after the pass that realizes it. Lists of a few dozen rows are realized whole, as before. |
| 7 | Post-show loading indicator spans the full width | port | `ProgressView("Reading the session…")` (automatic style, no value) made an indeterminate bar with the label above it. | Automatic style with no value is a spinner with its label beneath, both centred, as on macOS; with a value it stays a bar with the label above. |

Sibyl side (ClockworksTech/Sibyl, branch `claude/windows-round-fixes`): the post-show
window built the report off the main actor but normalised every message for search on it
(`ShowReportSearch.index`), a main-thread stall proportional to the session; the index is now
built in the same detached task. Sibyl's `scrollToLive` and the meter need no change once
the port scopes transactions.

## Consequences

- Scoping is per invalidation, not per state change as in SwiftUI: a node invalidated
  twice in one pass, once under `withAnimation`, animates. Two views observing different
  parts of one model behave as on macOS; one body reading both does not, since
  Observation fires its change handler once per registration.
- A deferred row's selection value is its `ForEach` id until it is realized: a tag set
  below a wrapper (`Row().tag(x).contextMenu { }`) is not seen on rows thousands of points
  off screen. Select All on such a list would include ids rather than tags for those rows.
- Rows realized on scroll may differ from the estimate and shift the document height; the
  scroll position is kept, so the shift is felt only as the scroller's knob resizing.
- The popover window is 28 pt wider and taller than its content plus arrow; tests that
  read its frame account for `_NSPopoverPlacement.shadowMargin`.

## Verification

- Host: `SwiftUIAnimationTests.testWithAnimationElsewhereDoesNotAnimateAnUnrelatedChange`,
  `SwiftUIListLazyRowsTests` (4), `PopoverTests` (19, geometry and pixel tests updated),
  `EverydayControlsTests.testProgressViewHostsTheIndicator`; the full host suite passes.
- Windows PC round: the eight items above, with frames for 3 and 5.
