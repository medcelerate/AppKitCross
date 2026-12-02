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

## Round 2: what the PC round found, and what changed

The PC round (2560×1440 at 100 %, light theme, debug build for the layout items) passed 1,
3 and 8, failed 2 and 4 (3 and 5 of the table above, which do reproduce there), found the
post-show load responsive but its log nearly unscrollable downwards (5), and asked for frames
with origins.

| Report | Finding | Change |
|--------|---------|--------|
| Popover (2) | The soft shadow is right, but the HWND still cast a rectangular system shadow and a faint rounded outline under the arrow: with `hasShadow` off the window had `DWMNCRP_DISABLED` but kept `DWMWCP_ROUND`, and Windows 11 gives every rounded top-level window the shadow and border along with the corners. | `Win32WindowPolicy.roundsCorners`: a window takes DWM's rounded corners only when it also wants the shadow; a shadowless window draws its own shape (the popover body is rounded by its frame view) with square DWM corners. |
| Switch label and chips (3, 5) | Both reproduce: the "Mute transcription" field is 108 × 20 (text measured 104 + the cell's 4) with the switch 8 pt after it, yet the text draws about 2 px past its rect and wraps the last glyph; "Production 62" is laid out 79 wide at one line and draws as two (36 pt tall). The trace carries sizes only, and the host cannot run DirectWrite. The two paths differ (the field measures and draws through an `IDWriteTextLayout`, the chip through the TextKit layer over glyph runs), so the gap is in what DirectWrite measures against what Direct2D draws, not in one caller. | Not fixed here. `APPKITWIN_TRACE_VIEWS=1` logs, on every click, the view tree under the clicked view's grandparent with frames in the window, and for every text field and SwiftUI text its font, measured width, the width it is laid out at, the line count there, and the width of the ink the same drawing leaves in an offscreen bitmap (`NSView._inkWidth`). Those numbers say which side is short, and by how much, for the fix. |
| Post-show log (5) | Wheel-down moved a few rows for ten notches, bursts almost nothing; End and Page Down did nothing. On the host the scroll position is never reset, but every notch cost a full layout pass (a quarter of a second in a debug build for 2,800 rows): `visibleRect` was converted through the view hierarchy for every row in both the measure and the place pass, the `ForEach` matched its 2,800 identified children by a linear search each (quadratic), and the band's edge met a new deferred row at every notch. Under a Win32 pump that is a pass per wheel message, with the paint and the next messages behind it. End and Page Down reached nothing: a list without a selection took no focus and the scroll view answered no paging command. | The band is read once per pass (`refreshBand`), kept children are matched through a dictionary by id, and a scroll triggers a pass only when a deferred row comes within half the margin of the visible rows (the pass then realizes the whole band): 40 notches cost 2 passes on the host, 0.35 s against 10 s before. `_ListView` accepts first responder whether or not it has a selection, as `NSTableView` does, and sends Page Up/Down, Home and End through the key bindings; `NSScrollView` answers `pageDown:`, `pageUp:`, `scrollPageDown:`, `scrollPageUp:`, `scrollToBeginningOfDocument:`, `scrollToEndOfDocument:` and the move-to-document/line commands when its document is taller than the clip. End lands within one estimated row of the end: the rows it exposes realize in the pass it triggers and move the end by the estimate's error. |

Also from the round: the Linux and Windows test builds need `import Observation` where a
test declares an `@Observable` model (Apple's SDK re-exports it, corelibs does not). Open
after this round, for the next one: the overlay scroller of a long log never shows long
enough to drag on a PC with a mouse (`NSScroller.preferredScrollerStyle` is overlay for
SwiftUI content on every platform), and a 125-line session took over a second to switch to
its chat log in the debug build (a frame trace is asked for).

## Verification

- Host: `SwiftUIAnimationTests.testWithAnimationElsewhereDoesNotAnimateAnUnrelatedChange`,
  `SwiftUIListLazyRowsTests` (4), `SwiftUIListLazyScrollTests` (3: wheel notches keep their
  scroll and cost at most 6 passes in 40, Page Down/End/Page Up/Home on a selection-less
  list, the view trace's measurement-against-ink line), `PopoverTests` (19, geometry and pixel
  tests updated), `Win32WindowPolicyTests.testOnlyShadowedWindowsTakeRoundedCorners`,
  `EverydayControlsTests.testProgressViewHostsTheIndicator`; the full host suite passes.
- Windows PC round 1: items 1, 3 (menus) and 8 passed; round 2 checks the popover
  rectangle, the log's wheel and keys, and brings the `APPKITWIN_TRACE_VIEWS` lines for the
  switch label and the chips.
