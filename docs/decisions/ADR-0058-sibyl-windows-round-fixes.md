# ADR-0058: Sibyl's first Windows round — scoped transactions, lazy List rows, popover shadow, first frame before show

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

## Round 3: the live transcript past a thousand lines

The PC's item 6 (release build, live transcript to 1,168 lines) failed outright: frame
p50 62 ms and p95 695 ms at 1,054 lines, memory from 520 MB at 59 lines to 2,734 MB at
1,168 (about 2 MB a line; the pre-fix tester build ends near 2.5 GB too), typing queued
for 9 to 12 s, a tab switch 1.8 to 4.8 s, the UI thread at 79 % beside a 97 %-busy
non-UI, non-Whisper thread. Following the live edge itself passed, with one glitch: a line
that landed drew over the previous last row for a few seconds.

A host benchmark (1,000 appends into Sibyl's list shape, a spring `scrollTo` per line, six
animation frames each) reproduces both curves: 27 ms an append at 100 lines, 214 ms at 1,000; about 200 KB retained a line,
235 MB resident at 1,000 lines (debug host build). Sampling the late appends:

- **Every row ever realized stayed realized.** Rows are deferred when they come into the
  `ForEach` out of band, but a realized row that scrolled out of the band was marked
  deferred *with its subtree still attached*: no body ran for it again, but its nodes,
  backing views and text layouts stayed, 200 KB a line on the host (TextKit and the view
  tree; on the PC, DirectWrite layouts and Direct2D resources on top). Nothing ever freed
  them: the whole log was resident as views.
- **Every animation frame walked them all.** A spring `scrollTo` runs through
  `_ViewRoot.advanceAnimations`, which visits every node and then syncs backing views from
  the root; `_ListRowsPrimitive.refreshHighlight` collected every row's backing views on
  each sync to repaint selection colours, and a layout pass measured the first baseline of
  every realized `HStack`. All proportional to the rows kept, so proportional to the log.
- **The glitch:** `estimatedRowHeight` is the rounded mean of the realized rows and was
  re-applied to every deferred slot in each pass; when the mean moved by a point, every slot
  above the live edge moved, the realized rows below shifted by that times the deferred
  count, and the spring animated them while the new row was placed where it was: the two
  overlapped until the spring settled.

What changed (`Sources/SwiftUI/Lists.swift`, `Runtime.swift`):

- `_ViewNode.derealize()` takes a realized row back to the deferred state: the subtree
  goes (backing views out, `onDisappear`, measurements), `@State` cells stay, the next pass
  in band runs the body again (and `onAppear`), as a lazy stack does.
- `shouldRealize` judges a deferred row by the band and a realized one by the band plus a
  margin on each side (`keepRange`): beyond it the row de-realizes before the `ForEach`
  defers it. A pass without a body re-run (a scroll) does the same in `derealizeFarRows`.
  Headers and footers, rows whose selection tag differs from their id, and the row holding
  the first responder keep their bodies. Only `ForEach` elements are candidates: a sentinel
  row with an `.id` of its own keeps its real frame for `scrollTo`.
- Slots: a de-realized row's slot is its measured height (`slotHeights`, keyed by the
  `ForEach` element so the key survives the change of row node); a row never realized still
  follows the estimate. The rows above a growing transcript are all de-realized rows, so
  they never move when a line lands; the new row sits below the previous last one on every
  frame of the spring.
- `refreshHighlight` walks only the selected rows and the rows that left the selection.
- A deferred node ignores `update` (an observation registered while it had a body may still
  mark it stale).

After: a flat 25 to 29 ms an append without the scroll and 55 to 70 ms with the spring
`scrollTo` and its six animation frames, from 200 lines to 1,000; live views constant at
237 and one small deferred node a line; resident flat near 70 MB over 1,000 lines. (The
first version of the benchmark still read 125 KB a line of growth: `heap` at 300 and 800
lines showed it was all `CGColor`s, bridged strings and attribute enumerators left in the
benchmark's never-draining autorelease pool, the per-pass garbage of attributed-string
layout that an app's run loop drains on every event; a pool per append removed it.)
The PC's scale, 2 MB a line against the host's 200 KB, is the Win32 backend's: every layer
with content owns a DirectComposition surface at its pixel size
(`cd2d_comp_tree_surface_begin_draw`), and a transcript row's layers span the window's
width, so a kept row cost its surfaces (about 300 KB each at 1.5×) on top of its views
and DirectWrite layouts. A visual that leaves the scene gives its surface up at
`end_update`, so bounding the realized rows bounds the surfaces too. Not reproduced on the host: the 97 %-busy non-UI thread (the
benchmark has no second busy thread; Sibyl's capture, transcript writer and Whisper pump
are the candidates, and the round asks for its top frames).

Sibyl's side was read and left alone: `TranscriptStore` appends in O(1) (a suffix
window, no sort), `CombinedTranscriptView` copies the window and re-runs its `ForEach`
per change, which the deferred rows now make cheap; `TranscriptRow` styles its attributed
string only when realized.

### A closed window kept its frame clock running (CI after round 3)

The round-3 head was red on Linux and Windows: `SwiftUIDisplaySettlesTests` found
`CARuntime.hasPendingWork` true before it animated anything (`roots 0 links 1`). The link
belonged to the hosting root of a test earlier in the suite that closed its window with a
two-second spring still running: a `_ViewRoot` stopped its display link only when its
animations finished, so a window closed mid-animation kept the link `isRunning` for as long
as the root lived, and whether anything ticked it before the settle test ran depended on
the tests in between (the Mac suite and the lavapipe job happened to stay green; the round-3
commit itself changed nothing in this path).

Now a hosting root hears when its host leaves or returns to the screen
(`NSHostingRoot.hostVisibilityDidChange`, from `NSHostingView` on the window's
visibility change and on a window move): off screen it invalidates its display link and
keeps the animations' state; on return it starts the link again when any node still
animates, as `CARuntime.resumeAnimations` does for a layer tree. `detach()` invalidates
the link too. Beyond the tests this is the Windows behaviour one wants: a popover or sheet
closed mid-fade no longer keeps the frame timer and its surface commits going. Test:
`testAClosedWindowStopsTheRootsDisplayLink`; the settle assertions now print
`_pendingWorkDescription` when they fail.

## Round 4: the memory outside the List, the idle meter, the wheel and End

The PC's round 3 (df42a0a, release build, `APPKITWIN_TRACE_FRAMES=1`) passed the list
itself: frame times flat from 100 to 1,000 lines, 158 rows realized at 1,000, typing
immediate, tabs as fast as at 100. Four things stayed, and a fifth came with the numbers:

- Memory still grew about 3.5 MB a landed line, and Clear All (158 rows gone) released
  none of it: whatever grows is outside the List.
- The UI thread was 90–95 % busy in silence: the main window painted about 56 times a
  second, two 192×44 px dirty rects (the sidebar's two level meters at zero level), about
  10 ms each, of which Direct2D took 2.7 ms.
- A landed line was drawn over the previous last row, then about 17 px below it, half over
  it, until the spring finished (a different overlap from round 3's, which was fixed).
- A wheel notch moved about 10 pt; the PC's mouse is set to 3 lines a notch and expected
  about 57 pt. The first End stopped 20 rows short; a second press landed.
- "Production 62" was proposed 49 pt by its row and wrapped: a layout proposal, not the
  measure-against-ink gap of round 2 (the chip's ideal width is right).

### Every view owned a window-wide surface

The Win32 backend gives every scene node with content a DirectComposition surface at its
pixel size, and every layer with a delegate was a content node: `_appendNodes` counted a
delegate as content whether or not the view drew anything. So each transparent container
(the `_ContainerView` of every `VStack`/`HStack`/`ZStack`, the hosting view itself, the
scroll view and its clip view without a background, every plain `NSView` in between)
owned a surface the size of the view, and the list's document view, 1,100 pt wide and
19 pt taller per line, owned one the size of the whole document, recreated whole at each
new size: at 1.5× a 1,650 px wide surface growing 28 rows of pixels (190 KB) a line, 185
MB at 1,000 lines, torn down and made again every line, with the clip view's window-sized
surface redrawn on every scroll frame beside it. None of it belonged to any row, which is
why Clear All released nothing, and the host benchmark could not see it: the host backend's
reference compositor rasterises on demand and keeps no surfaces.

Now a layer's delegate counts as content only when it says it draws. A new hint protocol,
`_CALayerContentHinting`, lets a delegate declare `_layerDrawsNoContent`; `NSView`
answers it from `_drawsNoLayerContent`, true for a plain `NSView` that does not
`wantsUpdateLayer` (a subclass is content unless it says otherwise: `NSHostingView`,
`NSClipView` and `NSScrollView` without a background, and the SwiftUI `_ContainerView`
unless a decoration gave it a draw handler). Such a layer is a placement node with
children and no surface. And a content layer much larger than the
clip it is seen through (its parent chain's bounds, carried down through `_appendNodes` as
`parentClip`) gets no surface of its own size: `_partialRasterRect` keeps a raster
rectangle of twice the clip's size around the visible part, as a second node
(`"\(name).visible"`, `CALayer._nodeID(self, part: 2)`) translated to the rectangle's
origin, whose content version changes with the rectangle so a scroll beyond it redraws.
The rectangle moves only when the visible part leaves it, so a scroll within it costs
nothing, and the surface of a 28,000 px document is the size of two screens. `NSView.draw(_
layer:in:)` now draws the clip's bounding box, not the whole bounds, so a partial raster
costs the drawing of its own area (the `dirtyRect` a `draw(_:)` sees is that box).

In the Win32 commit, a node whose transform, opacity and clip are unchanged costs no
DirectComposition calls (`AppliedVisual` per node; a meter tick re-set every node of the
window before), and `APPKITWIN_TRACE_FRAMES=1` prints a line per scene commit that
creates a surface or changes the count, and once a second otherwise:
`win32 scene 'title': N nodes, V visuals placed, S surfaces M MB (largest W×H px name),
drew D, created C`. Memory that grows while that line is flat is not the surfaces.

Tests (`LayerSceneSurfaceTests`): a container `NSView` and the SwiftUI stacks of a
hosting view get no content node (one node, the size of the box they hold; the hosted
pixels equal the software rendering); a 300×3,000 document in a 100×100 scroll view
rasters a 150×150 region at the top, scrolling 30 pt within it rasters nothing, scrolling
to 1,500 moves the region there in one raster, and the pixels equal the software
rendering both times.

### The idle meter

Sibyl's `LevelMeter` is a gradient capsule under `.mask(alignment: .leading) {
Capsule().frame(width: width * level) }`, and `AppModel` writes `meter.level` on every
reading that differs as a float, which the meter's `normalized()` floor at 0.0001 does not
stop: silence is a stream of levels like 0.00003, each a body re-run. Each re-run cost the
port a `.mask` re-render: `_MaskPrimitive` rasterised the mask view on every
`didSyncBackingViews` into a WIC offscreen (two offscreens, `bitmapImageRepForCachingDisplay`
and `cacheDisplay`), and a layer with an image mask flattens: `_composeInBoundsSpace`
rasterised the layer and the mask again and combined them in software, then the surface
was redrawn. About 10 ms a meter at 56 a second: the 90 %.

Now a mask that is one filled shape (a `Shape` filled with one `Color`, no stroke, no
even-odd fill, nothing animating, nothing exiting) is a `CAShapeLayer` clip:
`_MaskPrimitive.simpleClipPath` reads the shape's `Path` in the mask's frame and installs it
as the masked layer's mask, which `_maskIsSimpleClip` already turned into a clip path, no
offscreens, and the shape layer is updated only when the `Path` changes (a level of
0.00003 gives the same empty path as 0). The fill's alpha becomes the shape layer's
opacity and the composite dims the clipped content by it, so a shape with the default
`Color.primary` fill (the label colour, 85 % black on macOS) still dims its content a
little, as the rasterised mask did. A mask that is anything else is still
rasterised, but only when its backing views' frames, its bounds, a `needsDisplay` or a
running animation changed since the last render. On the host the meter at a steady level
costs nothing a sync; `testSimpleShapeMaskIsAClipPath` checks the clip (pixels inside the
capsule red, beyond the level transparent, the corner clipped) and that a new level moves
it.

Sibyl's side, for ClockworksTech/Sibyl#5: `AppModel` should not write `meter.level` for a
change `normalized()` rounds away (compare the normalized values, or threshold at the
floor), so the meter's body does not run in silence at all; the port's change makes each
run cheap, the model's makes them stop.

### A row landing while the rows slide

Sibyl's timeline is a suffix window under `.animation(value:)` (the List's `.motion(...,
value: trigger)`): each landed line trims the front and appends, so every row moves up by
one under the spring while the new row is placed at its final frame. Round 3 fixed the
rows above moving while the new one did not; what the PC saw next was the inverse: the new
row placed at once where the previous last row still was (presented at its old frame, on
its way up), drawn on top of it, then half over it as the pack slid.

Now a row the list places for the first time while the row above it runs a frame
animation rides along it: `_ListRowsPrimitive.place` starts the new row's backing views
from where the lead row's old frame would have put them, animating to their final frame
with the lead's animation and start time (`ride(_:along:)`), so the pack moves as one. A
deferred row coming into the band is not new (it has a slot frame) and fills in where it
is. Test `testARowLandingDuringAnAnimatedPassSlidesInWithTheRows`: a 12-line trimmed list
under a 1 s linear animation lands a line; on each of five frames no two rows' text frames
overlap, and the landed row ends in the slot the last row had after starting below it.

### Three lines a notch, End on the first press

Windows scrolls `SPI_GETWHEELSCROLLLINES` lines a notch (default 3; `WHEEL_PAGESCROLL`
means a screen) and `SPI_GETWHEELSCROLLCHARS` sideways; the port sent one line a notch,
and a `List` left its scroll view's `verticalLineScroll` at the default 10 pt, so a notch
moved 10 pt where Windows moves three rows. `Win32WindowPolicy.wheelScroll(wheelDelta:
linesPerNotch:)` turns a `WM_MOUSEWHEEL` delta into lines (fractions of a notch from a
high-resolution wheel stay fractional) or, under `WHEEL_PAGESCROLL`, into pages;
`Win32Window` reads both settings once and again on `WM_SETTINGCHANGE`; the event carries
`_scrollsByPage`, and `NSScrollView.scrollWheel` multiplies a page event by the visible
height less the page scroll, as Page Down moves. A `List` sets its scroll view's line
scroll to its row pitch (the mean measured slot, as `NSTableView.tile` sets the row height
plus intercell spacing), leaving a value the app set alone.

End scrolled to the document's end as it was, and the rows it exposed then realized,
replaced their estimates and grew the document, 20 rows past the clip.
`NSScrollView.performSelectorAction` now lays out after the scroll and re-pins Home and
End to the document's edge until it stops moving, four rounds at most. Tests:
`testWheelDeltaScalesByTheUsersLinesPerNotch`, `testWheelNotchScrollsThreeRowsOfAList`
(19 pt rows, a notch is 57 pt, a page notch a page, an app-set 7 survives), and
`testEndReachesTheEndOfVaryingRowsOnTheFirstPress` (2,000 rows of one and three lines).

### Sibyl's side

- The meter write threshold above.
- "Production 62" at 49 pt: the chip row is an `HStack` the width of the header, and
  SwiftUI distributes a short width across the chips by flexibility, as the port does;
  the chip should refuse to wrap (`fixedSize(horizontal: true, vertical: false)` or
  `lineLimit(1)` with a `minimumScaleFactor`) or the row should scroll.
- The 0.8 rows a second drift with Auto-scroll off: the suffix window trims its front as
  lines land while the scroll offset stays, so the rows under the pointer move up; a
  view that is not following the live edge should keep the trimmed rows (or compensate
  the offset by the trimmed height). Not reproduced in the port's list, which keeps a
  row's slot where it is.
- The near-100 % non-UI thread is the Whisper pump (ggml worker), Sibyl's own.

### The popover's parent greyed (PC round 3 on df42a0a)

The popover itself passed on df42a0a (no band, no outline, the shadow hugging the body
and arrow, round 2's item 1 included). Two things beside it: the main window's title row
changed by 13 across its width while the popover was up, and a popover reopened after Esc
showed its complete first frame and then settled about 8 px upward over 350 ms with the
arrow tip fixed.

The grey: on Windows the popover HWND takes the focus, the parent resigns key, and the
title band, title, window buttons, toolbar and menu row all drew by `isKeyWindow`
(the band's 0.96 against 0.91 grey is the 13). On macOS a popover takes the keyboard while
its parent stays main and keeps its active title bar. Now the chrome draws by
`NSWindow._appearsActive`: key, or a child window (a popover) or the attached sheet is key
and visible; a child's `becomeKey`/`resignKey` repaints the parent's chrome
(`_chromeActivityDidChange`: the band above the content, the buttons, the toolbar, the
menu row). The application's active state is not the test, since no backend reports app
activation; a window of another application in front leaves no window of this one key.
Test: `ChildWindowActiveLookTests`.

The settle on reopen is not understood yet and is left for the round: the display-link
change keeps a hidden root's animations and resumes them on return, but a 350 ms motion
after a complete first frame looks like a new animation started by the reopened content
(a height measured after the first layout, with the body anchored at the arrow), not a
resumed one. Round 4 asks for the trace of that reopen.

## Round 5: the memory is not the scene, the meter's gradient, the empty mask

PC round 4 on 132e6d0 (release, `APPKITWIN_TRACE_FRAMES=1`): the wheel, End and Home, the
popover's reopen settle (gone) and the toolbar under the popover passed. Still open: the
process grew ~3.8 MB a line with the scene flat (454 nodes, 218 surfaces, 37 MB at 100,
500 and 1,000 lines; the largest surface the window's back buffer; Clear All freed
nothing); the UI thread stayed ~95 % busy with frame ticks of 14 ms at 60/s while the
paints inside them took under 0.1 ms; silence still painted the two meter rects 48 times
a second at 6.7 ms of Direct2D each (the Sibyl build had no `meter.level` threshold yet);
a pair of lines landing together put the second at its final slot while the rows slid;
End and Home each cost a 55 ms frame; the OS caption, the menu row and the sidebar
selection greyed under the popover; and new on 132e6d0: with no signal the meters drew
their whole gradient.

### The empty mask (regression, 132e6d0)

Round 4 made a one-shape `.mask` a `CAShapeLayer` clip. At level zero the capsule's path
is empty, and `CGContext.clip()` with an empty path clips nothing on every backend we
have: the Windows port's `clip(using:)` returned before clipping when `makeGeometry` gave
no geometry, and Apple's CoreGraphics leaves the clip alone too (the host test showed the
full fill at level 0 as well). The masked content then drew unmasked: the PC's meters at
rest showed the full gradient. `CALayer._applyMask` now clips to the empty rect when the
shape's path is empty, and the Windows `clip(using:)` does the same for a path with no
geometry. Test: `testSimpleShapeMaskIsAClipPath` samples five points across the meter at
level 0 (all under 0.05 alpha) besides the level-following cases.

### The meter's gradient

Each meter paint filled 256 one-pixel bands for its gradient (Direct2D: 256 brush colour
changes and fills, 6.7 ms for two 192×44 rects). `CGContext.drawLinearGradient` now
exists on the port's CoreGraphics: a `CGGradient` from colours and locations, drawn as a
Direct2D linear-gradient brush (one `ID2D1LinearGradientBrush` per draw, gamma 2.2, the
strip reaching the clip box when the options extend past the ends) and as a Cairo linear
pattern on Linux; the SwiftUI gradient fill calls it on every platform, Apple's included,
so the host draws what Windows draws. The mask primitive also no longer marks its
container for display when its own layout runs (round 4's `didLayout` did, redrawing
the gradient under a clip change that needed no redraw); the clip layer is kept across a
body run that leaves the level alone. The hosting view still draws the hierarchy once for
such a run (the host test's view count), left for the Sibyl-side threshold which stops the
body running at all.

### Where the 3.8 MB a line is not

The scene trace refuted surfaces (flat 37 MB). The host probe of the port's own
cross-platform core (900 appends into Sibyl's list shape, pinned clock, the frame tick
driven by hand) shows a tick costing 2.3–3.3 ms flat from 200 to 1,000 lines and the
process resident flat near 90 MB, about 15 KB a line. So neither the 14 ms ticks nor the
3.8 MB a line come from the layout, the layer scene or the paint; they come from what
only runs on the PC: Sibyl's own per-line work (whisper.cpp's per-segment buffers, the
search index, the transcript writer), the Win32 backend (DirectWrite layouts and glyph
caches, the UIA accessibility tree while an automation client such as the measuring tool
is attached, the per-frame `WM_NULL` ping and the tick's own bookkeeping), or the
allocator holding freed pages. Round 5 asks the PC for the split (heap against private
data, and which region grows between 500 and 1,000 lines) and for a stack of the UI
thread inside a tick; the host cannot measure either.

### Two rows landing at once

The second of two rows inserted in one pass was treated as a row the list had placed
before: `isNew` looked the row's node up in last pass's frames by `ObjectIdentifier`, and
an address freed since (a trimmed row's element) can come back as a new node's address,
so the row landed at its final frame while the rows above slid; one frame over the
previous last row, then a gap, then correct. `isNew` is now the element's own insertion
mark (`insertedThisPass && !hasLaidOut`). The PC's failure did not reproduce on the host
(the allocator differs), so this is the only platform-dependent path found, not a
confirmed cause. Tests: `testTwoRowsLandingInOneAnimatedPassSlideInWithTheRows`,
`testAPairLandingWhileAnotherPairSlidesKeepsThePack` (every frame: all rows shown, none
overlapping, one pitch apart).

### The caption, the menu row and the sidebar under the popover

Round 4 moved the package-drawn chrome to `_appearsActive`; the PC still saw the OS
caption, the menu bar row and the sidebar selection grey. The caption and the classic
`HMENU` bar are drawn by Windows from `WM_NCACTIVATE`: the popover HWND is owned by the
parent (`GWLP_HWNDPARENT`), and when it takes the activation the parent gets
`WM_NCACTIVATE(FALSE)`, which the window procedure passed to `DefWindowProc` unchanged.
Now a window losing activation to a window it owns answers `DefWindowProc` with TRUE
(`Win32WindowPolicy.nonClientActive`, the owner chain walked with `GW_OWNER`), and an owned
window's own `WM_ACTIVATE` lights its owners' frames on activation and dims them when the
activation leaves the family (`ownerFrameUpdates`). The sidebar: the SwiftUI `List`
highlight and the hosting environment's `controlActiveState` read `isKeyWindow`, and the
hosting view refreshed only on its own window's key notifications; both read
`_appearsActive` now, `NSWindow._activeAppearanceDidChangeNotification` is posted from
`_chromeActivityDidChange`, and `NSTableView`'s emphasis, `NSVisualEffectView`,
`NSGlassEffectView`, the title-bar accessory host and the macOS control look's
`isActive` follow it too. Tests: `ChildWindowActiveLookTests` (+3: the menu row's pixels,
the hosting environment, a `List` selection under a key child), `Win32WindowPolicyTests`
(+4). The Win32 window procedure change compiles only on Windows; it is unverified until
the PC round.

### Left for a later round

End and Home creating ~155 row surfaces in one 55 ms frame; the popover's cold text shape
of 57 ms on every open (a per-window DirectWrite cache); Settings' Remove dropping
rapid clicks and its window not resizing; the maximize/restore paints at 2,812 lines
(323 surfaces, 66 MB maximized) and the list keeping its top offset after a restore.

## Round 6: the mask under the spring, two lines out of order, the popover in place

PC round 5 (release build, d08ff77, Sibyl 2d0caea) passed the meters and the popover's
parent, and left four things: the two new rows still overlapping, the process heap
growing 3.6–3.9 MB a line, the UI thread's tick spent in layout (70 %), mask rendering
on the software rasteriser (24 %) and accessibility pushes (20 %), and the popover
opening with motion again.

### The meter's mask under the transcript's spring

A meter paint still took ~10 ms of Direct2D with only 1.9 ms in any shim call, with four
offscreen passes and four bitmap uploads per paint, and the WPR sample put a quarter of
the UI thread in `_MaskPrimitive.renderMask`: `Win32Offscreen.makeImage` through
`NSView.cacheDisplay`, on `D3D10Warp.dll`. So the meters' masks were being rasterised,
not clipped, during appends. The clip-path shortcut of round 5 stepped aside whenever the
mask's shape had a running animation, and the shape had one: a `withAnimation` anywhere
in a pass (the transcript's spring on every append) is the root's `transactionAnimation`,
which `effectiveAnimation` hands to every frame change in that pass, the capsule's
included. For the spring's whole duration, every tick re-rendered both meters through a
WIC render target (a software Direct2D device each time) and uploaded the result.

`simpleClipPath` now keeps the clip when the shape's running animations are `.frame` or
`.opacity` only: the path comes from the presented frame and the alpha from the presented
opacity, so it follows each tick; a scale or rotation still takes the raster, which draws
the presented transform. `LayerSceneSurfaceTests.testAnimatedShapeMaskStaysAClipPath`
animates a level under `withAnimation(.linear)` and checks the mask is a `CAShapeLayer`
with a growing path on each of four frames.

The spring reaching the capsule at all is the remaining fidelity gap: on macOS, a
`withAnimation` animates only the changes made inside its body, and the level bar would
not overshoot. `ownChangeAnimation` (round 1) scopes a node's own values this way;
`effectiveAnimation`, used for frames, still falls back to the root's transaction, because
a row whose text re-ran unanimated in the same pass as an animated trim must still slide
with the pack. A per-cause attribution is for a later round; the PC should say whether
the level bar visibly overshoots while lines land.

### Where the heap growth may come from

The PC's `!address` put the growth in ordinary small heap allocations (segment memory
1.86 → 4.06 GB over ~615 lines; the 23 large blocks, 753 MB, identical at 500 and 1,115
lines), with the compositor scene flat at 220 surfaces, and growth per line, not per
hour of silence. Lines land while someone speaks, and while someone speaks the meters
animate under each append's spring, so "per line" and "per second of rendered masks"
were the same measurement. Each rendered mask made a WIC bitmap, a software render
target and a readback buffer; freed, those still churn the NT heap, whose free-list walk
(`RtlpFindEntry`, 11.6 % inclusive) the sample also showed. With the clip kept under
animation none of that happens, so round 6 measures first: if the growth persists with
the masks clipped, it is something else and needs the UMDH diff the round-5 UAC prompt
cancelled.

### Two lines out of order

Reproduced on the host once the test did what Sibyl's two channels do. Sibyl inserts a
segment by its session offset (`insertIntoTimeline`), so the second channel's line can go
in *above* the line that landed a moment earlier, while that line is still riding the
trim's slide. The earlier line's slot does not change (one row trimmed above it, one
inserted above it), so it kept its old ride; the new line rode the row above's new, larger
slide, which put it on the very frame the earlier line still showed. Both drawn at one y,
then a fraction of a pitch apart until both settled: the PC's frames.

`_ListRowsPrimitive.place` now carries the ride down the pack: once a new row has ridden
the lead in a pass, every row placed below it rides too, unless `rides(_:along:)` finds it
already moving with the lead (same start, same offset). A second cause came out of the
same tests: a row moved *without* an animation while its `.frame` animation runs (an
unanimated append mid-slide) kept the running animation heading for the stale frame and
ended a row off. `_ViewNode.place(in:)` now shifts the running animation's from, to and
presented frame by the move's delta, as SwiftUI's additive animations do. Five tests in
`SwiftUIListLiveEdgeTests` check every frame for overlap and pitch and every row's final
slot: two lines in two changes in one frame and a few frames apart, a late line inserted
above the line just landed and above a riding line, and an unanimated line landing
mid-slide. Before the fix the out-of-order and unanimated ones failed on 127 frames.

### The popover in place

The popover opened 8 px into its anchor and slid out over ~130 ms: `_NSPopoverPop`'s own
pop-out, which round 4's build happened not to show. Apple's popover fades in with a
subtle scale and its content never appears offset, so the pop is now a fade in place: the
window sits at its placement frame from the first frame and `alphaValue` eases 0 → 1 over
the same duration; `retarget` moves the window straight to a new placement; `finish` runs
once and leaves the alpha at 1. `NSWindow.alphaValue` is stored and not yet applied by any
backend, so on the PC the popover appears in place at once, with no fade, until a window
opacity seam exists (a later round; `PopoverTests` cover the fade on the host).

### Sibyl's side

`ChannelMeter.displayDiffers` (Sibyl cb2a6fc on `claude/windows-round-fixes`): a reading
is assigned only when the bar would draw differently (a step of 1/512 of the dB scale, or
leaving or reaching the floor), so the noise floor's jitter at ~50 readings a second no
longer re-runs the meter bodies; the dB scale moved from `LevelMeter` to `ChannelMeter`.

### Left for a later round

The round-5 list, plus: a window opacity seam for the popover's fade; attributing frame
animations to the change that caused them (the level bar under the transcript's spring);
the popover's parent activating 404 ms and its toolbar 754 ms after an open from an
inactive window; the UMDH diff if the heap still grows with the masks clipped.

## Round 7: the frames nobody painted, the spring that reached the meter, what grows

PC round 6 (release build, e36d1f1, Sibyl cb2a6fc) passed the popover and saw the mask
rasteriser gone from the UI thread, and left: the heap still growing ~3.75 MB a line; a
meter paint still ~5.4 ms with 4.9 ms outside every shim counter; the meter freezing for
280–400 ms and jumping on every landing; the two rows still overlapping, the displaced one
stuck 16 px off its slot for ~280 ms before snapping; a 1 px list shift 280 ms after each
append; and, new, the Matrix view's bottom slots drawn with two lines each after a view
switch. The trace behind all of the motion complaints was the same: `animate … frame` on
the rows, the trailing spacer, the rows container and the meter's shape on every append,
and only the first and the last frame of each animation on screen.

### The frames nobody painted

Windows synthesises `WM_PAINT` (and `WM_TIMER`) only when the queue holds no posted
message. The frame tick itself is safe from that (a deadline the pump checks, round 1 of
ADR-0021), and every frame did tick: the animations reached their ends on time. But each
tick's fallout posts: the backing views' frame setters mark the window for layout, which
`Win32Window.requestLayout` posts as a message; the layout runs, invalidates and posts
again; the accessibility changes behind each flush post as well. For the length of a
spring the queue never emptied, no `WM_PAINT` was synthesised, and the window showed the
frame the spring began on and the one it ended on: the meter's freeze and jump, the
displaced row stuck mid-move, the 1 px shift when the scroll animation ended.

Two changes. The frame tick (`_CoreAnimationHost`) now presents every visible window
itself once the layer scenes are committed, through `NSWindow.displayIfNeeded`, which on
Win32 runs the posted layout and `UpdateWindow`: a frame is shown when it is made, not
when the queue happens to drain. And the pump paints any dirty window at least every
32 ms while it dispatches posted messages, so a stream of them from anything else cannot
hold a frame back either. Neither can be verified on the host (its backend paints
through the run loop); round 7 checks that the meter and the rows move every frame.

### The spring that reached the meter

With the frames painted, a second fault would have become visible: the trace showed
`animate _ShapeView frame` on the meter's capsule at every landing. `effectiveAnimation`,
which decides a frame change's animation, took the root's `transactionAnimation` first,
so a `withAnimation` anywhere in a pass animated every frame change in it; the level bar
would have followed the transcript's overshoot, which the meter's author rules out
("a level the signal never reached"). Round 1 scoped `ownChangeAnimation` (a node's own
offset and opacity) to the invalidation that explained the change; frames now follow the
same rule, with one refinement: the nearest *animated* invalidation on the node's path
wins (a row whose text re-ran plainly while the rows above it were trimmed under the
spring finds the trim's animated invalidation above it and slides with the pack); a path
with only plain invalidations takes no animation (the meter's capsule, re-run by a
reading); a path with none, moved by a sibling's animated change, takes the root's
transaction as before. `SwiftUIAnimationTests.testAPlainReadingBesideAnAnimatedAppendKeepsItsFrame`.

### The row at the same y

The remaining overlap frame is real and SwiftUI has it too: a late line inserted above the
line that landed a moment earlier is placed at its final frame while the row below has not
moved yet, so for one frame both are at one y. SwiftUI hides it because a view inserted
under an animation fades in (`.opacity` is the default transition); the port had no
default transition and drew the new row fully. `_ListRowsPrimitive` now gives a row
inserted under an animation the `.opacity` transition when it has none, so the pack's
slide reads as motion under a line fading in; a plain landing shows at once
(`testALineLandingUnderAnAnimationFadesIn`). The Matrix view's persistent doubled rows
after a view switch are not explained by this; the PC re-checks them with the frames
painted and, if they persist, sends the `APPKITWIN_TRACE=1` lines from the switch.

### What grows

The heap grew ~3.75 MB a line with the masks clipped, so the mask churn was not it. The
PC's `!address` counts ~60 new heap regions a line, about 64 KB each: something takes
~60 allocations of ~64 KB per landed line and keeps them. UMDH could not run (`+ust`
filled its trace database within 46 lines and dropped audio). Two things for round 7:
the frame trace prints live `_ViewNode`, `NSView` and `CALayer` counts once a second
(if those are flat, the growth is native: Direct2D or DirectWrite objects, the UI
Automation shim's tables, or the capture pipeline, which Sibyl owns); and a WPR heap
trace (`-heaptracingconfig` on the process, two minutes at ~500 lines) is the
authoritative answer and needs Evan at the PC.

### Left for a later round

Round 6's list; a window opacity seam for the popover's fade; the parent's activation lag
from an inactive window; the Matrix doubled rows if they survive painted frames.

## Round 8: the fade that reached no view, what the heap trace said, what each line costs

The PC's round 7 (56b0ba7 + cb2a6fc): paints during springs and the meter's spring fixed,
popover still in place. Left: the meter still held 150–230 ms once per landing with a
15–24 px drop after; a paired landing's first frame still showed both lines at one y,
fully drawn; the Matrix view after a switch showed a band of blank slots and two lines
drawn in each of the bottom slots, for 20 s and more; the heap grew ~3.7 MB a line while
the live counts stayed flat; and the `views` counter read 136k, which no app has.

### The counter

`NSView.init(frame:)` incremented `_liveCount` twice and `deinit` decremented once, so the
figure was live views plus every view ever made. Read as what it was, the PC's run created
~10.7k views a minute in steady state, ~5 per frame tick, with nothing but lines landing.
Fixed; round 8's trace reads live views.

### The fade that reached no view

Round 7 gave a row inserted under an animation the default `.opacity` transition on its
element node. The transition ran (`animate _IdentifiedView<TranscriptRow> transition`),
but a transition is applied to a view by `_DecorationPrimitive.applyPresentation`, and the
element node has no primitive: nothing read it, and the row was drawn opaque over the line
it displaced, as before. A backing view now carries the product of the transitions of the
wrapper nodes above it, up to the nearest ancestor with a view of its own
(`_ViewNode.inheritedTransitionAlpha`, applied in `syncFrames`; `_DecorationPrimitive`
multiplies it into its own alpha), and the pass that starts an insertion transition puts
that alpha on the views at once rather than at the first frame tick, which on the PC was
after the first paint. The live-edge test now asserts the row's `_TextView`s are below
half alpha before the first tick and opaque when the fade ends; it failed at 1.0 before the
fix, the PC's frame exactly.

### What the heap trace said

Evan ran the WPR heap trace over 94 lines. Outstanding at the end: 54 MB in 877k
allocations, against 266 MB of committed heap extents: the retained growth is heap
commit under churn, about five times the live bytes, not a live-object leak, and the
flat `_ViewNode`/`CALayer` counts agree. The churn by total bytes: 477 MB of
`std::vector` regrowth under `whisper_pcm_to_mel_with_state` (Sibyl's vendored
whisper.cpp 1.9.5; its FFT already uses the global sin/cos table, so the growing vector
is elsewhere in the mel path and wants the PC's full stack); 208 MB in 105 `AVAudioPCMBuffer`s
of ~2 MB each from Sibyl's whisper pump; 69 MB in 21k calls of this package's
`CATransform3D.rows`, the row arrays `CATransform3DConcat` and `CATransform3DInvert` built
for every layer's scene transform; 63 MB in a million small `AVAudioPCMBuffer`s from the
AVFAudio tap delivery. Of these, this round: `CATransform3DConcat` is written out in
the 16 products and `CATransform3DInvert` takes the closed form for affine matrices
(no array either way; the general 4×4 keeps the elimination); the pump allocates its two
PCM buffers once (Sibyl d5102c4). The tap's per-callback buffers and the mel vector are
listed for later. The caveat the PC gave stands: heap tracing turns the low-fragmentation
heap off and slowed the UI ~20×, so the traced window understates steady-state growth.

### The Matrix columns

A host test (`SwiftUIListMatrixSwitchTests`, four cases) rebuilds Sibyl's matrix: a model
switching from a 400-line combined list to a `GeometryReader` → horizontal `ScrollView` →
`HStack` of two columns, each a header over a `ScrollViewReader`/`List` with sentinels,
`ForEach` of the last 120 lines in wrapping rows, `.defaultScrollAnchor(.bottom)` and a
`scrollTo` on appear, with the switch alone, the scroll before the first pass, a resize in
the switch turn and a short log. After the switch, a few frames later and after four
appends it asserts the realized rows' views are in document order without overlap or
holes, the visible rect is filled from its top, the list's height is the end of its
slots, every view sits in a slot and the window's pixels equal a forced full repaint
(scroll-by-copy runs in host Core too). The layout holds on the host: the overprint did
not reproduce. What the test did catch: `defaultScrollAnchor(.bottom, for: .sizeChanges)`
compared the clip origin with the old end only when the document shrank; the clip view
had clamped it to the new end already, so the column read as scrolled away and the shrink
was taken off twice, leaving each column a trimmed row above its newest line for good
(`_ScrollConfiguredPrimitive.applyAnchor` now takes the smaller of the two ends as "at the
end"). For the PC, `_ListRowsPrimitive.slotMismatches()` prints a `list slot check:` line
under `APPKITWIN_TRACE` whenever a realized row's view lies outside its slot or above the
row before it, a view in the list belongs to no row, or the slots do not add up to the
list's height: lines while the doubled rows show mean a layout fault only Windows
triggers (DirectWrite heights changing between passes); none means the views are right
and the composition is stale, and the suspect is then the Win32 layer scene's per-layer
surfaces and visual offsets around a switch that creates 138 surfaces in one commit
(`win32 scene` lines). `APPKITWIN_FULL_LAYOUT=1` separates a skipped placement from both.

### What each line cost

A host test (`ListAppendCostTests`) appends ten lines into a 100-line and a 600-line
transcript list at its live edge and counts the pass, not the clock: measurements that
missed their memo, placements, views created, root layouts. Before: 1,932 measures, 663
placements and 15 new views per line at 100 lines (1,365 / 474 / 15 at 600). The cost
followed the realized rows, not the total, which is why the PC saw it grow from 80 to
450 lines: at 100 lines every row is realized, at 600 about seventy are, and on the PC the
band holds two to three hundred. Three causes:

- **Every realized row re-ran its body for every line.** The List's body re-runs for the
  model change, and `reconcile` kept a forced child's body only for an equal `Text`; every
  other row re-ran, re-made its stack and frame primitives and was measured again, on the
  PC through DirectWrite. SwiftUI compares a view's stored properties when its parent
  re-runs and skips the body of a view whose inputs did not change; `_sameViewValue`
  (`ViewEquality.swift`) does that for composite views and the `.id` wrapper: `Equatable`
  members by `==`, objects by identity, structs, tuples, optionals and arrays member by
  member; a closure, a non-`Equatable` enum or any `DynamicProperty` counts as changed, so
  such a view re-runs as before.
- **Throwaway views on every re-run.** Primitives built their views eagerly and then only
  handed their values to the attached primitive: each List body re-run made and dropped an
  `NSScrollView`, its clip view and scroller, the document container, a `_ListView` and
  the reader's container. That is the PC's five views per frame tick, and each raised UI
  Automation structure events. `_ScrollPrimitive`, `_ListRowsPrimitive` and
  `_ScrollViewReaderPrimitive` now make their views when attached.
- **`_ListView.draw` filled a separator for every row on every paint**, O(lines) per fade
  frame; it now finds the rows in the dirty rect by binary search.

After: 51 measures, 36 placements and 3 views per line at both 100 and 600 lines; the test
bounds those absolutely and asserts no growth. Still O(total lines) per line and left
alone: boxing and reconciling every `ForEach` element, `rowEntries`/`rowValues` and the
separator diff (18 ms at 600 lines on the host, 32–40 at 2,000), and `advanceAnimations`
visiting every node each tick (1 ms at 600). A `scrollTo` that invalidated the layout
instead of re-running the reader's content would save the second List body re-run per
line but exposed a stale List size memo when `place` realizes rows at heights other than
the estimate (the list measured 6,794 while its slots ended at 6,843); that belongs with
realization and is listed for later.

### Left for a later round

The Matrix overprint if `list slot check` stays silent (then the Win32 scene); the O(total)
per-line work above; the keep margin (realized rows reach ~70 at the live edge on the
host, more on the PC's taller window); the tap's per-callback `AVAudioPCMBuffer`s and the
mel vector (Sibyl); round 6's list.

## Round 9: the slots that did not add up, the rows a row low

The PC's round 8 (8483392 + d5102c4): a landed line costs ~60 ms whatever the line count
(round 7: 100–170 ms twice per line by 450), the meter no longer holds, a paired landing's
new line starts at ~15 % alpha and no frame shows two opaque lines at one y, private
bytes ~0.3 MB a line (3.7 before), views ≈ layers and flat. Still there: the Matrix
doubling, now with `list slot check` lines (a layout fault, not stale composition) that
`APPKITWIN_FULL_LAYOUT=1` removes; a `slots end at N, the list is M tall` line on every
Combined Log append, about a point; the 1 px jitter 50 ms after each landing; the Matrix
landing at ~2× the Combined Log's; a view switch keeping ~70 MB; view nodes +1.3 a line.

### The slots that did not add up

A list's height comes from `sizeThatFits`, memoised; its rows' slots come from `place`.
Rows realized or de-realized between the two (the band moves when the clip view follows the
live edge, and a settle pass places without measuring again) measure differently from their
estimate, so the document was about a point taller than its rows: the live edge sat a point
high and corrected a frame later, the PC's 1 px jitter on every landing, and the matrix
columns reported the mismatch on every append. `_ListRowsPrimitive.place` now compares its
slot end with the rect it was given and, on a mismatch it has not reported before, asks
for a measurement (`invalidateMeasurement`), which the root's settle loop answers in the
same layout with the rows as they now are; the same mismatch twice is left alone so a list
that cannot agree does not loop. With the two in step, `ScrollViewProxy.scrollTo` no longer
re-runs the reader's content (every `ForEach` element boxed and reconciled again per line)
and asks for a layout pass instead, which the stale height had blocked in round 8: a landed
line now costs 39 measures and 33 placements (51 / 36 in round 8).

### The rows a row low

The PC's `list slot check` lines said the matrix columns' last kept rows sat exactly one
row pitch below their slots and stayed there for a hundred landings while the rows moved up
under them, and `APPKITWIN_FULL_LAYOUT=1` (no skips) cured it. The host reproduced it once
the test had the trigger: a list placed in a taller rect than it was measured for. The
list's measurement is memoised by width alone (the scroll view proposes no height), so a
maximize places it from the memo in a taller rect, the band grows, and `place` realizes
rows that `sizeThatFits` had left as slots. In that one pass `nodes` was collected before
the realization, so the row placed is still the `ForEach` element (the `.id` wrapper), which
gets `hasLaidOut`; from the next pass on the list places the leaf below it and only passes
through the element, whose `needsSync` stays false. Every later skipping sync
(`syncBackingViews`/`syncFrames(skipsClean:)`) returned early at that element and the
leaf's `_TextView` was never synced again, until the row was de-realized. `_ViewNode.place`
now marks the ancestors of a placed node as needing a sync up to the first that already
does (normally its parent, placed in the same pass), so the skipping sync reaches every
placed node whatever path placed it. Nine matrix tests, the maximize case failing before
the fix (rows 25–32 one pitch low) and passing after. On the PC the parked rows were the
last ones, so what realized them in `place` there is inferred (the live-edge scroll, or the
re-measure the mismatch now asks for); `APPKITWIN_TRACE` prints `list realized row N in
place (not in sizeThatFits)` when it happens.

### The point the check was wrong by, and the pixel the rows were

The PC's round 9 came back with the matrix clean (zero `list slot check: row` lines through
a switch, a maximize and a restore; `list realized row N in place` fired at both, so the
Windows trigger is the one the host found) but with `slots end at N, the list is M tall` on
every Combined Log append, M − N = 1.04, and the 1 px jitter still there. The check was
wrong by the point: it compared the last slot's bottom with the list view's height, and the
list is legitimately one separator taller than its last slot. It now compares the slot end
the placement recorded, gap included, and stays quiet while the list node's own frame
animates (the `.animation` on the List, which the view lags by design). The 0.04 was the
jitter: a transcript row's text measures 20.037 on the PC, the rows' fractions summed into
a document 0.037 taller than its rows, and the clip view following the live edge sat at a
fractional origin for a pass, so every row drew a pixel high for a frame after each landing.
Rows, slots and the document are now whole points (`_ListRowsPrimitive.wholeHeight`: a row's
measured height rounded up), as SwiftUI lays text out. The full host suite, the pixel suites
included, passes unchanged.

### The two ends of a list

Round 10 on the PC: slot check and matrix clean; the jitter still there, now located. On
every landing the clip view's origin was set twice, N and then N − 1 a frame later. Two
targets: the live-edge anchor scrolls to the document's end, Sibyl's `scrollTo` of the bottom
sentinel with a bottom anchor scrolls to the sentinel's own bottom, and the list put a
separator's point after its last row, so the two differed by one. Separators lie between
rows: the last row has no gap after it now, in `sizeThatFits`, in `place` and in a deferred
last slot, and a list ends where its last row does, so both targets are the same point. The
full host suite passes unchanged.

### Left for a later round

The Combined Log switch (~2.3 s) and Home (~1.2 s) at ~490 lines: one layout of a long
list's first screen, a round of its own. The Matrix landing at ~2× the Combined Log's (two
columns, each a list; the per-line work is per list). The ~70 MB a view switch keeps
(committed heap under the switch's 136 new surfaces and views). View nodes +1.3 a line:
the deferred rows' element nodes, by design one per line. The mel `std::vector` stack
(Sibyl; the PC doubts the attribution). The luminance shimmer 200–500 ms after a landing.

## What the PC's baseline run settled

The PC ran the same 2,812-line session on main (ce704c5) beside round 1 (d5f4546), debug
builds, in the round checklist's numbering:

- **Text selection (checklist 7) predates this branch.** `.textSelection(.enabled)` selects
  nothing on Windows in either build: click, Shift-click, Ctrl+A, a drag across row text and a
  double-click on a word do nothing in the Chat log and the Combined Log. A pre-existing gap
  of the port (the modifier is not wired to a selectable text view on Windows), tracked apart
  from this round.
- **Lazy rows (checklist 5).** The baseline froze 50 to 60 s (97 s CPU, 695 MB to 1,508 MB)
  before the Chat log's rows appeared; round 1 took about 4.5 s CPU for the same session.
- **The wheel (checklist 5).** The baseline moved about 3 rows per 10 notches in both
  directions, End did nothing, and the overlay scroller's thumb was a sliver: the slow wheel
  and the missing paging keys predate the branch; round 1 added the asymmetry (up about 20
  rows per 10 notches, down 4), which round 2 addresses.
- **Chips (checklist 4).** "Production 1407" wraps onto two lines in the baseline too: the
  measure-against-ink gap is older than this branch.
- Noted, not investigated: the baseline froze about 13 s when capture stopped with three
  lines in the log.

## Verification

- Host: `SwiftUIAnimationTests.testWithAnimationElsewhereDoesNotAnimateAnUnrelatedChange`,
  `SwiftUIListLazyRowsTests` (4), `SwiftUIListLazyScrollTests` (3: wheel notches keep their
  scroll and cost at most 6 passes in 40, Page Down/End/Page Up/Home on a selection-less
  list, the view trace's measurement-against-ink line), `PopoverTests` (19, geometry and pixel
  tests updated), `Win32WindowPolicyTests.testOnlyShadowedWindowsTakeRoundedCorners`,
  `EverydayControlsTests.testProgressViewHostsTheIndicator`; the full host suite passes.
- Host, round 3: `SwiftUIListLiveEdgeTests` (3: 300 appends keep the realized rows under
  250 with the last 50 appends no slower than the first 50, a landed line leaves the rows
  above it in place on every spring frame, scrolling back realizes de-realized rows at a
  document height within 2 pt); `SwiftUIListLazyRowsTests` and `SwiftUIListLazyScrollTests`
  pass unchanged.
- Host, round 4: `LayerSceneSurfaceTests` (4: container views and SwiftUI stacks get no
  content node, a tall document rasters only around the visible part and keeps it over a
  small scroll, a shape mask is a clip path that follows the level),
  `SwiftUIListLiveEdgeTests.testARowLandingDuringAnAnimatedPassSlidesInWithTheRows`,
  `SwiftUIListLazyScrollTests` (+2: End on varying rows in one press, a notch is three
  rows), `Win32WindowPolicyTests.testWheelDeltaScalesByTheUsersLinesPerNotch`,
  `ChildWindowActiveLookTests`; the full host suite passes (1,308 tests).
- Host, round 5: `LayerSceneSurfaceTests.testSimpleShapeMaskIsAClipPath` (level 0 shows
  nothing at five points; the clip layer survives an unchanged level), `GradientTests`,
  `SwiftUIEffectsTests` and `LegacyUITests` over the new `drawLinearGradient`,
  `SwiftUIListLiveEdgeTests` (+2: two rows landing in one pass, a pair landing while
  another slides), `ChildWindowActiveLookTests` (+3), `Win32WindowPolicyTests` (+4); the
  full host suite passes; the Cairo gradient path in the Linux container.
- Host, round 6: `LayerSceneSurfaceTests.testAnimatedShapeMaskStaysAClipPath` (the clip
  path follows a `withAnimation` level on four frames), `SwiftUIListLiveEdgeTests` (+5: two
  changes in one frame and frames apart, a late line above the one just landed and above a
  riding line, an unanimated line mid-slide; 127 frame failures before the fix),
  `PopoverTests` (the fade in place, closing mid-fade); the full host suite passes
  (1,325 tests).
- Host, round 7: `SwiftUIAnimationTests.testAPlainReadingBesideAnAnimatedAppendKeepsItsFrame`
  (a reading's frame change in the pass of an animated append runs no animation; the
  rows still slide), `SwiftUIListLiveEdgeTests.testALineLandingUnderAnAnimationFadesIn`;
  the live-edge, animation, popover and surface suites pass; the full host suite passes
  (1,327 tests, 0 failures). The frame presentation on Win32 compiles and shows only on the PC.
- Host, round 8: `SwiftUIListLiveEdgeTests.testALineLandingUnderAnAnimationFadesIn` now
  asserts the row's views are below half alpha before the first tick (1.0 before the fix);
  `ListAppendCostTests` (51 measures, 36 placements, 3 views a line at 100 and at 600
  lines; 1,932 / 663 / 15 before; a changed row still re-runs);
  `SwiftUIListMatrixSwitchTests` (four cases: Sibyl's matrix after a switch with 400 lines,
  the scroll before the first pass, a resize in the switch turn, a short log; all four
  failed on the anchor bug before the fix); the full host suite passes (1,333 tests, 0 failures). The
  transform and counter changes have no Windows-only path.
- Host, round 9: `SwiftUIListMatrixSwitchTests` (nine cases; `testLandingsAfterTheWindowIsMaximized`
  reproduced the parked rows: rows 25–32 one pitch low before the fix), `ListAppendCostTests`
  (39 measures, 33 placements a line, flat from 100 to 600 lines), the live-edge, lazy,
  scroll and animation suites; the full host suite passes (1,337 tests, 0 failures).
  With the slot check corrected and whole-point rows: 1,337 tests, 0 failures again.
  Without the gap after a list's last row: 1,337 tests, 0 failures again.
- Windows PC rounds 9–11 (92fb19e, ac0e6d7, 777e975 + Sibyl d5102c4, release): the matrix
  clean through a switch at ~300 lines, a maximize and a restore, both columns on their
  newest line (zero `list slot check: row` lines; `list realized row N in place` fires at the
  switch and the maximize, harmless now); a landing ~60 ms whatever the line count, the meter
  free; private bytes ~0.3 MB a line; the slot check silent over a whole run; and in round 11
  the first row band at a constant offset in all 265 changed frames with the clip origin set
  once per append (round 10: 54 of 267 frames a pixel high, the origin set twice). The
  deferred items are the ones under "Left for a later round" above.
- Windows PC round 1: items 1, 3 (menus) and 8 passed; round 2 checks the popover
  rectangle, the log's wheel and keys, and brings the `APPKITWIN_TRACE_VIEWS` lines for the
  switch label and the chips; round 3 re-runs item 6 (live transcript to 1,000 lines: frame
  times, memory per line, the live-edge overlap, the busy thread's frames); round 4
  re-runs it for the surface trace, the idle paint rate, the landing row, the wheel and
  End; round 5 checks the meters at rest, the silence paint cost, paired appends, the
  caption, menu row and sidebar under the popover, and asks for the memory split and a
  tick's stack.
