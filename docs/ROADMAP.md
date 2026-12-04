# Roadmap

Milestones are ordered so that each one produces something runnable. "Done" criteria
are concrete and testable.

## Status at a glance (2026-11-10)

| Milestone | State |
|---|---|
| M0 Foundation | done |
| M1 Window and drawing | done, verified on Windows |
| M2 Collection, grid and box views | first version (ADR-0020): `NSCollectionView` with `NSCollectionViewFlowLayout` (wrapping lines, section insets, headers and footers that can pin, collapsible sections, the `NSCollectionViewDelegateFlowLayout` metrics, vertical and horizontal) and `NSCollectionViewGridLayout` (equal cells, column and row caps, striped rows), `NSCollectionViewLayout`/`NSCollectionViewLayoutAttributes`/the invalidation contexts, `NSCollectionViewItem` reuse through `register`/`makeItem`, supplementary views through `makeSupplementaryView`, `reloadData`/insert/delete/move/reload inside `performBatchUpdates` (the visible items and the selection follow their elements), single and multiple selection with Cmd and Shift, arrows, Home/End and Cmd-A, `isSelectable`/`allowsEmptySelection`, highlight state, `scrollToItems`, `backgroundColors`/`backgroundView`; `NSGridView`/`NSGridRow`/`NSGridColumn`/`NSGridCell` over Auto Layout tracks (sized to content or fixed, spacing and paddings, placements, baseline rows, merged cells, hidden rows and columns); `NSBox` (primary/secondary/custom/separator/old-style, the six title positions, border and fill, content view margins, `isTransparent`); accessibility: the collection view is an AXGrid of selectable item groups (UIA Selection/SelectionItem, AT-SPI list with selectable states), the box an AXGroup; Layout Demo tabs `collection`, `grid` and `box`; `CollectionViewTests` (15); drag and drop and animated updates (ADR-0041): items drag through `NSView.beginDraggingSession` from pasteboard writers or the legacy `writeItemsAt` path (whole selection, `draggingImageComponents`, source masks, `willBeginAt`/`endedAt`, legacy file promises), drops on and between items with `validateDrop`/`acceptDrop` (index-path and single-section index forms, retargeting), the `.asDropTarget` highlight and the inter-item gap indicator, flow and grid `layoutAttributesForDropTarget(at:)`/`layoutAttributesForInterItemGap(before:)`, animated `performBatchUpdates` and diffable `apply` (fades for inserts and deletes, slides for moves, through `initialLayoutAttributesForAppearingItem`/`finalLayoutAttributesForDisappearingItem`), layout archiving, legacy `frameForItem`/`newItem`; Layout Demo collection tab (reorder, drop well, Animate); `CollectionViewDragDropTests` (13); awaiting verification on the Windows PC; not yet: the compositional layout, the legacy `content` display mode, `NSFilePromiseProvider`/`Receiver`, AppKit's justified flow lines |
| M2 Controls and text | done, verified on Windows; field editor (NSText/NSTextView) on main; input methods (ADR-0047, 2026-11-18, awaiting PC verification with a Japanese and a Korean IME): `NSTextInputContext` and `NSView.inputContext` real, activation following the key window's first responder, composition drawn as macOS does (clause underlines, thick for the converting clause), the Text Services Framework on Windows (`ITextStoreACP` in `CTextServices`, IMM32 as the fallback), text-input-v3 on Wayland and XIM (ibus, fcitx5) on X11, `TextInputMethodTests` (13) and `X11InputMethodTests`; menu pop-ups (`NSMenu.popUp`, `popUpContextMenu`, `NSView.menu` on right click) and `NSPopUpButton` drawn by the package in non-activating windows; drag and drop (`beginDraggingSession`, `registerForDraggedTypes`, the NSDraggingDestination messages; ADR-0011) within the application and with other applications: OLE on Windows, XDND on X11 (tested end to end in the container against a second X client), the Wayland data device; the same selection machinery gives Linux its system clipboard; the Win32, X11 and Wayland event pumps service the main dispatch queue and RunLoop timers (DispatchQueue.main, @MainActor hops, Timer); `NSTableView` (view-based rows made for the visible rect and recycled on scroll, `NSTableColumn`/`NSTableHeaderView`/`NSTableHeaderCell`/`NSTableCellView`/`NSTableRowView`, header sorting through `sortDescriptorPrototype`, single/multiple selection with Cmd and Shift, arrows and Cmd-A, alternating rows, grid, column autoresizing, the header tiled by `NSScrollView`) and `NSSegmentedControl`/`NSSegmentedCell` (selectOne/selectAny/momentary tracking, labels and images, distributions, keyboard), both on the Layout Demo's Table tab; `NSComboBox`/`NSComboBoxCell` (its own items or a data source, completion while typing, the list in a borderless non-activating window over an `NSTableView` tracked through `NSApplication.sendEvent` like the menus, Down opens it and Up/Down/Return/Escape drive it, the combo box notifications and delegate) and `NSOutlineView` (a tree over the table's row model answering the outline data source and delegate, disclosure buttons in the row views and indentation by level, expand/collapse with the item notifications, insert/remove/move/reload, autosaved expansion, Left/Right with Option for the subtree, drag and drop through the outline data source, everything mirrored right to left) on the Layout Demo's Combo and Outline tabs; SwiftUI `OutlineGroup`, `DisclosureGroup` and `List(_:children:)`; accessibility: AXComboBox with the list as an AXList, AXOutline rows with their disclosure level and expanded state (the ExpandCollapse pattern on UIA, EXPANDABLE/EXPANDED on AT-SPI); 2026-11-10, awaiting Windows verification; the everyday controls (ADR-0021): `NSSearchField`/`NSSearchFieldCell` (search and cancel buttons, centred placeholder, recents menu from a template with autosave, `sendsWholeSearchString`/`sendsSearchStringImmediately`, Escape clears), `NSDatePicker`/`NSDatePickerCell` (textual and stepper styles laid out from the locale's pattern for the element flags, min/max, locale, calendar and time zone, the delegate's validation, and the graphical calendar-and-clock style with range mode), `NSProgressIndicator` (bar and spinner, determinate and indeterminate on a display link, `controlSize`, `observedProgress`), `NSLevelIndicator`/`NSLevelIndicatorCell` (relevancy, continuous and discrete capacity, rating; warning and critical colours, tiered levels, tick marks, editable), `NSStepper`/`NSStepperCell` (autorepeat, wraps, increment), `NSPathControl`/`NSPathCell`/`NSPathControlItem`/`NSPathComponentCell` (standard and pop-up styles, clicked item, double action, "Choose…" through `NSOpenPanel`) and `NSTokenField`/`NSTokenFieldCell` (tokens from the tokenizing character set, keyboard selection and deletion, delegate completions in a pop-up list, token menus, rounded, squared and plain styles); SwiftUI's `ProgressView` hosts the real indicator, `Stepper` and `DatePicker` are new; Layout Demo tabs `controls` and `date`; `EverydayControlsTests` (25) |
| M3a DXGI swap chain | done, verified on Windows (PR #1); windows presented through a swap chain or DirectComposition are created with `WS_EX_NOREDIRECTIONBITMAP` (2026-11-10, awaiting Windows verification); HDR (ADR-0016): on a monitor in HDR mode the chain is `R16G16B16A16_FLOAT` scRGB and frames are scaled by the SDR white level, `NSScreen`'s `maximumExtendedDynamicRangeColorComponentValue`/`maximumPotential…`/`maximumReference…` report the headroom, an `.rgba16Float` `MTKView` chain is presented as scRGB (2026-11-10, awaiting verification on the RTX 2070 PC) |
| M3b Frameless glass window | done, verified on Windows (PR #2: custom frame, DWM backdrop, DirectComposition swap chain); borderless windows get a DWM drop shadow (`WS_THICKFRAME` as the frame to extend, no border line, removed for `hasShadow == false`; 2026-11-10, awaiting Windows verification); `fullSizeContentView` windows show Windows caption buttons at the top-right (ADR-0022: minimise/maximise/close with Fluent glyphs, hover and pressed fills, red close, reported as `HTMINBUTTON`/`HTMAXBUTTON`/`HTCLOSE` so Windows 11 shows snap layouts; the unified toolbar starts at the left; macOS and Linux keep the traffic lights; 2026-11-10, awaiting Windows verification) |
| M4 Core Animation | done, verified on Windows; native layer hosting (ADR-0005) with DirectComposition visuals in PR #5, verified on Windows; 3D transforms with perspective render in the software compositor too (Cairo on Linux, the Direct2D canvas on Windows windows without composition, the host backend): projective layers are rasterised and drawn through a mesh of affine cells, hit-testing inverts the projection (2026-11-10, `LayerPerspectiveTests`) |
| M5 Auto Layout and controllers | done, verified on Windows |
| M6 SwiftUI hosting seam | done (tests on macOS; nothing visible to verify) |
| M7 Metal | done, verified on an RTX 2070 (D3D12 backend merged in PR #3; MSL → HLSL translations compiled through the shim's HLSL compiler by `MetalD3D12DeviceTests` on Windows; `MTKView` presents through a flip-model DXGI composition swap chain on DirectComposition-hosted windows, with `MetalD3D12ParityTests` comparing clears, uploads, blits, fills and a presented frame against the reference device); Linux Vulkan backend (ADR-0012): device, queues, buffers, textures, blits, compute, render pipelines with depth, stencil and blending, and `MTKView` presentation on X11 and Wayland through a `VkSwapchainKHR` on a native surface under the view (a child X window, a Wayland subsurface: `PlatformWindow.makePresentationSurface`, `MTLVulkanSwapChain`), with FIFO vsync (`displaySyncEnabled` picks MAILBOX/IMMEDIATE where offered), re-creation on resize and scale changes, and the readback path as the fallback for formats a surface refuses and for devices that cannot present; all verified on lavapipe in the container (`tools/linux/run.sh` and `run-wayland.sh` capture the Metal tab on both backends and count the presented clear colour's pixels), with `MetalVulkanParityTests` comparing clears, uploads, blits, fills and a presented frame against the reference device byte for byte and `MetalVulkanPresentationTests` checking the window's own pixels under Xvfb (and the path under sway); end to end (ADR-0042, 2026-11-17): hiding the view or an ancestor and moves without a resize take the native surface along even when no frame is drawn, Apple's three drawing modes (a paused view no longer draws on window paints), and `HelloWindow --metal-selftest` compares a presented frame against the reference device, through the swap chain under Xvfb in CI and the readback path headless; hand-run screenshots of the Metal tab on X11 and Wayland in `docs/screenshots/` |
| M8 Linux | done for X11 and Wayland: HelloWindow renders under Xvfb and under a headless sway (screenshots in README), 98/98 tests pass in the `swift:6.2-noble` container |
| M8 Wayland client-side decorations | first version (ADR-0015): xdg-decoration negotiated, server-side when granted; otherwise (and always under Mutter) the package decorates: a 28pt title band drawn by `NSWindow` with its standard buttons (the `fullSizeContentView` traffic lights reused, wired to `performClose:`/`performMiniaturize:`/`performZoom:`) and the title in the window's appearance, shadow margin and rounded corners by the backend, `xdg_surface.set_window_geometry` so the compositor places and sizes the frame, drag to move and 8 resize edges through `xdg_toplevel.move`/`.resize` with matching cursors, double-click to zoom, `styleMask` honoured (borderless and pop-ups get nothing, `fullSizeContentView` keeps the content under the band), maximised/tiled/full-screen states drop the margin; `ClientSideDecorationTests` (mode, geometry, hit-testing, band drawing) on every platform; `run-wayland.sh` screenshots it under sway and checks a compositor resize lands on the frame |
| M9 CoreText and the text system | done on all three platforms: CoreText module (ADR-0007) with Pango/HarfBuzz and DirectWrite engines (PR #7, DrawGlyphRun parity in PR #8); NSTextStorage/NSLayoutManager/NSTextContainer over CTTypesetter, NSTextView on them; 98/98 tests on macOS, Linux and Windows |
| M10 SwiftUI | first version on main (ADR-0010): View/ViewBuilder, State/Binding/ObservedObject/StateObject/Environment, node-tree runtime over the M6 hosting seam, proposal-based layout (stacks, Spacer, frame, padding), Text through the text system, AppKit-backed Button/TextField/Toggle/Slider/Image/ScrollView, shapes, decorations, App/WindowGroup, representables; 17 SwiftUI tests, HelloWindow `--swiftui` demo (Controls, Navigation and Presentation tabs); withAnimation/.animation/transitions and the animatable modifiers interpolate on the display link; NavigationStack/NavigationLink/navigationDestination with a path binding, TabView with tabItem/tag, Picker (segmented, radio group), sheets over NSWindow.beginSheet, alerts over NSAlert; GeometryReader, @AppStorage/@SceneStorage over UserDefaults, @FocusState with focused(_:) and onSubmit; Picker menu style over NSPopUpButton, Menu (nested, toggles, dividers), contextMenu; List selection (single/set bindings, mouse with Cmd/Shift, arrows, Cmd-A) over the list row model; Table (TableColumn, widths, selection, sortOrder) over `NSTableView` with cells hosted as SwiftUI views, segmented Picker and the TabView bar over `NSSegmentedControl`; onDrag/onDrop/DropDelegate over the AppKit dragging session; App scenes install the standard menu bar (app, File, Edit, View, Window, Help) with `.commands` (CommandMenu, CommandGroup before/after/replacing the standard placements, `.keyboardShortcut` on items) and a Settings scene opened from the app menu's Settings… (Cmd-,); the AGENTS.md validation gaps (ADR-0049, 2026-11-18): `SecureField` over an `NSSecureTextField` that now masks on every backend (bullets in the cell and in a secure field editor that never copies the text out), `onReceive`, `DynamicViewContent` with `onDelete` (Delete / Edit > Delete on selected `List` rows) and `remove(atOffsets:)`/`move(fromOffsets:toOffset:)`, ranged `lineLimit` and `reservesSpace`, `TextField(axis: .vertical)` growing with its text, every `Section` initialiser with header rows in `List`, and `#Preview`/`@Previewable` through the package's own dependency-free compiler plugin (bodies type-check, nothing renders); `SwiftUIPortGapsTests` (10); Cat Age Calculator ports with no shims |
| M12 Gestures | first version: `NSGestureRecognizer` with the click, pan, press, magnification and rotation recognizers (hand-written; the window feeds the hit view's and its ancestors' recognizers before the view, `delays*` withhold events while a recognizer tracks, delegate veto and `_actionHandler` for hosts), gesture `NSEvent`s (magnify, rotate, swipe, beginGesture/endGesture, smartMagnify) dispatched to the view under the pointer; SwiftUI `Gesture` with TapGesture, LongPressGesture, DragGesture, MagnifyGesture/MagnificationGesture, RotateGesture/RotationGesture, `onChanged`/`onEnded`/`map`, `.gesture`/`.highPriorityGesture`/`.simultaneousGesture`/`.onLongPressGesture`; platforms: Windows WM_GESTURE on touch screens (zoom, rotate, pan as precise scroll with phases, two-finger tap as smart magnify) and Ctrl+wheel as a magnify gesture (how precision touchpads report pinch), X11 XInput 2.4 pinch/swipe gestures (libXi, selected when the server speaks 2.4), Wayland `zwp_pointer_gestures_v1` pinch/swipe; HelloWindow: pinch resizes the canvas circle, rotate turns its needle, SwiftUI demo "Gestures" tab; `GestureRecognizerTests`, `SwiftUIGestureTests` |
| M13 Right-to-left layout | first version: `NSApplication.userInterfaceLayoutDirection` from `APPKITWIN_LAYOUT_DIRECTION`, the macOS defaults keys or the locale's language; views inherit the direction from their superview and the application (`NSView.userInterfaceLayoutDirection`); the layout engine resolves leading and trailing per item's direction, so Auto Layout, anchors, VFL, layout guides and `NSStackView` mirror; cells draw natural-aligned text flush right and the layout manager follows a paragraph's base writing direction; SwiftUI's `layoutDirection` environment (set from the hosting view's direction, or with `.environment(\.layoutDirection, .rightToLeft)`) mirrors HStack order, leading/trailing alignments in VStack, ZStack, frame, overlay and background, padding edges, and natural text alignment; verified on the Windows machine (Layout Demo form and the SwiftUI demo mirror); `NSTableView` columns run right to left (`rect(ofColumn:)`, `column(at:)`, header hit-testing, resize edges and grid lines follow the direction); not yet mirrored: views placed with absolute frames (as on macOS); `RightToLeftTests`, `TableViewTests.testColumnsMirrorInRightToLeft` |
| M10 Combine | done: `Sources/Combine` ports OpenCombine 0.14.0 under Apple's module name (ADR-0008), plus Merge/CombineLatest and `collect(.byTime/.byTimeOrCount)` (`Publishers.CollectByTime`) which upstream lacks; `Optional.Publisher`/`Result.Publisher` under Apple's names; audited against Apple's Combine and Foundation interfaces, only the KVO publishers (`NSObject.KeyValueObservingPublisher`, need the ObjC runtime) absent; Combine tests pass on macOS (Apple's Combine) and Linux (the port) |
| M15 Colour and font panels | first version (ADR-0031): `NSColorPanel` and `NSFontPanel` drawn by the package on every backend (wheel, gray/RGB/CMYK/HSB sliders with fields and hex, colour lists, crayons, opacity, accessory view, favourite swatches in the user defaults; family/typeface/size lists over a preview with `validModesForFontPanel`), `changeColor:`/`changeFont:` through the responder chain to `NSTextView` (rich-text selections, typing attributes, the font manager following the selection), `NSFontManager` conversions, the Font menu and collections, `NSColorWell` (three styles, activation, pull-down, colour drag and drop, AXColorWell), `NSColorList` (built-in lists, files), `NSFontDescriptor` matching and `NSFontCollection` over CoreText (`CTFontManagerCopyAvailableFontFamilyNames`, face enumeration), `NSColor` on the pasteboard, SwiftUI `ColorPicker`, the Windows `ChooseColor` dialog behind `APPKITWIN_COLOR_PANEL=native`; Layout Demo Panels tab, `PanelsTests` (13 tests); awaiting verification on the Windows PC |
| M10 Combine | done: `Sources/Combine` ports OpenCombine 0.14.0 under Apple's module name (ADR-0008), plus Merge/CombineLatest which upstream lacks; 17 Combine tests pass on macOS (Apple's Combine) and Linux (the port); Windows by reading only |
| M11 Accessibility | first version (ADR-0013): the NSAccessibility protocol answers on views, windows and the application (roles, labels, values, screen frames, parent/children with ignored plain views, focus, press/increment/decrement/showMenu actions, the `setAccessibility...` overrides, `NSAccessibility.post`), SwiftUI's accessibilityLabel/Value/Hidden/Identifier/Hint modifiers, one snapshot-tree seam to the platform window; Windows: UI Automation through the `CUIAutomation` shim (fragment providers on the HWND answering WM_GETOBJECT, Invoke/Toggle/Value/RangeValue/Selection/SelectionItem/Text patterns, focus/property/structure events), verified on the Windows machine with UI Automation clients (tree, rectangles on a 150% monitor, Invoke/Toggle/RangeValue/Value and SelectionItem on table rows all act; focus, toggle-state, value and text-changed events arrive while tabbing and typing, `tools/windows/uia-events.ps1`), Narrator itself not run (the remote session cannot hear it); tabs of an `NSTabView` and segments of an `NSSegmentedControl` are elements of their own (TabItem / radio-button items), the native Win32 menu bar's own UIA proxy refuses ExpandCollapse (menus open by mouse or Alt); Linux: AT-SPI2 over D-Bus (`AtspiBridge`: Accessible, Application, Component, Action, Value, Text, EditableText, events), `tools/linux/run.sh` runs an accessibility bus under Xvfb and `atspi-probe.py` walks and drives HelloWindow's tree; tests: 11 host-backend `AccessibilityTests`, `UIAutomationTests` (Windows) and `AtspiTests` (Linux with a bus), skipped elsewhere; follow-ups (2026-11-10): menus in the tree (NSMenu/NSMenuItem as AXMenuBar/AXMenu/AXMenuItem with title, enabled, check mark, key equivalent and submenu; press performs or opens; an open menu's window is a live AXMenu whose highlighted item is focused, with menu opened/closed events; the application lists the menu bar, which AT-SPI shows next to the windows while Win32 keeps the system's MenuBar proxy of the HMENU), `NSPopUpButton` expandable with its open menu's items as children that press/pick choose, SwiftUI Slider/Picker labels and Slider step, ProgressView as AXProgressIndicator, frames through each window's own client origin and scale (mixed-DPI, two-display host test) with Win32 snapshots invalidated on move/size/DPI change, `NSAccessibilityElement` virtual elements and `NSAccessibilityCustomAction` (AT-SPI named actions, UIA child buttons), structure events naming the added/removed child; verified on macOS and in the Linux container (AtspiTests 2/2, `atspi-probe.py` 34 nodes incl. menu bar and pop-up walk), Windows awaiting the PC; custom rotors modelled and stored (ADR-0037); still open: rotor navigation on UIA/AT-SPI, the AT-SPI Cache interface, AT-SPI text granularities |
| M10 Third-party SwiftUI libraries | `Examples/LibraryCompat` (its own package, `tools/library-compat.sh`): Shimmer and ConfettiSwiftUI build and run on all three platforms; WrappingHStack, Defaults, SwiftUICharts, swift-markdown-ui and Nuke/NukeUI build and run on the macOS host build and are each blocked on Windows and Linux by one upstream `#if os(…)`/UIKit/`Foundation`-only construct (file and line in the report); SwiftUI-Introspect does not compile (ObjectiveC; on the host build the SDK's MapKit/WebKit/AVKit views); the port's own gaps from both survey rounds are closed (`Layout`, `Grid`, lazy grids, shape transforms and trimming, styled strokes, alignment guides, label styles, attributed text, `CoreGraphics` submodule imports); verdicts and the remaining gaps in [compatibility/swiftui-libraries.md](compatibility/swiftui-libraries.md) |
| M10 Third-party SwiftUI apps | first app (2026-11-12): Daily To Do (MIT, a plain SwiftPM package) vendored unmodified under `Examples/DailyTodo`, building against the port on macOS, Windows and Linux (its `UserNotifications` and `ServiceManagement` were shimmed off macOS until ADR-0043 made them real modules); found and closed: `ContentUnavailableView`, `LabeledContent`, `FormStyle`, presented sheets and popovers losing the presenter's environment objects; open: SF Symbol glyphs; the gap table in [compatibility/swiftui-apps.md](compatibility/swiftui-apps.md); `SwiftUIRealAppTests` (4); Windows PC walk-through done (2026-11-13, six rounds). Second app (2026-11-16), the first document-based one: MD Vault (MIT, a Markdown editor and viewer) vendored under `Examples/MDVault` with one `@MainActor`; found and closed: `DocumentGroup` / `FileDocument` / `ReferenceFileDocument` over NSDocument, focused values driving commands, `.disabled` in menus, hierarchical foreground styles, `Font(NSFont)`, `textSelection` (API), attributed-string links, overridable NSDocument class members, `UTType(importedAs:)` keeping the Info.plist declaration, launching after the scenes ran; open: `@preconcurrency` main-actor annotations, attributed text on the Windows toolchain, selectable text; `SwiftUIDocumentAppTests` (8); awaiting the Windows PC walk-through |
| M10 Cocoa | done: `Sources/Cocoa` is the umbrella module Mac code imports (`@_exported` AppKit and Foundation; no Core Data, which the port does not provide), so `import Cocoa` and `canImport(Cocoa)` work on every platform; `CocoaTests` |
| M10 UniformTypeIdentifiers and ImageIO | done on macOS and Linux (ADR-0009): `UTType` over the SDK's generated core-type table with Apple's `dyn.*` encoding; `CGImageSource`/`CGImageDestination` over Cairo PNG (Linux) and WIC through CD2D (Windows, awaiting Windows verification); 12 tests pass against Apple's modules on macOS and against ours in the Linux container |
| M15 Attached sheets | first version (ADR-0019): `NSWindow.beginSheet`/`endSheet`/`beginCriticalSheet` run a document-modal session with the sheet attached to the parent (no frame of its own, centred under the title bar or the toolbar band, `window(_:willPositionSheet:using:)`, moves and minimises with the parent, listed nowhere), queued sheets as on macOS, a slide in and out on the Core Animation frame clock, the parent blocked (clicks dropped, keys forwarded to the sheet, close button refused), Escape through key equivalents or SwiftUI's opt-in, `runModal(for:)` over a sheet; `NSAlert.beginSheetModal`, the file panels, SwiftUI `.sheet`/`.alert`/`.confirmationDialog`, the document prompts and the toolbar palette present through it; platforms: Win32 owned borderless popup (no taskbar entry), X11 managed transient with the EWMH dialog type and skip-taskbar, Wayland `wl_subsurface` of the parent (chosen over `xdg_popup`, ADR-0019); `Examples/Sheets`; `SheetTests` (11) and the SwiftUI sheet lifecycle test; Linux screenshots `docs/images/sheets-linux.png`, `sheets-swiftui-linux.png` (X11 under Xvfb), `sheets-linux-wayland.png` (a subsurface under sway, checked by `tools/linux/run-wayland.sh`); Windows verification on the PC recorded in the pull request |
| M12 Audio | first version (ADR-0014) and follow-ups (ADR-0028): `AVFAudio` and `AVFoundation` under Apple's module names on Windows and Linux (macOS uses Apple's): `AVAudioFormat`/`AVAudioPCMBuffer`/`AVAudioTime`/`AVAudioChannelLayout`, `AVAudioFile` reading and writing WAV, AIFF/AIFF-C and CAF, `AVAudioEngine` with player, mixer, output, input, EQ, time-pitch, varispeed, source and sink nodes, taps, manual rendering (with the input block), scheduled files streamed from disk, `AVAudioConverter` for linear PCM, `AVAudioPlayer` (with `rate` and `currentDevice`), `AVAudioRecorder`, `AVAudioEngineConfigurationChange` on default-device changes and unplugs, device selection, the error domain, `NSSound` over `AVAudioPlayer`; a pure-Swift pull-model mixer (Apple's measured pan and gain laws, Kaiser-sinc rate conversion, a phase vocoder with identity phase locking for time stretching, lock-free command and completion rings, a delivery thread) over the `PlatformAudio` seam with WASAPI (IAudioClient3 low-latency shared mode, IAudioClient fallback, MMCSS render thread, IAudioCaptureClient, IMMNotificationClient), PipeWire (dlopen'ed, `pw_stream` with RT process for playback and capture, registry and `default` metadata watch), ALSA (dlopen'ed fallback) and a null backend; `Examples/AudioPlayer` (file and sine players, loop, rate and pitch sliders, output device pop-up, record button, level meter, output device and latency in the status line, `--render` offline); 15 `AudioTests` and 17 `AudioFollowupTests` run against Apple's AVFAudio on macOS and against the port on macOS (`APPKITWIN_HOST_AVFAUDIO=1`), Windows and Linux; Windows playback verification on the PC is recorded in the pull request |
| M2 Toolbars and status items | first version (ADR-0018): `NSToolbar`/`NSToolbarItem` (groups as segmented controls, menu items, the search item over `NSSearchField`, tracking separators, the standard identifiers) drawn by the package as a window overlay under the title band (the frame grows by the band, the content keeps its size) or over the content of `fullSizeContentView` windows next to the standard buttons for the unified styles; display and size modes, selection, validation through `NSToolbarItemValidation` and the responder chain, overflow into a chevron menu by visibility priority, a customization sheet with autosave under AppKit's keys, `NSWindow.toolbar`/`toolbarStyle`/`toggleToolbarShown`/`runToolbarCustomizationPalette`, the toolbar in the accessibility tree; SwiftUI `.toolbar { ToolbarItem(placement:) }`, `ToolbarItemGroup`, `.toolbar(id:)`, `.toolbar(.hidden)`, `.windowToolbarStyle`; `NSStatusBar`/`NSStatusItem`/`NSStatusBarButton` over the Windows notification area (`Shell_NotifyIcon`, awaiting Windows verification), the StatusNotifierItem D-Bus protocol on Linux and an in-process registry on the host backend, menus as the package's pop-up at the click; `Examples/Toolbar`; `ToolbarTests`, `StatusItemTests`, `SwiftUIToolbarTests` |
| M15 Workspace | first version (ADR-0026): `NSWorkspace` on the shell: `open` for URLs and files with their registered handlers (ShellExecute; desktop entries through `mimeapps.list`, the OpenURI portal, `xdg-open`), launching applications with `OpenConfiguration` and the running-application substitution, revealing in Explorer / the FileManager1 service, file, type and application icons from the system image lists / the icon theme with package-drawn fallbacks, `urlForApplication` from file associations (AssocQueryString and the handler list; desktop entries), recycle to the Recycle Bin / the XDG trash, `duplicate`, file types through UniformTypeIdentifiers, the accessibility display options (system parameters and the personalization registry; the Settings portal), the desktop picture, `notificationCenter` with the application activation and lifetime notifications (a WinEvent hook and a window-list poll; `_NET_CLIENT_LIST` and `_NET_ACTIVE_WINDOW` on X11), sleep and wake, screens, session and accessibility-settings notifications (power and session broadcasts; logind, the screen saver and the portal over D-Bus); `NSRunningApplication` (the current one from `NSApplication`, the others from the taskbar's windows / the X11 window list, activate, hide, unhide, terminate, icon, architecture); `NSDockTile` badge and icon as a taskbar overlay icon and `WM_SETICON` / the Unity launcher entry and `_NET_WM_ICON`; `Examples/Workspace`; `WorkspaceTests`, `LinuxWorkspaceTests`; awaiting Windows verification |
| M2 Popovers and switches | first version (ADR-0025): `NSPopover` as a borderless child window attached to the positioning view's window through the sheet seam of ADR-0019 (Win32 owned popup, X11 transient, Wayland subsurface), drawing its rounded body and arrow on the preferred edge (flipping to the opposite side, then beside, when the screen has no room), transparent around the body where the platform composites alpha and over the parent's background colour on X11, following the parent, closing per behaviour (transient: any click outside; semitransient: clicks in the parent; application-defined: programmatic), Escape, `popoverShouldClose`, the show/close notifications and delegate, `contentSize`, `positioningRect`, `show(relativeTo:)` on a toolbar item, the pop animation on the display link, detaching by drag into a titled window (or the delegate's), `NSViewController.present(_:asPopoverRelativeTo:…)`, AXPopover; `NSSwitch` with the macOS toggle look per appearance, the knob animated, click/Space/drag, AXCheckBox+AXSwitch (UIA Toggle, AT-SPI toggle button); SwiftUI `.toggleStyle(.switch)` over `NSSwitch` and `.popover(isPresented:attachmentAnchor:arrowEdge:)`/`.popover(item:)` over `NSPopover`; Layout Demo `popover` tab; `PopoverTests` (19); 2026-11-10, awaiting Windows verification |
| M14 Documents and file panels | first version (ADR-0017): `NSDocument` (reading and writing through the URL/file-wrapper/data chains, `writeSafely`, the change count with the undo manager, save/save-as/save-to/revert/autosave, the unsaved-changes alert in `canClose`, window controllers and `windowForSheet`, menu validation), `NSDocumentController` (types from `CFBundleDocumentTypes` in the Info.plist named by `APPKITWIN_INFO_PLIST` or next to the executable, `NSDocumentClass` through the Swift runtime, `typeForContents(of:)` by UTI conformance, untitled naming, open/reopen with completion handlers and async, recent documents in the user defaults and the Open Recent submenu, close-all and review-unsaved flows, the New/Open/Save All actions at the end of the responder chain), `NSWindowController` title and edited-state synchronisation, `NSApplication` opening command-line files or an untitled document at launch and reviewing unsaved documents on quit; `UndoManager` and `FileWrapper` supplied on Windows and Linux; `NSSavePanel`/`NSOpenPanel` over the `PlatformFileDialog` seam (`IFileOpenDialog`/`IFileSaveDialog` on Windows, the xdg-desktop-portal FileChooser over D-Bus on Linux) with a package-drawn panel (path and name fields, an `NSTableView` listing, type filter, New Folder, keyboard and accessibility) where there is none, `allowedContentTypes`, the `NSOpenSavePanelDelegate` hooks; the edited dot in the package-drawn title bar and an asterisk in native title bars; RTF reading and writing for `NSAttributedString`; `Examples/TextEdit`; `DocumentTests` (awaiting the Windows PC walk-through: the real dialogs, Open Recent, the title mark, close with unsaved changes) |
| M16 Text editing extras | first version (ADR-0030): `NSTextFinder` with the find bar in `NSScrollView` (`findBarPosition`, incremental search with match highlights and the current-match ring, Find/Next/Previous/Replace/Replace All/Use Selection by tag, case and matching-type options) and a find panel for `usesFindPanel`; `NSSpellChecker` over the Windows Spell Checking API and hunspell (dlopen, `CSpellCheck` shim) with a built-in word list where neither exists, learned/ignored words, guesses, corrections, completions, the Spelling and Substitutions panels; continuous spell checking (red dotted underline), the context menu's guesses and Ignore/Learn, autocorrection, smart quotes and dashes; `NSTextAttachment`/`NSTextAttachmentCell` laid out through CoreText run delegates (new `CTRunDelegate`, `CTTextTab`, tab stops in the CoreText module), RTFD read/write; `NSTextList` markers, list editing (Return, Tab, Shift-Tab, renumbering); `NSTextBlock`/`NSTextTable`/`NSTextTableBlock` layout and drawing; RTF lists, tab stops, indents and tables; completion, smart insert/delete, the rich pasteboard and image drops in `NSTextView` (162 → 45 `unimplemented()`); TextEdit Find, Spelling, Substitutions, Lists and Table menus and RTFD; `TextExtrasTests`; not yet: grammar checking, language identification, `NSRulerView`, row spans, collapsed borders, TextKit 2 view providers (awaiting the Windows PC) |
| M16 TextKit 2 | first version (ADR-0040): `NSTextContentStorage` over `NSTextStorage` (one `NSTextParagraph` per paragraph, kept in place across edits), `NSTextLayoutManager` with `NSTextLayoutFragment`/`NSTextLineFragment` typeset by the same CoreText line typesetter as TextKit 1 (identical line rects and pixels), estimated heights and `NSTextViewportLayoutController` laying out only the visible fragments, text segments, rendering attributes, `NSTextRange`/`NSTextLocation`/`NSTextSelection`, `NSTextSelectionNavigation` (character, word, sentence, line, paragraph and document moves, deletion ranges, click/shift-click/double- and triple-click/drag selections); `NSTextView.textLayoutManager`/`textContentStorage`/`init(usingTextLayoutManager:)` with keyboard and mouse selection through the navigation, `layoutManager` access (and tables, field editors) switching to TextKit 1; `NSTypesetter`/`NSATSTypesetter` as `NSLayoutManager`'s typesetter (spacing and line hooks); TextKit 1 stays the port's default (`APPKITWIN_TEXTKIT=2` opts in; TextEdit Format > Use TextKit 1/2); `TextKit2Tests`; verified on the Windows PC (typing, wrapping, keyboard and mouse selection with PC key bindings, scrolling a long document, find bar, attachments, identical pixels under both engines); TextKit 1 relayout per paragraph (a text block or table as one unit; the lines after an edit move instead of being typeset; a keystroke at 3000 lines ~12 ms → ~1.3 ms on the macOS host, was ~2 s on the Windows PC; `TextKit1IncrementalLayoutTests`); not yet: attachment view providers, vertical layout, `NSTextListElement` |
| M2 Diffable data sources | first version (ADR-0029): `NSDiffableDataSourceSnapshot` (sections and items, append/insert/delete/move for both, `reloadItems`/`reloadSections`, counts and index lookups, unique identifiers across the snapshot as a precondition, reload marks consumed by `apply`), `NSTableViewDiffableDataSource` (cell, row view and section header providers answered for the delegate, header rows as group rows spanning the row, `apply` driving `beginUpdates`/`removeRows`/`insertRows`/`moveRow`/`endUpdates` then `reloadData(forRowIndexes:)`, `defaultRowAnimation` when animating, row lookups) and `NSCollectionViewDiffableDataSource` (item and supplementary providers, one `performBatchUpdates` with section and item deletes, inserts, moves and reloads); a shared identifier diff (Heckel pairing plus a longest increasing subsequence, so the fewest moves) in `Support/IdentifierDiff.swift`; table row views and collection items follow their rows through the updates; Layout Demo tab `diffable`; `DiffableTests` (17); not yet: the Objective-C `…Reference` classes, table row animations (the collection view animates since ADR-0041) |
| M2 Bindings controllers | first version (ADR-0035): `NSObject.bind/unbind/infoForBinding/exposedBindings` over a portable key-value layer (KVC through the controllers, `NSKeyValueBindingCoding` adopters, collections, real KVC on macOS and reflection; an observation hub fed by real KVO on macOS and `didChangeValue(forKey:)` everywhere; multi-component key-path observation), `NSController` editors, `NSObjectController` with the selection proxy and markers, `NSArrayController` (filter then stable sort, insertion/selection rules, `automaticallyRearrangesObjects`, deferred `add:`/`insert:`/`remove:`, `contentArray`/`selectionIndexes`/`sortDescriptors`/`filterPredicate` bindings), `NSTreeController`/`NSTreeNode` (children/leaf/count key paths, index-path selection, model-editing insert/remove/move), `NSUserDefaultsController` (`values` proxy, apply/save/revert), `NSBindingSelectionMarker` placeholders; view bindings on NSView/NSControl/NSTextField/NSButton/NSPopUpButton/NSTableView/NSTableColumn (implicit table binding from a column); `NSRuleEditor` (row tree, delegate criteria, package-drawn rows with pop-ups and +/−, predicates as Foundation's on macOS and a portable comparison predicate on corelibs); Layout Demo tab `bindings`; `BindingsTests` (28); not yet: NSDictionaryController, outline bindings, bound cell editing, NSPredicateEditor; awaiting verification on the Windows PC |
| Core depth: NSView, NSWindow, NSImage | first version (ADR-0036): NSView bounds scaling and frame/bounds rotation in conversions, drawing and hit testing (macOS's numbers), tool tips shown (`toolTip`, `addToolTip`), legacy tracking rects, AppKit's key view chain and `recalculateKeyViewLoop`, `lockFocus` (in and outside a draw pass), full-screen mode, `scroll(_:)`/autoscroll; NSWindow frame autosave (`saveFrame`/`setFrameUsingName`/`setFrameAutosaveName`), `cascadeTopLeft`, animated `setFrame` on macOS's resize-time curve, standard-frame `zoom`, aspect ratio and resize increments for user resizes (new `setResizeConstraints` hook: host, X11 hints, Win32 `WM_SIZING`), default button cell, emulated `toggleFullScreen`, front-to-back `orderedWindows`; NSImage named system images and an SF Symbols subset drawn as templates, AppKit's best-representation rule, nine-slice `capInsets`/`.tile` drawing, alpha hit testing, coding, pasteboard and item provider; NSImageRep registry and type lookups; NSBitmapImageRep 8-bit sample buffer (`bitmapData`, `colorAt`/`setColor`, get/setPixel, planar, alpha first/non-premultiplied), port-own TIFF (none/PackBits) and BMP writers, PNG/JPEG via the platform codecs; Core stubs 1,085 → 657; `CoreDepthTests` (34); not yet: NSColorSpace-based members, EPS, window tabs, native full-screen states; awaiting verification on the Windows PC |
| Colour spaces, rotors, generator drift | first version (ADR-0037): `NSColorSpace` hand-written over CGColorSpace (the twelve standard spaces with AppKit's names, models and CoreGraphics names, matrix/TRC profiles with Bradford-adapted D50 colorants, synthesised ICC v4 profiles that round-trip through `init(iccProfileData:)`, ICC v2/v4 reading, `init(cgColorSpace:)`, `availableColorSpaces(with:)`, secure coding, an internal `_convert` for NSColor); `NSBitmapImageRep.colorSpace`/`retagging`/`converting`, `NSScreen.colorSpace`/`canRepresent` (sRGB); the port's CoreGraphics knows the extended, Adobe, CMYK, gray and device names; `NSAccessibilitySearchKey` values and `NSAccessibilityCustomRotor` model and storage; NSView's nested types (`Invalidating`, `Invalidations`, `LayoutRegion` with `edgeInsets/rect/layoutGuide(for:)`) and `NSViewInvalidating` in Core; apigen never re-emits a nested type Core declares (no stray `+Types` files); `ColorSpaceTests`, `AccessibilityRotorTests`, `NSViewNestedTypesTests`, `GeneratorDriftTests`; not yet: CMYK ICC profiles, ColorSync pointers, rotor navigation on UIA/AT-SPI; awaiting verification on the Windows PC |
| Core depth: NSEvent, NSApplication, NSColor, NSCell, NSTextView | first version (ADR-0038): local event monitors in `sendEvent` (ordered, replace or drop, as macOS 15) and global monitors (new `setGlobalEventMonitoring` hook: Win32 low-level hooks, host test hook), `characters(byApplyingModifiers:)` (new `characters(forKeyCode:modifierFlags:)` hook on all four backends; the host models Apple's US layout), tablet/pressure/touch members with AppKit's wrong-type traps, periodic events, `EventTypeMask(type:)` (so `nextEvent`/`discardEvents` no longer trap); legacy `beginSheet(_:modalFor:modalDelegate:didEnd:contextInfo:)` on the sheet seam, Help-menu `searchString`, `target(forAction:)`, `makeWindowsPerform`, `orderedDocuments`; NSColor CMYK, `usingColorSpaceName` conversions, catalog names, dynamic colours, asset-catalog colour sets for `NSColor(named:)`, pattern colours (swatch tiling), the system fills and alternating rows with macOS 15 values, stored HDR exposure, `colorSpace`/`usingColorSpace(_:)`/`init(colorSpace:…)` over NSColorSpace (Display P3 colours really in P3); NSCell's field-editor lifecycle (`edit`/`select`/`endEditing`/`setUpFieldEditorAttributes`) and stored state; NSTextView undo (new: registered in `shouldChangeText`, typing coalesced, `breakUndoCoalescing`/`isCoalescingUndo`, NSWindow `undo:`/`redo:`), Format actions (`changeAttributes:`, underline, outline, highlight, character shape, document background, link panel), selection drag image, `fieldEditor()`; generated `NSTextViewDelegate` defaults now allow changes; TextEdit Edit > Undo/Redo and Format > Style, HelloWindow `coredepth` event monitor and legacy sheet; Core stubs 657 → 491 from these types (483 with PR #78 merged); `CoreDepth2Tests` (34); not yet: X11 global monitors, vertical text, speech, Quick Look/sharing; awaiting verification on the Windows PC |
| Core depth: the remaining Core stubs | first version (ADR-0039): NSFont glyph metrics through the port's CoreText (advances, bounding rects, packed glyphs, `glyph(withName:)`, glyph count, covered set), matrices, `preferredFont(forTextStyle:)` with macOS 15 sizes, user fonts in defaults; NSResponder `interpretKeyEvents` over the standard key bindings, `presentError(_:modalFor:…)`, stored Touch Bar; NSButton draws its image (positions, template tint with `contentTintColor`, alternate image, dimming) and compresses (`NSUserInterfaceCompressionOptions` now hand-written); NSMenu selection modes, palettes, section headers, mnemonics; NSScreen refresh rate and depth (new `PlatformDisplay.refreshRate`/`bitsPerSample`: Win32 display mode, Wayland output mode), device description; NSWorkspace removable volumes, eject, file-system info and Windows Search (new workspace hooks: host, Win32, Linux); NSGraphicsContext for bitmap reps and graphics ports; NSBezierPath AppKit closes and merged moves, `reversed`, `flattened`, tangent arcs, glyph outlines, AppKit's `NSSegments` archive; NSLayoutManager manual-layout setters and a ruler accessory; NSText RTF/RTFD; NSCollectionView legacy content and drag images, table/browser drag images; NSCoding for views, layouts, grid parts, gradients, tracking areas, sounds and NSColor (its archive was empty); accessibility unignored helpers, NSAlert legacy sheet, `valueClassForBinding`; HelloWindow `coredepth` gains glyph, hit-test, palette and pasteboard demos; Core stubs 310 sites → 103, each with its reason; `CoreDepth3Tests` (31); awaiting verification on the Windows PC |
| UserNotifications and ServiceManagement | first version (ADR-0043): both modules under Apple's names on Windows and Linux (macOS apps use Apple's; the tests build the sources as `UserNotificationsPortable`/`ServiceManagementPortable`), resolving through AppKit as on macOS; `UNUserNotificationCenter` with the authorization flow over the platform's own switch, categories and actions (text input included), time-interval and calendar triggers on in-process timers, pending/delivered queries and removal, badge, and the delegate (`willPresent` while frontmost, `didReceive` with action identifiers and text, both completion and async forms); Windows toasts over WinRT through the new `CWinAppServices` shim (AUMID registered under HKCU, `SuppressPopup` for list-only, activation through the toast's Activated event); Linux through `org.freedesktop.Notifications` on a private session-bus connection (actions, `inline-reply`, `ActionInvoked`/`NotificationClosed`/`NotificationReplied`); `SMAppService.mainApp` over the Run key (Startup-folder fallback, Task Manager's switch read as `.requiresApproval`) and XDG autostart; Daily To Do builds with no shims; HelloWindow `notifications` tab; `UserNotificationsTests` (23), `ServiceManagementTests` (7), `FreedesktopNotifierTests` (Linux, fake server under `dbus-run-session`); not yet: activation after the app quit (COM activator), pending requests across launches, `NSUserNotificationCenter`; awaiting verification on the Windows PC |
| Shipping: release builds, app folders, crash reports | first version (ADR-0046): a dependent package (`Examples/Dependent`) builds with a plain `swift build` on all three platforms (only Swift 6.2's Windows `-j 1` stays a command-line workaround); `macos-release`, `linux-release` and `windows-release` CI jobs build and test `-c release`; `swift package bundle --product <Name> [-c release] [--zip] [--appimage]` (the `AppBundle` plugin product) lays out a folder with the Swift runtime, the Visual C++ runtime or the Linux `.so` closure, resource bundles, Info.plist, Resources and icons, checked in CI by running MDVault, DailyTodo and Dependent with the toolchain hidden (Linux, Windows) and in a bare `ubuntu:24.04`; a crash handler (`CCrashReport`) installed by `NSApplication` writes a minidump and report under `%LOCALAPPDATA%\<bundle id>\Crashes` or a backtrace report under `~/.local/share/<bundle id>/Crashes`, with `APPKITWIN_CRASH_TEST` for the end-to-end check; `AppBundlerTests` (11, plus a closure test on Linux), `CrashReportingTests` (4); awaiting the Windows PC walk-through |
| Apple-only API classification | first version (ADR-0044): `appleOnly`/`appleOnlyReasons` in the generator config; Touch Bar, Writing Tools coordinator, speech, Sharing, OpenGL and Help Book members keep Apple-exact declarations but call the new `appleOnlyUnavailable()` ("exists only on macOS"); 30 Core stubs of the same kind (ColorSync, Core Printing, Carbon, window sharing, Quick Look, Dictionary, …) switched too; `docs/API-COVERAGE.md` counts still-to-do and Apple-only apart (Generated 1,307 → 966 + 341 Apple-only, Core 103 → 73 + 30); `AppleOnlyGeneratorTests` (3) |
| Shipping: app bundle, localization and identity | first version (ADR-0045): the app folder around the executable (`Info.plist` beside it, in `Resources/` or in the executable's SwiftPM bundle; `Resources/`, the executable target's `<Pkg>_<Target>.resources` and the folder searched in that order, so nothing needs flattening); swift-corelibs-foundation's `Bundle` routed through the port by replacing 13 of its vtable slots with `swiftcall` trampolines (`Sources/CBundleHooks`; Bundle cannot be subclassed from outside Foundation), so `Bundle.main.url(forResource:)`, `infoDictionary`, `NSLocalizedString` and `Bundle.localizedString` follow the layout and the user's languages (`-AppleLanguages`, `GetUserPreferredUILanguages`, `LANGUAGE`/`LC_*`/`LANG`) with `.stringsdict` plurals (CLDR rules) and String Catalogs, where corelibs answered English and crashed on `.stringsdict`; `String(localized:)`, `String.LocalizationValue` and `LocalizedStringResource` on Windows and Linux; SwiftUI `Text` looks up its `LocalizedStringKey`; uncompiled asset catalogs (image sets, app icon sets, data sets) for `NSImage(named:)` and the now hand-written `NSDataAsset`; `NSNib(nibNamed:)` lookup; the Info.plist icon on the windows (`WM_SETICON`, `_NET_WM_ICON`), the identity as Wayland app id and X11 `WM_CLASS`; `applicationIconImage` round-trips; About panel from the Info.plist; command-line documents and URL schemes for every app; single-instance hand-off (named pipe, Unix socket); per-user file associations and URL schemes on request (`--appkitcross-register`: HKCU ProgIDs, OpenWithProgids, Capabilities; desktop entry, MIME package, icon); `BundleTests` (25); HelloWindow localized greeting and bundle image, MDVault icon, `.md` association and single instance; not yet: jump-list recents, `.icns` icons, dark-appearance asset variants; awaiting verification on the Windows PC |
| M5 Tracking areas, title bar accessories and the page controller | first version (ADR-0023): `NSTrackingArea` evaluated by the window against the backends' mouse-move stream (X11 `LeaveNotify` and Win32 `WM_MOUSELEAVE` now report the pointer leaving, as Wayland did), with every option honoured: entered/exited events carrying the area and its user info, `mouseMoved` only to the areas that ask, `cursorUpdate` with the cursor rects standing back, the key-window/active-app/first-responder/always scopes re-evaluated when the activity changes, `inVisibleRect` following the visible rect, `assumeInside`, `enabledDuringMouseDrag`, `NSCursor` owners, `updateTrackingAreas()` after geometry changes with the notification; SwiftUI `.onHover` and the new `.onContinuousHover`/`HoverPhase` over it; `NSTitlebarAccessoryViewController` placed by the window in the title band beside the buttons and the title (Wayland client-side decorations, `fullSizeContentView`), in a strip under a server-side title bar (X11, the Win32 system frame) that grows the frame like the toolbar band, and under the toolbar for `.bottom`, leading/trailing mirrored right to left, hidden and resized accessories followed, `contentLayoutRect` excluding them on covered title bars; `NSPageController` with view controllers cached per identifier, the stack-history, stack-book and horizontal-strip transitions on the display link, `animator().selectedIndex`, live two-finger paging through scroll phases, swipe events, Left/Right, `takeSelectedIndexFrom:`, the delegate's prepare/didTransitionTo/live-transition order and `completeTransition()`; Layout Demo `pages` tab (page controller, hover highlighting, a trailing accessory); `TrackingAreaTests`, `TitlebarAccessoryTests`, `PageControllerTests` (23); 2026-11-10, awaiting Windows verification |
| M15 Printing | first version (ADR-0022): `NSPrintInfo` (paper table by AppKit's names, orientation turns the paper, margins, scaling, pagination modes, centring, the printer, job disposition and the attribute dictionary), `NSPrinter`, `NSPrintOperation` (shared pagination: a view's own `knowsPageRange`/`rectForPage` or the bounds split by the printable area with `.fit`/`.clip`/`.automatic` and the `adjustPageHeightNew`/`adjustPageWidthNew` break hooks; every page drawn through the view hierarchy with `beginPage`/`endPage`, headers and footers, copies and page ranges, page order; `pdfOperation`, `dataWithPDF(inside:)`, `.save` to a URL, `.preview`), `NSPrintPanel` and `NSPageLayout` drawn by the package (printer, copies, range, paper, orientation, scale, accessories, a page preview with paging, Save as PDF…, modal or as a sheet) and the package's progress panel; `NSWindow` answers `print:`/`runPageLayout:` on the responder chain; PDF through Apple's writer on the host, Cairo's on Linux, the package's own writer fed by a recording `CGContext` on Windows (text as outlines); device jobs through Direct2D's print control into an XPS package on Windows (awaiting Windows verification, `APPKITWIN_PRINT_PANEL=native` runs `PrintDlgEx`), `lp` of the PDF with the printers from `lpstat` on Linux; `HelloWindow` File > Page Setup…/Print…/Export as PDF… and `--print-pdf`; `PrintTests` (19) |
| Stub burn-down: globals and Foundation extensions | first version (ADR-0033): the probe records plain global constants and AppKit's statics on Foundation types, so `_Globals.swift` and `Foundation+AppKit.swift` carry the SDK's values (function keys, return codes, masks, error codes, accessibility search keys); hand-written `CGRect.fill(using:)`/`frame(withWidth:using:)`/`clip()`, the erase, dotted-frame, tiled-rect, bevel, bitmap, three- and nine-part image drawing globals, `NSReadPixel`, the bindings markers, `NSDirectionalEdgeInsets`; string drawing with options through the layout manager, document reading by URL, paragraph/script edits, bundle image and sound lookup, `NSAffineTransform` drawing, index-path and pasteboard helpers; the 20 `NSWorkspace` typed notification messages; `unimplemented()` 251 → 8, 133 → 19, 98 → 0 (the rest: Services, nibs, HTML/Word, hyphenation, font substitution, macOS 26 constants); new `handwrittenGlobals`/`handwrittenMembers` config keys; `GlobalsFoundationTests` (14); 2026-11-12, awaiting Windows verification |
| M2 Matrix, form and browser | first version (ADR-0032): `NSMatrix` as a real cell grid (radio, list, highlight and track modes; prototype or cell class; rows/columns added, inserted, removed, renewed; cell size, spacing, autosizing; selection by cell, row/column, tag, range by rectangle or reading order; mouse, arrows, Space and key equivalents; target/action and double action; editable text cells in the field editor with Tab between cells), `NSForm`/`NSFormCell` (titled entries aligned on the widest title, entry width and interline spacing, title/text fonts and alignment), `NSBrowser`/`NSBrowserCell` (a list matrix in a scroll view per column; item-based, passive and active delegates detected as AppKit does; `path`/`setPath`, index paths, titles, auto/user/no column resizing with autosave, column scrolling with a scroller, arrows between columns with `sendsActionOnArrowKeys`, type select, per-row heights, `editItem`); `NSCell.copy` makes real copies; Layout Demo tab `browser`; `BrowserMatrixTests` (13); not yet: browser drag and drop, cell accessibility elements, header/preview view controllers; awaiting verification on the Windows PC |
| M2 Legacy UI | first version (ADR-0034): `NSGradient` (stops, interpolation, linear and radial drawing in rects and paths painted as seam-free bands through the backends' fills, so it works on Direct2D and Cairo), `NSAnimation` (curves, progress marks, linked start/stop, blocking and non-blocking on the frame clock) and `NSViewAnimation` (frames and fades of views and windows), `NSRulerView`/`NSRulerMarker` tiled by `NSScrollView` (units with step cycles, origin offset, hash marks and labels, accessory and marker bands, marker drags on the ruler's mouse events) with `NSTextView` as client (indent and tab stop markers edit the paragraph style), `NSDrawer` as a borderless child window sliding from the parent's edge, and `NSScrubber` as a scrolling strip (flow and proportional layouts, item reuse, selection styles, free/fixed/continuous interaction, arrow buttons, content indicators); HelloWindow Layout Demo "Legacy" tab; `LegacyUITests` (21); awaiting the Windows PC |
| Sibyl: Observation, OSLog, Network, CoreMIDI | first version (ADR-0050): Observation-driven SwiftUI (`@Observable` models tracked through `withObservationTracking` around every body evaluation, `@Environment(Model.self)`, `.environment(_:)`, `@Bindable`); `OSLog` (`Logger` with Apple's privacy/format interpolation, stderr lines, `APPKITWIN_LOG_LEVEL`/`APPKITWIN_LOG_PRIVATE`), `Network` (`NWConnection`/`NWListener`/`NWBrowser` over BSD sockets and Winsock with a reactor thread, TCP and UDP, ephemeral and pinned local endpoints, a Swift mDNS/DNS-SD responder and browser for Bonjour services), `CoreMIDI` (output subset: clients, ports, destinations by unique ID, properties, `MIDIPacketList` and UMP `MIDIEventList` sends, setup-change notifications; WinMM `CWinMIDI`, ALSA sequencer `CALSASeq`, null backend); SwiftUI `NavigationSplitView`, `HSplitView`/`VSplitView`, `.inspector`, `.searchable`, `openWindow(id:)`/`dismissWindow`, `Transferable` with `.draggable`/`.dropDestination`, accessibility environment, `Tab`, `Button(_:systemImage:)`, `TextField(value:format:)`, `Text(_:format:)`, `ScrollViewReader`, `.fileExporter`, `.contentShape`, sortable `TableColumn(_:value:)`, symbol effects as no-ops; `SwiftUIObservationTests` (5), `OSLogTests` (12), `CoreMIDITests` (15), `NetworkTests` (25), `SwiftUIContainerGapTests` (12), `SwiftUISibylGapTests` (11); CoreMIDI on Windows prefers Windows MIDI Services (MIDI 2.0, `CWinMIDI2`, Windows 11 25H2+) over WinMM; Sibyl (ClockworksTech, private) builds on macOS unchanged, on the host build and in the Linux container; seven Windows PC rounds of Sibyl drove: App-level `@State`/`@Observable` re-rendering of scenes and the menu bar (scene body tracked, not window content), a menu-bar-free resizable Settings dialog with the macOS tab bar, grouped Forms that scroll with one card per Section, Form labels, `Image(systemName:)` drawing with 60 more symbols, Table rows that wrap, the sidebar list style, the unified title-bar toolbar, measurements memoised across layout passes, repaint of only what changed with `needsLayout` requesting the frame, the clip view honouring `drawsBackground`, GeometryReader content under observation tracking, a bounded Win32 main-queue wait with a latency probe, Windows MIDI Services on the raw WinRT ABI (`tools/midi2abi`, verified "backend (1 endpoint)" on the PC), the bundler accepting `Resources/Info.plist`, and font-relative test bounds for Windows CI; Sibyl runs its show on Windows (capture, transcription, OSC/HTTP/MIDI rules, MCP, peers, bundle) |
| macOS control look | first version (ADR-0051): `APPKITWIN_MAC_CONTROLS=1` / Info.plist `AppKitCrossMacControls` draws the controls as macOS does (shaded push-button bezels with a hairline and shadow, inset text-field bezels with the soft focus ring, slider tick combs and pill knobs, overlay scrollers on every scroll view, accents greyed in an inactive window); the flatter default look is unchanged. Unconditional fixes from the Sibyl triage: a grouped form's `Toggle` is a switch, its `Picker` a borderless pop-up, its `TextField` plain trailing text until edited; stepped sliders show a tick per step; the search field is a rounded rect with a leading placeholder; a destructive alert button is red and never the default; the focus ring shows while the field editor is up. `MacControlsPixelTests` covers both looks, light and dark, key and non-key. |
| Liquid Glass (opt-in) | first version (ADR-0052): `APPKITWIN_LIQUID_GLASS=1` or the `AppKitCrossLiquidGlass` Info.plist key turns on macOS 26's glass; off, every surface draws as before, pixel for pixel. One in-window glass pass in Core: a surface samples what the window drew beneath it at a quarter of the backing scale (the paint stops at the glass view, in the view walk and in the layer compositor) and the backend's material pipeline (`PlatformMaterialBackend`, software on every backend, replaceable per backend by GPU shaders) blurs and saturates it, reads its luminance for the light/dark variant, and shades the shape at the backing scale over a signed distance field: the backdrop bent into the rim, the veil and tint, the rim and specular sheen under a fixed light, the soft shadow; the toolbar band mirrors the document below it into its material (the scroll-edge effect); interactive glass brightens and grows under the pointer; samples and shaded images are cached per surface and taken again only when a view beneath dirties the glass rectangle. `NSGlassEffectView` and `NSGlassEffectContainerView` hand-written, the container merging neighbours within its spacing; `NSVisualEffectView` within the window takes the material; SwiftUI `Glass`, `glassEffect(_:in:isEnabled:)`, `GlassEffectContainer`, `glassEffectUnion`, `glassEffectID`, `Namespace`, `.glass`/`.glassProminent` button styles (the bordered look with the switch off). The toolbar band, every toolbar item (a glass capsule) and the navigation split view's sidebar column call the material hook. `Examples/Glass` scrolls colourful content under all of it. Twenty-one pixel tests on the host and in the Linux container; one shared sample-scale frame per paint, a scroll by copy staling only the samples over it. Stage 2 (2026-11-24): the GPU programs, one per API with the software pass's arithmetic (Metal on the host, Vulkan compute SPIR-V on Linux, the lens as a Direct2D custom effect drawn in place on Windows), agreeing with software within 3/255; `APPKITWIN_LIQUID_GLASS_GPU=0` forces software; reference-scene tooling for macOS 26 captures (`tools/glass/capture-references.sh`), captures pending a macOS 26 Mac. Not drawn: the merge morph animation, the sidebar lit through Mica; awaiting Windows verification of stage 2 |
| Unified caption on Windows (opt-in) | first version (ADR-0053): a `fullSizeContentView` window with `titlebarAppearsTransparent` (the macOS recipe) draws its unified title bar as the Windows caption: title and subtitle, toolbar items and title bar accessories in the band, the Windows caption buttons at its right (ADR-0022), the empty band dragging, double-click, right-click and Alt+Space through `HTCAPTION`, and the application menu as a package-drawn row directly under the band (`_NSMenuBarRowView`: click, hover switching, Alt+letter access keys, F10 or an Alt tap for keyboard mode with Left/Right/Down/Escape, key equivalents unchanged), since user32 cannot place the HMENU bar under a client-area caption; `APPKITWIN_UNIFIED_CAPTION=0` forces the classic caption, `=1` or the `AppKitCrossUnifiedCaption` Info.plist key maps SwiftUI scene windows onto the recipe (Settings excepted), SwiftUI content laying out under the band (`contentLayoutRect`); Alt+Space and Alt+F4 reach `DefWindowProc` on every window without the HMENU bar; the classic caption stays the default and Linux is unchanged; the classic HMENU bar is owner-drawn dark in the dark app theme (uxtheme `SetPreferredAppMode`/`AllowDarkModeForWindow`, `WM_UAHDRAWMENU`/`WM_UAHDRAWMENUITEM`, the theme change followed live) and is no longer swapped on item state changes (pop-ups refilled in place: the white flash while typing); `UnifiedCaptionTests` (16), `ClassicMenuBarTests` (2); 2026-11-21, awaiting Windows verification |
| Shipping: tester builds | first version (ADR-0055): `swift package bundle --include <path>` adds run-time libraries (`LoadLibrary`/`dlopen`) and tester files beside the executable, `--zip` writes a `.sha256` sidecar (the port's own SHA-256), and `tools/windows/verify-bundle.ps1` runs a zip the way a tester will (unzipped under `%TEMP%`, toolchain off PATH, scratch `LOCALAPPDATA`, fails on an early exit or a crash report); Sibyl's own repository carries its `Scripts/package_windows.ps1`, tester README, `BUILD-INFO.txt` and a `windows.yml` artifact job as the worked example; 2026-11-25; the first zip (Sibyl 0.1.0+g732954a, 54 MB) passed four PC rounds, which fixed the console subsystem of Windows release bundles and the `FileHandle.standardError.write` trap of a GUI process with no stdio (every diagnostic now `fputs`) |
| Shipping: Windows installer | first version (ADR-0056): `tools/windows/make-installer.ps1` wraps a `swift package bundle` folder in a per-user Inno Setup installer (no administrator rights, `%LOCALAPPDATA%\Programs\<Name>`), with a Start-menu shortcut carrying the bundle identifier as AppUserModelID and a toast activator CLSID, the matching HKCU `AppUserModelId` key seeded, a stable AppId for in-place upgrades, an uninstaller that leaves the app's data, a `.ico` made from the PNG icon, and signtool signing when a certificate is given; Sibyl's `release.yml` builds it on `v*` tags beside the Mac DMG and attaches zip, installer and `.sha256` sidecars to the GitHub Release; 2026-11-30; verified on windows-2022 CI and on a Windows 11 PC (install, Start-menu launch, toast through the shortcut, in-place upgrade, uninstall); SmartScreen on a browser download not yet seen |
| Sibyl Windows round 1 fixes | (ADR-0058): `withAnimation` scoped to the nodes the transaction invalidated (a meter beside a spring-scrolled transcript keeps its peak line) and a plain change ends a running animation of the property; `List` rows deferred until within two screens of the visible ones (3,000-row transcripts render and append without running every row's body); popovers draw their own shadow in a 14 pt band (no DWM rectangle under the arrow strip); Win32 presents a window's first frame before `ShowWindow` (no white flash the size of a menu); `ProgressView` with no value is a centred spinner with its label beneath; round 2 after the PC's report: shadowless windows keep square DWM corners (a rounded one is shadowed and outlined by Windows 11 regardless), a wheel notch over a lazy list costs no layout pass until deferred rows come within half the band (the band read once per pass, `ForEach` matching by id through a dictionary), lists take focus without a selection and Page Up/Down, Home and End scroll them, and `APPKITWIN_TRACE_VIEWS=1` logs a click's view tree with each text's measured width against its ink; round 3 after the PC's live-transcript result (UI thread saturated and 2 MB a line past a few hundred lines): realized rows far from the band give their bodies up again (`_ViewNode.derealize`, a keep margin beyond the band, measured slot heights so the rows above the live edge never move), selection colours refresh only the selected rows; round 4 after the PC's round 3 (list flat, 3.5 MB a line outside it, the UI thread 90 % busy in silence): a layer whose delegate draws nothing (container views, hosting, clip and scroll views without a background) is a placement node with no surface, a content layer far larger than the clip it shows through rasters only a band around the visible part (`_partialRasterRect`, a tall document costs two screens of surface instead of the whole), the Win32 commit sets only the visual properties that changed and `APPKITWIN_TRACE_FRAMES=1` prints the surface count and MB per commit, a `.mask` of one filled shape is a `CAShapeLayer` clip (no offscreens; a level meter at a steady level costs nothing a sync), a row landing while the rows above it slide rides their animation, a wheel notch scrolls the user's lines per notch (`SPI_GETWHEELSCROLLLINES`, `WHEEL_PAGESCROLL`) times a `List`'s row pitch, and End re-pins after the rows it exposed realize; round 5 after the PC's round 4 (scene flat, memory and ticks still growing, meters drawing their whole gradient at rest): an empty shape mask clips everything on every backend (the regression), `CGContext.drawLinearGradient` draws a gradient as one Direct2D or Cairo brush (the meter's 256 band fills gone), a row inserted in a pass is new by its element's insertion rather than a node address, a window losing activation to a popover or sheet it owns keeps its active frame (`WM_NCACTIVATE`) and the SwiftUI `List` highlight, hosting `controlActiveState`, table emphasis and effect views follow `_appearsActive`; the host probe puts the port's core flat at ~15 KB and ~3 ms a tick per 1,000 lines, so the PC's 3.8 MB a line is measured there next; 2026-12-02, the switch label and chip wrapping on Windows wait for those numbers Round 6 after the PC's round 5 (meters and the popover's parent pass; two lines still overlapping, heap growing per line, a quarter of the tick in mask rendering on the software rasteriser): a shape mask stays a clip path under frame and opacity animations (the transcript's spring reached the meter's capsule through the root transaction and rasterised it every tick), a row placed below a row that rode the lead rides too and an unanimated move retargets a running frame animation (a late line inserted above the one just landed, Sibyl's two channels), the popover fades in place instead of sliding out of its anchor (no backend applies `alphaValue` yet, so it appears at once on the PC). Round 7 after the PC's round 6 (only the first and last frame of every animation on screen; the heap still growing per line): the frame tick presents every visible window itself and the Win32 pump paints a dirty window at least every 32 ms whatever posted messages the queue holds (Windows synthesises `WM_PAINT` only on an empty queue), a frame change takes the animation of the invalidation that explains it rather than the root transaction (the transcript's spring no longer reaches the meter), a List row inserted under an animation fades in, live object counts in the frame trace. Round 8 after the PC's round 7 (frames painted; the fade reaching no view; each line's cost growing with the realized rows; the heap trace): a wrapper node's transition reaches the backing views below it and is applied before the first paint, a forced pass keeps a row whose view value is unchanged (SwiftUI's stored-property comparison) and primitives make their views when attached rather than per body re-run, `_ListView` draws only the separators in the dirty rect, `defaultScrollAnchor(.bottom)` stays at the end when the document shrinks, `CATransform3DConcat`/`Invert` allocate nothing, the live-view counter counts once. Round 9 after the PC's round 8 (a line ~60 ms flat with line count, the fade seen; matrix rows parked one pitch low with `list slot check` firing, `APPKITWIN_FULL_LAYOUT` curing it; a point between a list's slots and its height on every append): a placed node marks its ancestors as needing a sync so the skipping sync reaches a row placed through its element, a list whose slots disagree with its measured height asks for a settle pass, `scrollTo` asks for a layout pass rather than re-running the reader's content. |
| Consumer agent guide | first version (ADR-0048): `AGENTS.md` at the root for an agent porting someone else's Mac app (the dependency with the `#if os` product gating and the `.macOS(.v14)` floor, builds on each platform, headless tests and `cacheDisplay` screenshots, the porting checklist distilled from Daily To Do and MD Vault, trap triage, platform behaviour, the port-gap issue template, shipping placeholders for the app bundle, bundle plugin and IME work), `llms.txt`, links from README and CLAUDE.md; validated by two fresh agents porting an outside MIT app (Cat Age Calculator, 19 tests passing on the macOS host build and in the Linux container), its shims in `docs/compatibility/swiftui-shims.md`; not yet: the Windows run of the same exercise |

The macOS host build and the Linux container run the full test suite (110 tests); Windows verification is done by
a remote session on a Windows 11 machine from the checklists in the commit history. Before running an
example there, make sure `APPKITWIN_HOST_BACKEND` is not set in the shell (the test suite is run with
it): with it set, every example runs on the headless host backend and no window appears (the process
stays alive, its views lay out, and the only HWND is COM's); since 2026-11-10 the package prints
"APPKITWIN_HOST_BACKEND=1 selects the headless host backend" on stderr in that case.

## M0: Foundation (this milestone)

- [x] Architecture and decision records.
- [x] Full public API inventory extracted from the macOS SDK (`api-inventory/`).
- [x] Stub generator with coverage report (`tools/apigen`).
- [x] Package layout that builds on macOS (host) and Windows.
- [x] CI: macOS host build + test, Windows build (GitHub Actions `windows-2022` with
      the swift.org toolchain), Linux build in the `swift:6.2-noble` container
      (`.github/workflows/ci.yml`). The Windows builds run one compiler job at a time
      (`-j 1`): Swift 6.2's driver, starting two jobs together, sometimes loses one
      (usually AppKit's emit-module job) and exits 1 without a diagnostic, which looked like the
      runner killing the compiler; see `docs/ci-windows-runner.md`.

## M1: Open a window and draw

Done when `swift run HelloWindow` on Windows shows a resizable, DPI-aware window whose
custom `NSView` subclass draws filled/stroked paths and text via `draw(_:)`, closes
cleanly, and `NSApplicationDelegate` lifecycle callbacks fire in AppKit order.

Status (2026-10-28): HelloWindow builds with Swift 6.4.1 on Windows 11 and runs: window
with title and standard frame, Direct2D drawing of the sample (grid, rounded rect, circle,
dashed curve), mouse clicks dispatched to the view in AppKit coordinates, key events,
programmatic resize with clean repaint, close through `NSWindow.close()` with app
termination. The core is covered by `Tests/AppKitTests` on the macOS host backend.
Live drag-resize is verified too. Text drawing came with M2/M9; DPI changes across
monitors are covered under M3.

- `NSApplication` run loop over the Win32 message loop; `NSApp`, `NSApplicationMain`
  equivalents; `applicationDidFinishLaunching`, `applicationShouldTerminate`,
  `applicationWillTerminate`.
- `NSWindow`: creation with `styleMask`, `contentView`, `title`, `frame`/`setFrame`,
  `makeKeyAndOrderFront`, `close`, `delegate` resize/close callbacks, `backingScaleFactor`,
  `convertToScreen`/`convertFromScreen`.
- `NSScreen`: `main`, `screens`, `frame`, `visibleFrame`, `backingScaleFactor`.
- `NSView`: hierarchy, `frame`/`bounds`, `isFlipped`, `needsDisplay`/`setNeedsDisplay(_:)`,
  `draw(_:)`, `hitTest`, `convert(_:to:)`, autoresizing masks.
- `NSResponder` chain and `NSEvent` for mouse/keyboard with correct AppKit coordinates.
- `NSGraphicsContext.current` bridging to a Direct2D-backed `CGContext`.
- `CoreGraphics` (Windows): `CGContext` fill/stroke/clip/transform/text, `CGPath`,
  `CGColor`, `CGColorSpace` (sRGB only), `CGImage` from raw bytes.
- `NSColor` (sRGB + system colors), `NSBezierPath`, `NSFont` minimal, `NSString.draw(at:)`.

## M2: Controls and text

`NSButton`, `NSTextField` (DirectWrite layout, IME via `ITextStoreACP`), `NSSlider`,
`NSImageView`, `NSScrollView`/`NSClipView`, `NSMenu`/`NSMenuItem` mapped to Win32 menus,
`NSCursor`, `NSPasteboard` over OLE clipboard, `NSAlert`, `NSOpenPanel`/`NSSavePanel`
over `IFileDialog`. Target/action and `NSControl` validation.

Status (2026-10-28): done and verified on Windows: `NSCell`/`NSControl`/`NSButton`
(push, checkbox, radio; the Return button draws with the accent fill), `NSTextField`
labels and inline single-line editing (no field editor or IME yet), `NSMenu`/`NSMenuItem`
on a Win32 menu bar with key equivalents and validation (panels do not carry the bar),
selector-free target/action (`NSSelectorHandling`, `setActionHandler`),
`NSScrollView`/`NSClipView`/`NSScroller`, `NSImage`/`NSImageView`/`NSBitmapImageRep`
(WIC decode/encode, Direct2D bitmaps, `lockFocus` via a WIC render target), `NSSlider`,
`NSCursor` with cursor rects, `NSPasteboard` (CF_UNICODETEXT both ways), `NSAlert` and
modal sessions (`runModal`, disabled owner window). Done, awaiting Windows verification:
`NSOpenPanel`/`NSSavePanel` over `IFileDialog`. Decision: Ctrl maps to `.command` and
the Windows key to `.control`. Field editor (2026-10-29): `NSText`/`NSTextView` are
hand-written (layout with wrapping, caret and selection, mouse selection, key-binding
selectors, copy/cut/paste, `NSTextInputClient` marked text); `NSTextField` edits through
the window's field editor (`fieldEditor(_:for:)`), Return commits and keeps the field
editing with everything selected, Tab/Backtab move focus via
`selectKeyView(following:/preceding:)`. Input methods reach the first responder through
`PlatformWindowOwner.platformWindowTextInput()`; since ADR-0047 every platform's input
method (TSF or IMM32 on Windows, text-input-v3 on Wayland, XIM on X11) drives the client
through `NSTextInputContext` and one shared session.

## M3: DirectX 12 presentation

Replace the Direct2D HWND render target with a DXGI flip-model swap chain on a D3D12
device; D2D draws through `D3D11On12`. Per-monitor-v2 DPI, HDR surfaces, vsync and
`NSWindow.displaysWhenScreenProfileChanges` equivalents.

Status (2026-10-28): M3a merged (PR #1, built by the Windows session): windows present
through an `IDXGISwapChain1` (flip-sequential, 2 buffers, BGRA, vsync) with an
`ID2D1DeviceContext` drawing into a back-buffer `ID2D1Bitmap1`; D3D11 device with WARP
fallback and the HWND target as a last resort (`APPKITWIN_LEGACY_D2D=1` forces it);
device loss goes through the existing recreate path; `APPKITWIN_DXGI_DEBUG=1` prints
live DXGI objects. Partial repaint (2026-11-03): swap-chain targets draw into a persistent canvas bitmap; `end_draw` blits the canvas into the back buffer and presents through `Present1` with the repainted rect as the dirty region, so a frame repaints (Direct2D work) and recomposes (DWM) only what `InvalidateRect` marked, while the blit keeps both alternating buffers whole; transparent (composition) windows repaint whole, since their cleared pixels must meet the DWM backdrop (`APPKITWIN_TRACE=1` prints `win32 paint dirty` with the rect). Text antialiasing is
forced to grayscale on the swap chain so frames match the HWND target. Monitor DPI
changes (2026-11-03): a window dragged between monitors of different scale keeps its
point size (WM_DPICHANGED sizes the frame from the point size at the new DPI, including
the menu bar and non-client insets from `AdjustWindowRectExForDpi`), the Direct2D target
takes the new DPI and the swap-chain canvas is resized by the WM_SIZE that follows, the
hosted DirectComposition tree is re-placed and its surfaces re-rasterised at the new
scale, and the core marks the whole window for repaint, sets every layer's
`contentsScale`, posts `didChangeBackingPropertiesNotification` and sends
`viewDidChangeBackingProperties` down the tree; a window that opens on a monitor whose
DPI differs from the system's is sized for that monitor at creation. `NSScreen.screens`
carries each monitor's effective DPI and `NSWindow.screen` is the monitor the HWND is on
(`MonitorFromWindow`). `BackingScaleTests` drives this on the host backend
(`HostWindow.setBackingScaleFactor`): point size kept, `lastImage` and a drawn rect's
pixel extent doubled, text ink doubled, a hosted layer scene rebuilt at the new scale,
`viewDidChangeBackingProperties` on every view, `window.screen` following the move.
Verified on Windows 11 with a 150% primary and a 100% secondary monitor: HelloWindow,
opened on the 150% monitor and dragged 150% → 100% → 150% (both directions of a scale
change), keeps its point size, text is crisp on both, nothing is clipped, a resize on
150% repaints cleanly, the Glass window's backdrop, corners and buttons are sharp at
150%, and a native-pixel crop of the Metal tab looks unscaled (a visual judgment, not a
measurement). The trace shows `screen … scale` then `backing scale …` on each move;
`NSWindow` posts `didChangeScreenNotification` on such moves. Not exercised: dragging the Glass window
itself across monitors.
No redirection bitmap (2026-11-10): every window that will present through a swap chain
(a D3D11 device and DXGI 1.2 exist, `APPKITWIN_LEGACY_D2D` unset) is created with
`WS_EX_NOREDIRECTIONBITMAP`, so DWM allocates no legacy redirection surface and copies
nothing per frame; the bit is creation-only, so it is decided by `cd2d_presentation_available`
(probed once) rather than by the chrome, kept across `styleMask` changes, and windows
on the legacy `ID2D1HwndRenderTarget` keep their surface, as do windows that carry the
Win32 menu bar (titled app windows with a main menu): user32 draws the bar through GDI
into the redirection surface and the PC saw a black strip without one
(`Platform/Win32WindowPolicy.swift`, `Win32WindowPolicyTests`). Screenshot capture
(`cacheDisplay`, `HelloWindow --screenshot`) draws the view tree itself and does not read
the surface. HDR (2026-11-10, ADR-0016): `cd2d_display_hdr_info` reads the monitor's
`DXGI_OUTPUT_DESC1` (colour space, luminances) and `DISPLAYCONFIG_SDR_WHITE_LEVEL` /
`DISPLAYCONFIG_GET_ADVANCED_COLOR_INFO`; while the colour space is G2084/P2020 (or
advanced colour is on and the panel exceeds 80 nits) the window's chain is
`R16G16B16A16_FLOAT` with `DXGI_COLOR_SPACE_RGB_FULL_G10_NONE_P709`, the 8-bit sRGB canvas
is unchanged and `end_draw` runs it through Direct2D's colour-management (sRGB → scRGB)
and colour-matrix (× SDR white / 80) effects into the back buffer; a move onto a monitor
of the other kind rebuilds the chain, a changed white level rescales. `APPKITWIN_HDR=0|1`
forces the decision; `APPKITWIN_TRACE=1` prints `win32 window create … redirection
bitmap`, `win32 chrome … shadow`, and `win32 window … swap chain hdr|sdr …` with the
monitor's numbers. Awaiting verification on the PC (RTX 2070 SUPER).
Known limitation: screen frames are converted to points at each monitor's own scale, so
with mixed scales the point-space screen layout can overlap (window frames round-trip
exactly; only `NSScreen.frame` of secondary monitors is affected). Open: D3D12 +
D3D11On12 (only needed for Metal/M7 sharing).

## M4: Core Animation

`QuartzCore` over DirectComposition / `Windows.UI.Composition`: `CALayer` tree,
implicit animations, `CATransaction`, `CADisplayLink`, layer-backed `NSView`
(`wantsLayer`, `updateLayer`). This is what SwiftUI's rendering needs.

Status (2026-10-28): the QuartzCore module is real and cross-platform (pure Swift over
CGContext, so the macOS test run covers it): `CALayer` tree with geometry, transforms
(`CATransform3D`; a 3D rotation or a perspective `sublayerTransform` reaches
DirectComposition as a full 4x4 through the visual's effect group; the software compositor
and the host backend's reference compositor draw it in perspective since 2026-11-10: a layer
whose plane map is projective is flattened to pixels and drawn through the projection as a
mesh of affine cells, `convert`/`hitTest` go through the inverse projection, single-sided
layers showing their back are culled, and `CATransformLayer` orders its sublayers by
projected depth; ADR-0005 "3D transforms", `LayerPerspectiveTests`, the Animation
example's flip card in [comparisons.md](comparisons.md)), flipped geometry, masks, corner radius, borders, contents images,
shadows, hit testing and coordinate conversion; `CAShapeLayer`,
`CAGradientLayer` (banded), `CATextLayer` (drawn by AppKit's string drawing),
`CATransformLayer`, `CAScrollLayer`, `CAReplicatorLayer`, `CAConstraintLayoutManager`;
`CATransaction` with completion blocks; explicit and implicit animations (`CABasicAnimation`,
`CAKeyframeAnimation`, `CASpringAnimation`, `CAAnimationGroup`, `CATransition` as a fade)
with timing functions and fill modes; `CADisplayLink`. Presentation is a software
compositor: the layer tree is rendered into the window's CGContext on each frame; the
frame clock is a one-shot timer from the platform backend (`scheduleFrame`, WM_TIMER on
Windows). AppKit: `wantsLayer` makes the subtree layer-backed (views draw through
`CALayerDelegate`), `layer =` hosts a foreign tree, `animator()` plus `NSAnimationContext`
animate frame/alpha on layer-backed views, `displayLink(target:selector:)`. Offscreen
effects (2026-11-03): the software compositor renders a subtree to pixels when it needs
them, through a bitmap CGContext on every platform, for group opacity (`opacity` < 1 with
sublayers composites the subtree once, `allowsGroupOpacity`), blurred shadows (the
subtree's alpha, or `shadowPath`, blurred by three box passes with `shadowRadius` as the
standard deviation and cached while nothing changes; `shadowOffset` in the layer's own
orientation) and alpha masks (a mask with contents, sublayers or a delegate multiplies
the subtree's alpha; shape and rounded-rect masks stay clip paths). Native hosts flatten
such layers into one rasterised node, so DirectComposition shows the same pixels;
SwiftUI's `.shadow` sets the view's layer shadow. `LayerEffectsTests` checks the pixels.
Native hosting (2026-10-29, ADR-0005): a fully layer-backed window hands its tree to the platform
as a retained scene (`PlatformWindow.hostLayerScene`, nodes with transform/opacity/clip and
versioned `draw` closures; masks, shadows and sublayer transforms flatten their subtree);
the host backend's reference compositor matches the software composite in tests. The
DirectComposition visual tree (PR #5, `cd2d_comp_*` in CD2D, `Win32Window.hostLayerScene`)
reproduces the software output on the Windows machine and drops the animating badge from
8.4 % to 0.6 % of a core; `APPKITWIN_SOFTWARE_LAYERS=1` forces the software compositor and
HelloWindow `--no-layer-backing` leaves views unbacked. A layer draws only within its
bounds in both paths (as on macOS). Not done: group opacity (the software compositor
applies opacity per primitive, DirectComposition per subtree), blurred shadows, `mask`
alpha masks (shape masks clip to the path), `CAMetalLayer`/`CAOpenGLLayer` presentation
(M7). A DPI change re-rasterises the hosted tree at the new scale (M3 status,
`BackingScaleTests.testLayerBackedViewsRerasteriseAtTheNewScale`).

## M5: Auto Layout and view controllers

`NSLayoutConstraint`, `NSLayoutAnchor`, `NSStackView` (Cassowary solver),
`NSViewController` / `NSWindowController` / `NSSplitViewController` / `NSTabViewController`.

Status (2026-10-28): done on macOS, awaiting Windows verification. A kiwi-style Cassowary
solver (`Layout/Cassowary.swift`) and a layout engine (`Layout/LayoutEngine.swift`) that
rebuilds the tableau per pass from the active constraints of a window's view tree, with
intrinsic content sizes through hugging / compression priorities, frames of views that
translate their autoresizing mask pinned, layout guides, `fittingSize`. Engine coordinates
are y-down so constants keep Apple's sign conventions across flipped and unflipped views.
`NSLayoutConstraint` (activation on the common ancestor, priorities, identifiers, the
visual format language with metrics, predicates, priorities and alignment options),
anchors (`NSLayoutXAxisAnchor`/`YAxisAnchor`/`Dimension`, `anchorWithOffset`, system
spacing), `NSLayoutGuide`, `layoutMarginsGuide`/`safeAreaLayoutGuide` (the bounds).
`NSStackView` generates constraints like AppKit's (gravity areas, fill, fillEqually,
fillProportionally, equalSpacing, equalCentering, custom spacing, edge insets, alignment,
hidden-view detaching with delegate calls). `NSViewController` (view loading, lifecycle
calls driven by the view entering/leaving a window, children, responder chain, modal
presentation, transitions), `NSWindowController` (lazy window loading, content view
controller), `NSSplitView` (manual layout with holding priorities, divider dragging and
cursors, collapse) + `NSSplitViewItem` + `NSSplitViewController` (sidebar/inspector
toggles), `NSTabView` (drawn tab strip, selection by click) + `NSTabViewItem` +
`NSTabViewController`. Not done: incremental solver updates (each pass rebuilds), RTL
leading/trailing, baselines beyond `baselineOffsetFromBottom`, popovers, storyboards/nibs,
`NSSplitViewItem` accessory view controllers. Sheets are attached since ADR-0019 (M15).

## M6: SwiftUI hosting seam

`NSHostingView`, `NSHostingController`, `NSViewRepresentable`, `NSViewControllerRepresentable`,
`NSHostingSizingOptions`. At this point a SwiftUI implementation can be developed
against this AppKit.

Status (2026-10-28): done (`Sources/AppKit/Hosting/NSHostingSeam.swift`). Apple keeps these
types in SwiftUI and reaches AppKit through private hooks; here the hooks are the public
seam: content conforms to `NSHostingContent` and produces an `NSHostingRoot` (attach /
detach, `contentDidChange`, `environmentDidChange`, `sizeThatFits(proposal)`, `layout(in:)`,
immediate-mode `draw`, event handling, responder hit testing); the host side is
`NSHostingRootHost` (host view, window, backing layer, environment, invalidation, display
links, ideal-size changes). `NSHostingView` (layer-backed, flipped, intrinsic size from the
root, events forwarded to the root first), `NSHostingController` (`sizingOptions`,
`preferredContentSize`, `sizeThatFits(in:)`), `NSHostingSizingOptions`,
`NSViewRepresentable` / `NSViewControllerRepresentable` with coordinators and contexts, and
`NSViewRepresentableHostingRoot` as the reference root. A SwiftUI port makes its `View`
refine `NSHostingContent` and builds its render tree on `CALayer`/`NSView` through the host.

## M3b: Frameless and translucent windows (after M3)

Requested test target: a borderless (or `.fullSizeContentView` + transparent title bar)
`NSWindow` with an `NSVisualEffectView`-style "liquid glass" backdrop. On Windows 11 that
maps to `WM_NCCALCSIZE` custom non-client handling (keeping DWM shadow/snap/resize),
`DwmExtendFrameIntoClientArea`, `DWMWA_SYSTEMBACKDROP_TYPE` (acrylic/mica) and
`DWMWA_WINDOW_CORNER_PREFERENCE`, with a premultiplied-alpha swap chain so the backdrop
shows through. Depends on M3's DXGI/DirectComposition presentation.

Status (2026-10-28): AppKit side done: `PlatformWindowChrome` (content into the title
bar, hidden title, transparent title bar, backdrop, transparency, shadow, movable by
background, rounded corners) derived from `NSWindow` properties and pushed to the
platform window; `platformWindowHitTest` decides caption vs client for dragging;
`NSVisualEffectView` (materials map to Mica/Acrylic behind the window, translucent tint
otherwise; HUD and dark materials carry the vibrant dark appearance). `NSAppearance`
with effective-appearance inheritance (application → window → view) and dynamic semantic
`NSColor`s (light and dark values resolved while a view draws; the application follows
the Windows theme). HelloWindow: Help > Glass Window. Win32 side done and verified on Windows 11 Pro 25H2
(build 26200.9711): windows whose content covers the frame (`fullSizeContentView` or
borderless) keep their Win32 styles but answer `WM_NCCALCSIZE` so the client area is the
whole window (maximised windows are inset by the frame), extend the DWM frame by one pixel
so the shadow and rounded corners stay, and answer `WM_NCHITTEST` with 8-px resize bands
and `NSWindow`'s caption/client decision; DWM attributes map the chrome (system backdrop
Mica/Mica Alt/Acrylic, corner preference, non-client rendering off for `hasShadow == false`,
immersive dark mode from the app theme); transparent windows present through a
premultiplied composition swap chain under a DirectComposition visual
(`cd2d_target_create_composition_swapchain`), cleared to transparent each frame.
Borderless shadow (2026-11-10): a non-resizable borderless window has no frame DWM could
shadow, so it gets `WS_THICKFRAME` while `hasShadow` is true (the client area still
covers the window, `WM_NCHITTEST` reports no resize edges, maximised insets follow the
frame), the frame is extended one pixel as for every custom frame and
`DWMWA_BORDER_COLOR` is `DWMWA_COLOR_NONE` for borderless windows, so the shadow shows
without a border line, on translucent windows too; `hasShadow = false` drops the frame,
the extension and non-client rendering. The shadow is DWM's rectangular (rounded) one,
not the alpha-shaped shadow of macOS. `WS_EX_NOREDIRECTIONBITMAP` is now set at
creation for every swap-chain window (M3 status). Window buttons (2026-11-03): a `.fullSizeContentView`
window draws AppKit's close/miniaturize/zoom buttons at its top-left on every platform
(`NSWindowButtons.swift`, an overlay root above the content view, hit-tested first, grey
when the window is not key, glyphs on hover); `standardWindowButton(_:)` returns them,
`NSWindow` handles `performClose:`/`performMiniaturize:`/`performZoom:` from menus and the
buttons, and `miniaturize`/`deminiaturize`/`zoom` reach the platform (`ShowWindow`,
`XIconifyWindow`/`_NET_WM_STATE`, `xdg_toplevel_set_minimized`/`set_maximized`).
Windows caption buttons (2026-11-10, ADR-0022): the backend picks the look
(`PlatformBackend.windowButtonStyle`); on Win32 the row shows minimise, maximise/restore
and close at the top-right in Windows 11's style (46-point flat cells, Fluent glyphs,
hover and pressed fills, the close in `#C42B1C`), the window's hit test names the
buttons (`PlatformWindowHitRegion.closeButton`/`.miniaturizeButton`/`.zoomButton`) and
`WM_NCHITTEST` answers `HTCLOSE`/`HTMINBUTTON`/`HTMAXBUTTON`, which gives the snap
layouts flyout on hover; the Win32 window tracks presses on them itself
(`WM_NCLBUTTONDOWN` → capture → the button's own mouse tracking) and ends hovers on
`WM_MOUSELEAVE`/`WM_NCMOUSELEAVE`. The snap layouts flyout turned out to depend on the
custom frame's `DwmExtendFrameIntoClientArea` margin: 1 px (the ADR-0016 shadow
extension) suppresses it, so opaque custom frames now extend by the 28 pt band and
translucent or backdrop windows by nothing, as Windows Terminal does. The unified toolbar starts at the left and keeps its
trailing edge clear of the buttons. The row is a flipped strip across the band, so
buttons an application moves through `standardWindowButton(_:)` stay where it put them.
macOS keeps its real buttons; X11 and Wayland keep the traffic lights.

Rounded non-opaque windows (2026-11-16): DWM's system backdrop fills the window rectangle
behind every translucent pixel, so a non-opaque window whose behind-window effect views
leave part of it uncovered, or clip it to corners rounder than DWM's 8 pt, gets no DWM
backdrop (`Win32WindowPolicy.systemBackdrop`; `PlatformWindowChrome.backdropCoversWindow`
and `backdropCornerRadius` carry the shape) and its uncovered pixels stay at alpha 0. Such
windows on a custom frame also drop DWM's border line. Hidden or removed effect views no
longer ask for the backdrop (FramelessWindow's Backdrop checkbox).

## M7: Metal translation layer (separate track)

Only needed for `MTKView`/`CAMetalLayer` and apps that use Metal directly. Options to
evaluate when we get here: a Swift `Metal` module over D3D12 (shader translation via
Metal Shading Language → DXIL is the hard part) or over Vulkan via SPIR-V. Not a
prerequisite for SwiftUI.

Status (2026-10-28): decided in ADR-0004. `Sources/Metal` has Metal's object model as
protocols (`MTLDevice`, queues, command buffers, render/blit/compute encoders, buffers,
textures, libraries, pipeline states, drawables, descriptors, the common enums) and
`MTLReferenceDevice`: CPU resources, blits, render-pass clears, command-buffer
completion, library scanning (MSL or HLSL entry points), no rasterization. `Sources/MetalKit`
has `MTKView`/`MTKViewDelegate` on AppKit's display link, presenting reference drawables
through CoreGraphics. `Sources/CMetalD3D12` fixes the C interface of the Direct3D 12
backend (device, queue/fence, buffers, textures, HLSL compile, PSOs, command lists, HWND
swap chain) and implements it: hardware adapter (WARP fallback), fence-synchronised
command lists with resource retention, CPU-mapped buffers, default-heap textures with
upload/readback staging, dxc (shader model 6) with a d3dcompiler 5.1 fallback, PSOs over
one shared root signature, render passes with clears, draws, copies, and an HWND flip
swap chain (at the time compiled but not yet used by MTKView; presentation is below). On Windows
`MTLCreateSystemDefaultDevice()` returns the D3D12 device unless
`APPKITWIN_METAL_REFERENCE=1`; HelloWindow's Metal tab draws an HLSL triangle on it
(`HelloWindow --metal`, `--metal-selftest` for offscreen checks). Shaders: HLSL/DXIL
first. MSL (2026-10-28, ADR-0006): `MSLTranslator` translates the practical Metal Shading
Language subset to HLSL at the source level (stage attributes → semantics, buffers /
textures / samplers → the shim's register layout, `constexpr sampler`s bound by the device,
column-major matrices with `mul`, intrinsic renames, `half` → `float`, kernels with
`[numthreads]`), with line-numbered diagnostics for the rest; `makeLibrary(source:)`
detects the dialect on every device so MSL function names work unchanged. Covered by
`MSLTranslatorTests` on macOS; `HelloWindow --metal-msl` draws the triangle from MSL and
`--metal-selftest` renders an MSL pipeline. Open on the shim: pointer-style buffer
arguments (`StructuredBuffer` tables in `space1`) and compute dispatch.

Windows presentation (2026-11-04): `MTKView`'s backing layer is a `CAMetalLayer`, and on a
window whose layer tree DirectComposition hosts (`NSWindow._hostsLayersNatively`; the view
asks the content view for `wantsLayer`, as every macOS window is layer-backed) the D3D12
device renders into `MTLD3D12SwapChain`, a flip-model DXGI swap chain created for
composition (`CreateSwapChainForComposition`, FLIP_SEQUENTIAL, two buffers, vsync
present). Its `IDXGISwapChain1` travels as the layer's `_nativeContent` into the scene node
and becomes the content of the node's visual (`cd2d_comp_tree_set_swapchain`), so the
frame is shown pixel for pixel at the visual's origin and the label subview composites
above it. The chain follows `drawableSize` (window resizes, `viewDidChangeBackingProperties`
on a DPI change) and a resize renders a frame at the new size at once. Elsewhere (the host
backend, `APPKITWIN_SOFTWARE_LAYERS=1`, the reference device) the drawable is a texture
read back and drawn through CoreGraphics, as before; `--metal-log` prints which path a
frame took. Every Metal command queue executes on the device's one direct queue, the
queue the chain is created on: a composition back buffer written from any other D3D12
queue removes the device with DXGI_ERROR_ACCESS_DENIED (seen on WARP and the RTX 2070),
and commit is synchronous anyway. The shim gained region texture copies (`cm_commandlist_copy_texture_region`),
and CPU-side blit work (fills, buffer ↔ texture copies through staging) now executes the
GPU commands recorded before it first, so a readback after a copy sees the copy. Tests on
Windows (WARP on CI, the GPU on the test PC): `MetalD3D12DeviceTests` (every MSL sample
of `MSLTranslatorTests` plus HelloWindow's HLSL and MSL compiled per stage, triangles from
HLSL and MSL, blit regions and order, the composition swap chain presenting, keeping and
resizing its buffers) and `MetalD3D12ParityTests` (the Vulkan parity scene and a
presented `MTKView` frame against the reference device). Verified on the test PC (RTX
2070 SUPER, DISPLAY1 150%, DISPLAY2 100%) at 405241c: the Windows suite 242 tests, 0
failures; HelloWindow's Metal tab presents through the swap chain on both monitors
(657x411 pixels at 150%, 438x274 at 100%, the device name in `--metal-log`), crisp
edges; a real corner drag at 150% printed four new sizes during the drag with the
triangle drawing throughout and no black flashes; `SetWindowPos` resizes at 100% and
the DPI re-size on a cross-monitor move each rendered crisp at the new size.

Linux presentation (2026-11-10, PR #35; ADR-0012, ADR-0042): the Vulkan device renders
into a `VkSwapchainKHR` on a native surface the window places under the view, a child X
window (`VK_KHR_xlib_surface`) or a desynchronised `wl_subsurface` given the window's buffer
scale (`VK_KHR_wayland_surface`), through `PlatformWindow.makePresentationSurface(frame:)`
and `MTLVulkanSwapChain`. `nextDrawable` acquires an image with a semaphore and a fence and
moves it into `GENERAL`; the drawable's `present()` moves it to `PRESENT_SRC` signalling the
image's semaphore, which `vkQueuePresentKHR` waits on; everything runs on the device's one
queue. FIFO is vsync, `displaySyncEnabled = false` takes MAILBOX or IMMEDIATE where offered;
resizes and backing-scale changes re-create the chain and draw at once, and out-of-date or
suboptimal chains are re-created at the next acquire. A device that cannot present, a
format the surface refuses (lavapipe and `rgba16Float` on some surfaces) or
`APPKITWIN_METAL_READBACK=1` keep the readback path, naming the reason in
`_presentationError`. ADR-0042 (2026-11-17) closed the gaps of views that do not draw every
frame: `viewDidHide` (now also sent for a hidden ancestor, as on macOS) drops the surface,
`setFrameOrigin` and window paints re-place it, a paused view no longer draws on paints
(Apple's explicit-drawing mode, every platform), and `HelloWindow --metal-selftest` compares
a presented frame against the reference device (through the chain under Xvfb in CI,
readback headless). Verified in the container on lavapipe: X11 under Xvfb and Wayland under
the headless sway, `MetalVulkanPresentationTests` and the Metal tab (screenshots in
`docs/screenshots/`). Open: a view partly outside the content area gets a clipped surface
while its chain stays `drawableSize` (X11 should get the unclipped child window, Wayland a
`wp_viewporter` crop), and subviews of an `MTKView` composite under the surface on Linux.

## M8: Linux backend

New `Platform/Linux` (Wayland/X11 + Vulkan + Skia or Cairo for `CGContext`). The core
and the SwiftUI layer should need no changes; that is the test of the architecture.

Status (2026-10-28): groundwork in place: `CoreGraphics/CGContextCairo.swift` (the
Direct2D context's API over Cairo, plus bitmap contexts), `CCairo`/`CX11` system library
modules, and `Platform/Linux` (Xlib windows with Cairo backing surfaces, a poll()-based
event loop that also serves posted blocks and the frame clock, key/mouse translation
with the same Ctrl-as-Command convention, cursors, PangoCairo text, PNG images, an
in-process pasteboard, zenity file dialogs; no native menu bar). The core needed no
changes beyond widening non-Darwin conditionals. `tools/linux/Dockerfile` builds on
`swift:6.2-noble`, runs the test suite on the host backend (`APPKITWIN_HOST_BACKEND=1`)
and HelloWindow under Xvfb for a screenshot (the sample renders fully: text, paths,
controls, scroll view, the Core Animation badge). The test suite runs on Linux
(2026-10-29, 71/71 on the host backend): swift-corelibs-xctest cannot call `@MainActor`
test methods, so test classes are nonisolated and each body runs in
`MainActor.assumeIsolated`; the CI job requires the run to pass.

Wayland (2026-10-28): `WaylandBackend`/`WaylandWindow` next to the X11 classes, over a
`CWayland` C target (libwayland-client, wayland-cursor, xkbcommon, and the xdg-shell and
xdg-decoration protocol tables as checked-in wayland-scanner output;
`tools/linux/gen-wayland-protocols.sh` regenerates them). Registry binding of
compositor, shm, seat, outputs, `xdg_wm_base` and `zxdg_decoration_manager_v1`;
xdg_toplevel windows with title, app id, min/max size, server-side decorations when the
compositor offers them, configure/resize through `platformWindowDidChangeFrame`, close
requests through `platformWindowShouldClose`/`WillClose`; two wl_shm buffers copied from
the same persistent Cairo backing surface the X11 window draws into (dirty rect clipped,
`wl_surface.damage_buffer`), surface frame callbacks firing the `scheduleFrame` clock
early (the 1/60 s timer remains the fallback); the poll()-based loop reads the display fd
with `prepare_read`/`read_events`. Input: xkbcommon keymaps from the seat with the same
Ctrl-as-Command mapping, `charactersIgnoringModifiers` from the level-0 keysym, pointer
motion/buttons/axis (one notch = 3 lines, batched per `wl_pointer.frame`) in content
coordinates, double-click counting; HiDPI by taking the largest scale of the outputs the
surface entered and `set_buffer_scale` (`WaylandScaleTests` checks the rule, and
`run-wayland.sh` moves HelloWindow to a second headless output at scale 2 and checks the
backing-scale trace and the unchanged logical size; X11 has one scale per display from
`Xft.dpi`, so no window ever changes scale there); cursors from the wl_cursor theme
(`XCURSOR_THEME`/`XCURSOR_SIZE`). Selection: Wayland when `WAYLAND_DISPLAY` is set and
the connection succeeds, else X11; `APPKITWIN_LINUX_BACKEND=x11|wayland` forces one;
`APPKITWIN_HOST_BACKEND=1` is unchanged. Verified in the container with
`tools/linux/run.sh --wayland`: sway 1.9 headless (pixman renderer, no seat), grim
screenshot in the README, plus an interaction pass through a virtual pointer and wtype
(clicks add dots at the right points, the text field takes typed text, the wheel
scrolls the list, the compositor's close request terminates the app). Client-side decorations
(2026-11-10, ADR-0015): without xdg-decoration, or when the compositor answers client
side, the window decorates itself (`ClientSideDecorationLayout`): title band with the
standard buttons and title drawn by `NSWindow`, shadow and border by the backend, window
geometry reported to the compositor, moves and resizes through `xdg_toplevel`;
`APPKITWIN_WAYLAND_DECORATIONS=client` forces it under sway for the screenshot. Not
covered on Wayland: window positions (`frame.origin` is never honoured; `mouseLocation` is relative
to the window under the pointer), `makeKey`/`orderBack` (no focus requests; xdg-activation
not used), key repeat, touch and tablet input, fractional scaling, the cursor-shape
protocol, `wp_viewporter`, and a GPU path. Input methods (text-input-v3) since ADR-0047.

Selections and drag and drop (2026-11-03, ADR-0011 stage B): the X11 pasteboard is the
CLIPBOARD selection (served from a hidden selection window; TARGETS, TIMESTAMP and INCR
on the way in) and drags use XDND 5 in both directions; on Wayland the clipboard and
drags go through the seat's data device (`wl_data_device_manager` v3, data sources
answering `send` over pipes, offers read the same way, an shm icon surface for the drag
image). `X11DragDropTests` and `X11ClipboardTests` run under Xvfb in `tools/linux/run.sh`
against a second X client in the test process.

Open on Linux: JPEG via gdk-pixbuf, a Wayland seat in the container to drive data
device tests. Input methods: XIM on X11, text-input-v3 on Wayland (ADR-0047).

## M10: SwiftUI stack modules

The modules a SwiftUI implementation needs beside AppKit, each declared only on Windows
and Linux so the macOS build and tests run against Apple's.

Combine (2026-10-28, ADR-0008): `Sources/Combine` is OpenCombine 0.14.0 (MIT) renamed to
`Combine`, with `OpenCombineFoundation` and `OpenCombineDispatch` merged in and their
`OCombine` namespaces flattened to Apple's shape (`NotificationCenter.publisher(for:)`,
`Timer.publish(...)`, `RunLoop`/`DispatchQueue`/`OperationQueue: Scheduler`,
`URLSession.dataTaskPublisher`, `JSONEncoder: TopLevelEncoder`), the C++ helper target
replaced by `NSLock`-based Swift, and `Publishers.Merge`/`MergeMany`/`CombineLatest`
added since upstream has not implemented them. `Tests/AppKitTests/CombineTests.swift`
is the specification: it passes against Apple's Combine on macOS and against the port in
the Linux container.

Combine gaps closed (2026-11-10): `Publishers.CollectByTime` with
`Publishers.TimeGroupingStrategy` (`.byTime`, `.byTimeOrCount`) and
`collect(_:options:)`, written from Apple's behaviour as observed on macOS under a
virtual-time scheduler (the `testCollectByTime*` tests run against both): a repeating timer
from subscription, a firing publishes the buffer only when non-empty and demanded (otherwise
it is kept), full `count` buffers and the completion are delivered through the scheduler,
finishing flushes regardless of demand, failure drops the buffer, `.byTimeOrCount` asks
upstream for `count` per unit of demand; deliveries are queued in order so a concurrent
scheduler cannot reorder them (as the Delay fix). Upstream's `Optional.OCombine`/
`Result.OCombine` disambiguation namespaces (and `.ocombine`) were flattened to Apple's
`Optional.Publisher`/`Result.Publisher`. An audit of the public symbols, argument labels and
conformances against Apple's `Combine.swiftinterface` and the Combine parts of Foundation's
and Dispatch's interfaces (`Timer.TimerPublisher`, `NotificationCenter.Publisher`,
`URLSession.DataTaskPublisher`, the `RunLoop`/`DispatchQueue`/`OperationQueue` schedulers,
`ImmediateScheduler`, `Debounce`/`Throttle`/`Timeout`/`MeasureInterval`, `Share`/
`Multicast`/`MakeConnectable`/`Autoconnect`, `Record`/`Future`/`Deferred`, the subjects,
`@Published`/`ObservableObject`, the async `values`) found nothing else missing. Not
implemented: `NSObject.KeyValueObservingPublisher` and `publisher(for:options:)`, which
need Objective-C key-value observing; corelibs Foundation has none.
Windows is unverified until the next Windows session (nothing platform-specific beyond
`DebugBreak()` and corelibs Foundation).

## M10: Third-party SwiftUI libraries (Examples/LibraryCompat)

Status (2026-11-10): `Examples/LibraryCompat` builds eight popular SwiftUI packages against
this SwiftUI; seven build on the macOS host build (Nuke and NukeUI since the second round:
`Sendable` `NSImage`/`NSColor`, AppKit re-exporting ImageIO and Core Image, image decoding off
the main actor, `AsyncImage`, `Material`, the deprecated `.accessibility(...)` spellings,
`@preconcurrency` representables), two on Windows and Linux where the rest stop at one upstream
guard each; the per-library verdicts and the remaining gaps are in
[compatibility/swiftui-libraries.md](compatibility/swiftui-libraries.md). Landed for it:
`Gradient`/`LinearGradient` (drawn as bands; no `CGGradient` yet), `.mask`, `PreferenceKey`
with `preference`/`anchorPreference`/`transformPreference`/`onPreferenceChange` and
resolved anchors, `.rotation3DEffect`, `.task`, `.redacted`, `.blendMode`, `PreviewProvider`,
`Image` from `CGImage`, `Color`/`NSColor`/`CGColor` bridging, `Color.Resolved`, `View`
being main-actor isolated as Apple's is; then the `Layout` protocol, `AlignmentID` and
`ViewDimensions` with guides aligned in stacks (real text baselines), `Grid`/`GridRow`,
`GridItem`/`LazyVGrid`/`LazyHGrid`, `InsettableShape` and the shape transforms,
`Path` elements and trimming, `ShapeStyle` strokes with a full `StrokeStyle`, `.position`,
`.zIndex`, `LabelStyle`, `AttributeScopes.SwiftUIAttributes` rendered by `Text`,
`Font.Width`/small caps, `Text.LineStyle`, `@ScaledMetric`, `AnyShapeStyle`,
`transformEnvironment`, `backgroundPreferenceValue`/`overlayPreferenceValue`,
`LocalizedStringKey` format specifiers, `NSFontManager` trait conversions, memoised layout
measurement, and on Windows and Linux the `CoreGraphics` submodule map
(`import CoreGraphics.CGGeometry`) with `Foundation`/`FoundationNetworking` re-exported.
Follow-ups:

- Upstream: SwiftUICharts (`Color.systemsBackground` switch), NetworkImage
  (`Foundation`-only `URLSession` extension), WrappingHStack, Defaults and Nuke (`!os(macOS)`
  means UIKit), SwiftUI-Introspect (`ObjectiveC`); an `ObjectiveC` shim stays out of scope.
- Rendering: SF Symbol glyphs for `Image(systemName:)` (markdown list bullets), text
  attachments for `Text(Image)`, `Font.Width` and small caps applied to the font, secondary
  and tertiary `foregroundStyle` levels, explicit alignment guides (`.alignmentGuide`,
  `ViewDimensions[explicit:]`), `RadialGradient`/`AngularGradient`, `CGGradient` in
  CoreGraphics on Windows and Linux (Direct2D and Cairo both have gradient brushes).
- Compositing blend modes in the software and DirectComposition compositors (`.blendMode`
  sets the layer's compositing filter; nothing applies it yet).
- Nuke on Windows and Linux, once its UIKit guard is fixed upstream: Core Image and the
  ImageIO C API (`CGImageSourceCreateWithData`, the `kCGImageSource…` keys) in the port's
  ImageIO.
- `HStack` space distribution: a multi-word `Text` next to a `Spacer` is proposed less than
  its ideal width and wraps (the LibraryCompat tab title "Nuke + NukeUI").

### Real apps (Examples/DailyTodo, Examples/MDVault)

Status (2026-11-12): the first whole third-party app, Daily To Do (MIT, 1,075 lines, a plain
SwiftPM package), is vendored unmodified under `Examples/DailyTodo` and builds against the
port on all three platforms; its self-checks run on the macOS and Linux CI jobs and its two screens are
hosted end to end in `SwiftUIRealAppTests` (the Windows PC run is in the pull request). Landed
for it: `ContentUnavailableView`, `LabeledContent` with `LabeledContentStyle`, `FormStyle`
(`formStyle(.grouped)` boxes the rows), and presented content (`.sheet`, `.popover`)
inheriting the presenting view's environment (its environment objects first of all). Shimmed
for it off macOS at first, under Apple's module names: `UserNotifications` (printed the
reminder) and `ServiceManagement` (reported no login item); both are now the port's own
modules (ADR-0043) and the shims are gone. Per-gap detail in
[compatibility/swiftui-apps.md](compatibility/swiftui-apps.md). Follow-ups:

- ~~A real `UserNotifications` module (Windows toasts, `org.freedesktop.Notifications` on
  Linux) and `ServiceManagement` (the `Run` key / Startup folder, XDG autostart).~~ Done in
  ADR-0043.
- SF Symbol glyphs for `Image(systemName:)` (the toolbar gear, the empty state's check mark
  and the rows' arrow show no icon; the titles do), shared with the LibraryCompat follow-up.
- `NSImage(systemSymbolName:accessibilityDescription:)` is still `unimplemented()`.
- The Windows run (2026-11-13) fixed in the port: the window title from the navigation
  title and the app name without `.exe`, `windowResizability(.contentSize)` as a size
  range, scroll views and lists taking a stack's leftover height, the field editor
  following its binding, strikethrough drawing, the date picker keeping its field across
  updates, custom toolbar buttons not dragging the window, the system close box, bursts
  of injected text (`VK_PACKET`), and a last-window-closed policy off macOS (terminate
  unless a status item or the delegate says otherwise); the idle spin went with them. The
  re-check's round: menus taller than the screen scroll (arrow bands, wheel, keyboard), a
  sheet with a toolbar keeps its frame across parent layouts, scroll views lay rows out
  against the new size, a bare executable takes its window's navigation title as its app
  name, and the NavigationStack draws no title row at the root. Third round: the menu view
  draws only its visible rows (a 400-row menu repainting whole starved the Win32 pump)
  and a pop-up opens with its selected item highlighted; fourth: the keyboard steps from
  the pop-up's selected item, and the sheet repaints whole after its slide (a stale top
  band). Left: the sheet slide resizing the HWND every step on Win32 (2–3 s; clip
  instead) and the first Up after a click in the date field. The busy core while the
  sheet was open is fixed: the textual date picker's draw invalidated its own control on
  every paint through its stepper cell's `isEnabled` setter, and each paint on Win32
  re-laid the content out and re-evaluated the sheet's body with a fresh primitive tree
  (the 400-item pop-up rebuilt per pass; the pop-up primitive now fills its control only
  on attach). An idle-sheet test counts measurements, layouts and invalidations per frame.

The second app (2026-11-16), MD Vault (MIT, 1,773 lines, built with plain `swiftc`
upstream), is document-based: a `DocumentGroup` over a `FileDocument`, an `NSTextView`
representable as the editor, a SwiftUI Markdown viewer, commands reading `@FocusedValue`.
Landed for it: SwiftUI's document scenes over NSDocument (`Sources/SwiftUI/Documents.swift`:
the group's own document controller, `_HostingDocument`, the document File menu, edited
state that follows the text view's undo), focused values (`Sources/SwiftUI/FocusedValues.swift`,
the menu bar rebuilt when the key window's values change), `.disabled` reaching menu items,
`Commands.body` on the main actor, `HierarchicalShapeStyle` and `foregroundStyle(_:)` for any
style, `Font(_: NSFont)`, the `textSelection` API, links in attributed text, NSDocument's
class members `open`, `UTType(importedAs:)` returning the Info.plist declaration off macOS,
the app name from `APPKITWIN_INFO_PLIST`, and launching after the scenes ran. It is based on
PR 79 (delegate defaults that let typing through; text undo). Follow-ups:

- `@preconcurrency` on the port's main-actor annotations (apigen and Core), so Swift 5 apps
  written against Apple's Objective-C-imported AppKit get warnings instead of errors (the
  app's one source change).
- `Text(AttributedString)` on the Windows toolchain (plain text there until 6.4).
- Selecting and copying `Text` under `textSelection(.enabled)`; clicking links in `Text`.
- The About panel's name from `APPKITWIN_INFO_PLIST`.

## M11: Accessibility

Status (2026-11-04, ADR-0013): see the status table. The core builds a snapshot tree
from the NSAccessibility answers of its views (`Platform/Accessibility.swift`), which
`Win32Window` serves to UI Automation and the X11/Wayland backends serve to AT-SPI2.
Verification: `AccessibilityTests` on the host backend (macOS and the Linux container),
`AtspiTests` plus `tools/linux/atspi-probe.py` under Xvfb with an accessibility bus
(the probe presses the check box, sets the slider and the text field over D-Bus), and
UI Automation clients on the Windows machine (PowerShell's UIA client read the tree and
invoked every pattern; `tools/windows/uia-events.ps1` saw the focus, toggle, value and
text events while tabbing through HelloWindow and typing; inspect.exe could not be driven
remotely, and Narrator could not be heard by the remote session).

Follow-ups (2026-11-10, ADR-0013 "Follow-ups"): menus and menu items in the tree (live
while open, the menu bar under the application on AT-SPI, the system's MenuBar proxy on
Win32), pop-up button items while open, SwiftUI control parity (Slider label and step,
Picker label, ProgressView), mixed-DPI frames through each window's own client origin
and scale, `NSAccessibilityElement` virtual elements, custom actions (AT-SPI named
actions, UIA child buttons) and structure events naming the added or removed child.
Tests: `AccessibilityFollowUpTests` (host backend), new cases in `AtspiTests` and
`UIAutomationTests`; `atspi-probe.py --expect-hello` walks the menu bar and the colour
pop-up, `uia-events.ps1 -Walk` does the same on Windows. Custom rotors are modelled and
stored (ADR-0037: `NSAccessibilityCustomRotor`, its item results and search parameters,
`accessibilityCustomRotors` on views and virtual elements, the search-key constants) but
not yet exposed to UI Automation or AT-SPI for navigation. Not yet: rotor navigation, the
AT-SPI `Cache` interface, text granularities finer than the whole text on AT-SPI.

## M12: Audio

Status (2026-11-10, ADR-0014 and ADR-0028): see the status table. The ADR-0014 follow-ups
are in (ADR-0028): `AVAudioUnitTimePitch` and `AVAudioUnitVarispeed` (a phase vocoder with
identity phase locking and a variable-ratio band-limited resampler), `AVAudioPlayer.rate`,
`AVAudioConverter` for linear PCM, `AVAudioSourceNode`/`AVAudioSinkNode`, scheduled files
streamed from disk, CAF, input capture (`AVAudioInputNode`, `AVAudioRecorder`), device
selection (`AVAudioPlayer.currentDevice`, the port's `AVAudioEngine._outputDeviceUID` and
`_inputDeviceUID`) and `AVAudioEngineConfigurationChange` on default-device changes and
unplugs. Follow-ups: the other effects and generators (delay, distortion, reverb,
sampler), `AVAudioEnvironmentNode`, codecs in `AVAudioConverter`/`AVAudioFile` (AAC, ALAC,
FLAC, MP3), `AVAudioSession` for apps written against iOS, ALSA capture, transient
handling in the time stretcher.

## Reference projects

- [SwiftOpenUI](https://github.com/codelynx/swiftopenui) (MIT): a SwiftUI reimplementation
  with a stable Win32 + Direct2D + DirectWrite backend in Swift (`BackendWin32`, `CWin32`).
  Reference for COM-from-Swift idioms and DirectWrite access (M1/M2), and a candidate
  SwiftUI core to host on this AppKit once the M6 seam exists. It bypasses AppKit entirely.

## Explicit non-goals

- Loading nibs, storyboards or `NSKeyedArchiver` archives produced on macOS.
- Running macOS binaries. This is a source-level port.
- Pixel-identical rendering of system controls. Controls follow Windows conventions
  where AppKit leaves appearance to the system.

## M15: Colour and font panels

Done when (ADR-0031):

- `NSColorPanel.shared` opens from `orderFrontColorPanel:` (the application, the toolbar
  item, a colour well) with the wheel, slider, list and crayon pickers, sends
  `changeColor:` continuously or on mouse up, and the document's `NSTextView` colours its
  selection. Done.
- `NSColorWell` activates the panel, follows it, drags and accepts colours. Done.
- `NSFontPanel.shared` opens from `orderFrontFontPanel:`, lists the installed families
  and faces, and `changeFont:` converts the text view's selection through
  `NSFontManager.convert(_:)`; the Font menu's traits and sizes use the same path. Done.
- `NSFontDescriptor.matchingFontDescriptors` and `NSFontCollection` answer from the
  installed fonts on all three platforms. Done on macOS and Linux; Windows by reading.
- Verified on the Windows PC (the panels beside a Win32 window, `APPKITWIN_COLOR_PANEL=native`). Pending.
