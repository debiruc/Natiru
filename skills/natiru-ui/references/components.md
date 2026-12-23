# Natiru Component Reference

All public components live in `Natiru.Components` (recommended import: `import Natiru.Components as N`).

## Actions & Buttons

| Component | Base | Enums | Key Properties / Signals / Methods |
|---|---|---|---|
| `Button` | `Basic.Button` | `Variant(Primary\|Secondary\|Outline\|Ghost\|Link\|Danger)`, `Size(XS\|SM\|MD\|LG)` | `variant`, `size`, `pill`, `radius`, `iconCode`, `iconSource`, `trailingIconCode`, `trailingIconSource`, `iconOnly`, `loading`, `loadingText`, `pressScaleEnabled`; overridable `fillColor`, `borderColor`, `labelColor`, `baseRadius`, `targetHeight`, `fontSize`, `baseHPad` |
| `ButtonGroup` | `Item` | `Orientation(Horizontal\|Vertical)` | `orientation`, `equalWidth`; splices `Button`, `Input`, `ButtonGroupText`, `ButtonGroupSeparator` children automatically |
| `ButtonGroupText` | `Item` | — | `text`, `size` (`Button.XS..LG`), `iconCode`, `iconSource`, `pill`, `radius` |
| `ButtonGroupSeparator` | `Item` | `Orientation(Auto\|Vertical\|Horizontal)` | `orientation`, `color` |

## Form Inputs & Pickers

| Component | Base | Enums | Key Properties / Signals / Methods |
|---|---|---|---|
| `Input` | `FocusScope` | `Variant(Filled\|Outline\|Ghost)`, `Size(SM\|MD\|LG)` | `text`, `placeholderText`, `variant`, `size`, `invalid`, `readOnly`, `password`, `passwordToggle`, `clearable`, `mono`, `pill`, `radius`, `embedded`, `showSearchGlyph`, `leadingIconCode`/`Source`, `trailingIconCode`/`Source`, `prefixText`, `suffixText`, `validator`, `maximumLength`, `selectAllOnFocus`; overridable `fillColor`, `borderColor`, `iconColor`, `affixColor`, `baseRadius`, `targetHeight`, `hPad`; signals `accepted()`, `textEdited(text)`, `editingFinished()`, `cleared()`; methods `focusInput()`, `selectAll()`, `clear()` |
| `TextArea` | `FocusScope` | `Variant(Filled\|Outline\|Ghost)`, `Size(SM\|MD\|LG)`, `Resize(ResizeNone\|ResizeVertical\|ResizeBoth)` | `text`, `placeholderText`, `variant`, `size`, `invalid`, `readOnly`, `mono`, `radius`, `resize`, `autoResize`, `minRows`, `maxRows`, `maximumLength`, `showCount`, `clearable`, `tabChangesFocus`; overridable `fillColor`, `borderColor`, `countColor`, `gripColor`, `baseRadius`; methods `focusInput()`, `selectAll()`, `clear()`, `append()`, `insert()`, `resetSize()` |
| `Label` | `Item` | `Size(SM\|MD)` | `text`, `size`, `required`, `invalid`, `target` (clicking focuses/opens/toggles linked Natiru control and syncs disabled state) |
| `Select` | `FocusScope` | `Variant(Filled\|Outline\|Ghost)`, `Size(SM\|MD\|LG)` | `model` (strings or `{ value, label, description?, iconCode?, iconSource?, disabled? }`), `currentIndex`, `currentValue`, `placeholderText`, `clearable`, `invalid`, `pill`, `radius`, `maxPopupHeight`, `optionDelegate`; overridable `fillColor`, `borderColor`, `iconColor`, `baseRadius`, `targetHeight`; signals `selected(value, index)`, `cleared()`; methods `open()`, `close()`, `toggle()`, `clear()` |
| `Combobox` | `FocusScope` | `Variant(Filled\|Outline\|Ghost)`, `Size(SM\|MD\|LG)` | Single or `multiple: true` searchable picker; adds `selectedValues`, `maxVisibleTags`, `maxSelections`, `closeOnSelect`, `showFooter`, `searchText`, `filterLocally`, `filterFunction`, `creatable`, `createPrefix`, `loading`, `emptyText`, `optionDelegate`; supports `group` field on model items; signals `selected(value, index)`, `selectionChanged(values)`, `itemToggled(value, checked)`, `created(text)`, `cleared()`; methods `open()`, `close()`, `toggle()`, `clear()`, `toggleValue(val)`, `removeValue(val)` |
| `Checkbox` | `Basic.AbstractButton` | `Size(SM\|MD\|LG)`, `LabelPosition(Trailing\|Leading)` | `text`, `description`, `checked`, `indeterminate`, `invalid`, `size`, `labelPosition`, `triggerTarget` (pass parent Card to make whole card toggle checkbox); overridable `boxFill`, `boxBorder`, `boxSize`, `boxRadius` |
| `Radio` / `RadioGroup` | `Basic.AbstractButton` / `QtObject` | `Size(SM\|MD\|LG)`, `LabelPosition(Trailing\|Leading)` | Bind `group: myRadioGroup` and `value: "..."` on each `Radio`; `RadioGroup` exposes `value`, `checkedRadio`, signal `selected(value)`; `Radio` supports `description`, `invalid`, `triggerTarget`, overridable `ringFill`, `ringBorder`, `ringSize`, `dotSize` |
| `Toggle` | `Basic.AbstractButton` | `Size(SM\|MD\|LG)`, `LabelPosition(Trailing\|Leading)` | `checked`, `text`, `size`, `labelPosition`, `checkedIconCode`, `uncheckedIconCode`, `loading`, `triggerTarget`; overridable `trackFill`, `trackBorder`, `knobFill`, `glyphColor`, `trackWidth`, `trackHeight` |
| `Slider` | `Item` | `Size(SM\|MD\|LG)`, `ValueTip(Off\|OnDrag\|Always)` | `from`, `to`, `value`, `secondValue`, `stepSize`, `range` (dual-thumb), `orientation`, `size`, `showTicks`, `valueTip`, `valueFormatter`, `wheelEnabled`; signals `moved(value)`, `rangeMoved(start, end)`, `editingFinished()` |
| `DatePicker` | `Item` | `Variant(Filled\|Outline\|Ghost)`, `Size(SM\|MD\|LG)` | ISO strings `date` (`"YYYY-MM-DD"`), `time` (`"HH:MM"`), `showTime`, `minuteStep`, `disableFuture`, `minDate`, `maxDate`, `markedDates`, `showTrigger`, `anchorItem`, `popupAlignment`, `clearable`, `invalid`; signals `picked(date, time)`, `cleared()`, `monthNavigated(year, month)` |
| `DateRangePicker` | `Item` | `Variant(Filled\|Outline\|Ghost)`, `Size(SM\|MD\|LG)` | `startDate`, `endDate`, `startTime`, `endTime`, `recentHours`, `showTime`, `minuteStep`, `autoApply`, `showRecentHours`, `disableFuture`, `minDate`, `maxDate`, `markedDates`; signals `rangeApplied(startDate, endDate, startTime, endTime)`, `recentHoursApplied(hours)`, `cleared()`, `monthNavigated(year, month)` |

### `Select` / `Combobox` `optionDelegate` Roles
Declare any subset via `required property`:
- `modelData`, `entry`, `index`, `label` (`string`), `desc` / `description` (`string`), `iconCode` (`int`), `iconSource` (`string`), `hasIcon` (`bool`), `selected` (`bool`), `highlighted` (`bool`), `disabled` (`bool`), `multiple` (`bool`).

## Layout, Navigation & Containers

| Component | Base | Enums | Key Properties / Signals / Methods |
|---|---|---|---|
| `Surface` | `Item` | `Material(Solid\|Elevated\|Translucent)` | `material`, `radius`, `fillColor`, `borderColor`, `borderWidth`, `highlightEnabled`, `clipContent`, `padding`; propagates implicit size from children |
| `Card` | `Item` | `Variant(Solid\|Elevated\|Outline\|Ghost)` | `variant`, `title`, `description`, `radius`, `padding`, `spacing`, `interactive`, `selected`, `showHeaderDivider`, `showFooterDivider`; slots `headerExtra`, default `content`, `footer`; overridable `fillColor`, `borderColor`, `titleColor`; signal `clicked()` |
| `Divider` | `Rectangle` | `Orientation(Horizontal\|Vertical)` | Hairline divider (`Theme.hairline`) |
| `TabBar` / `Tab` | `Item` / `Basic.AbstractButton` | `TabBar`: `Variant(Segmented\|Line\|Ghost)`, `Size(SM\|MD\|LG)`, `IndicatorSide(Leading\|Trailing)` | `TabBar`: `variant`, `size`, `orientation`, `currentIndex`, `currentValue`, `equalWidth`, `accentIndicator`, `radius`, signal `activated(value, index)`; `Tab`: `value`, `text`, `iconCode`, `iconSource`, `badge`, overridable `labelColor`, `iconColor`, `hoverFill` |
| `Accordion` / `AccordionItem` | `Item` | `Accordion`: `Variant(Bordered\|Separated\|Flush)`, `Size(SM\|MD\|LG)` | `Accordion`: `variant`, `size`, `multiple`, `collapsible`, `expandedValues`, `activeValue`, `spacing`, `radius`, `animated`, signal `toggled(value, expanded)`, methods `toggle`/`expand`/`collapse`/`expandAll`/`collapseAll`; `AccordionItem`: `value`, `title`, `subtitle`, `iconCode`, `iconSource`, `expanded`, `headerExtra`, default `content` |
| `Pagination` | `FocusScope` | `Variant(Full\|Simple)`, `Size(SM\|MD)` | `pageCount`, `currentPage` (0-based), `pageSize`, `totalCount`, `selectionCount`, `variant`, `size`, `pageSizeOptions`, `itemLabel`, `showTotal`, `showPageSize`, `showPageInfo`, `siblingCount`; signals `pageChanged(page)`, `pageSizeSelected(size)` |
| `ScrollRail` | `Item` | — | `flickable`, `wheelHandler`, `orientation`, `autoHide`, `hideDelay`, `idleOpacity`, `draggable`; method `reveal()` |
| `SmoothWheelHandler` | `Item` | — | `flickable`, `orientation`, `stepSize`, `duration`, `chainToParent`; methods `stop()`, `scrollTo(target, animated)`, `scrollBy(delta)`, `pinToEnd()` |

## Data Display & Identity

| Component | Base | Enums | Key Properties / Signals / Methods |
|---|---|---|---|
| `Table` / `TableColumn` | `Item` / `QtObject` | `Table`: `SelectionMode(None\|Single\|Multiple)`, `Size(SM\|MD)` | `Table`: `rows` (array of JS objects), `columns` (declare `TableColumn` children or list), `selectionMode`, `selectedRow`, `selectedRows`, `size`, `striped`, `showCheckboxColumn`, `sortable`, `sortKey`, `sortDescending`, `columnFilters`, `paginated`, `pageSize`, `currentPage`, `rowClickable`, `keyboardNavigation`, `emptyText`, `emptyDescription`, `emptyTemplate`; `TableColumn`: `key`, `title`, `width`, `stretch`, `minWidth`, `maxWidth`, `alignment`, `sortable`, `sort`, `mono`, `elide`, `resizable`, `formatter`, `headerTemplate`, `cellTemplate` |
| `Avatar` / `AvatarGroup` | `Item` | `Avatar`: `Shape(Circle\|Rounded)`, `Size(XS\|SM\|MD\|LG)`, `Status(None\|Online\|Busy\|Away\|Offline)` | `Avatar`: `name`, `initials`, `source` (GPU SDF rounded clip), `size`, `shape`, `status`, `tint`, `autoColor`, `showRing`, `ringColor`; `AvatarGroup`: `model` or declarative `Avatar` children, `maxVisible`, `size`, `overlap`, `showOverflow` |
| `Attachment` / `AttachmentGroup` | `FocusScope` | `Attachment`: `Status(Idle\|Uploading\|Processing\|Error\|Done)`, `Size(XS\|SM\|MD)`, `Orientation(Horizontal\|Vertical)`, `MediaVariant(Icon\|Image)` | `Attachment`: `name`, `detail`, `status`, `size`, `orientation`, `mediaVariant`, `iconCode`/`Source`, `imageSource`, `interactive`, `removable`, signals `clicked()`, `removeRequested()`; `AttachmentGroup`: horizontal scrollable strip with `fadeColor`, `fadeWidth`, `spacing`, `snap` |
| `Badge` | `Item` | `Variant(Soft\|Solid\|Outline)`, `Tone(Neutral\|Accent\|Success\|Warn\|Danger\|Info)`, `Size(SM\|MD)` | `text`, `variant`, `tone`, `size`, `pill`, `dot`, `mono`, `iconCode`, `iconSource`; overridable `fillColor`, `borderColor`, `textColor`, `dotColor`, `radius` |
| `Kbd` | `Item` | `Size(SM\|MD)` | `text` (splits on `+`, preserves trailing `++`), `keys` (string array), `size`, `mono`; overridable `fillColor`, `textColor` |
| `Icon` | `Item` | — | `code` (`Lucide.<Name>`), `glyph`, `fontFamily` (defaults to `Theme.iconFontFamily`), `source` (image URL fallback), `size`, `color` |

## Overlays & Feedback

| Component | Base | Enums | Key Properties / Signals / Methods |
|---|---|---|---|
| `Modal` | `Basic.Popup` | `Size(SM\|MD\|LG\|XL)` | `size`, `customWidth`, `maxHeightRatio`, `title`, `description`, `radius`, `contentPadding`, `sectionSpacing`, `closable`, `closeOnScrimClick`, `closeOnEscape`, `showHeaderDivider`, `showFooterDivider`, `fillColor`, `borderColor`; slots `headerLeading`, `headerExtra`, default `content` (auto-scrollable), `footer`; methods `open()`, `close()` |
| `ConfirmDialog` | `Modal` | `Tone(Default\|Danger\|Warn)` | `tone`, `message`, `confirmText`, `cancelText`, `showCancel`, `iconCode`, `iconSource`, `loading`, `autoClose`, `extraContent`; signals `confirmed()`, `cancelled()`; method `ask(title, message)` |
| `Popover` | `Basic.Popup` | `Placement(Bottom\|Top\|Left\|Right)`, `Align(Start\|Center\|End)` | `anchorTarget`, `placement`, `align`, `offset`, `preferredWidth`, `minWidth`, `maxWidth`, `maxHeight`, `title`, `description`, `closable`, `fillColor`, `borderColor`, `headerExtra`, `footer`, default `content`; methods `openAt(anchor, placement?, align?)`, `toggleAt(...)`, `toggle()`, `dismiss()` |
| `Menu` / `MenuItem` / `MenuSection` / `MenuSeparator` | `Basic.Popup` / `Item` | — | `Menu`: `anchorTarget`, `anchorAlignment`, `minWidth`, `maxWidth`, `maxHeight`, `offset`, methods `openAt(anchor, align?)`, `toggleAt(...)`, `popupAt(source, localX, localY)`; `MenuItem`: `text`, `description`, `iconCode`, `iconSource`, `shortcut`, `destructive`, `checkable`, `checked`, `closeOnTrigger`, signal `triggered()` |
| `Tooltip` | `Basic.Popup` | `Placement(Top\|Bottom\|Left\|Right)` | `text`, `shortcut` (renders `Kbd`), `target` (defaults to parent), `placement`, `delay`, `offset`, `maxWidth`; triggers on hover and keyboard focus |
| `ToastHost` / `Toast` / `Toasts` | `Item` / `Item` / `QtObject` | `ToastHost`: `Position(TopLeft\|TopCenter\|TopRight\|BottomLeft\|BottomCenter\|BottomRight)`; `Toast`: `Tone(Neutral\|Info\|Success\|Warn\|Danger)` | `Toasts` singleton: `show`/`info`/`success`/`warn`/`error(title, description?, options?)`, `dismiss(id)`, `clear()`; `options`: `{ iconCode, iconSource, actionText, onAction, closable, duration, showProgress }`; `ToastHost`: `position`, `stacked`, `expanded`, `visibleStackCount`, `maxVisible`, `toastWidth`, `edgeMargin`, `spacing`, `stackOffset`, `listenGlobal`, `toastDelegate`, methods `push`/`dismiss`/`clear`/`dismissFront` |
| `Progress` | `Item` | `Variant(Bar\|Ring)`, `Size(SM\|MD\|LG)`, `Tone(Accent\|Success\|Warn\|Danger\|Info\|Neutral)` | `value`, `from`, `to`, `indeterminate`, `variant`, `size`, `tone`, `label`, `showValue`, `valueFormatter`, `animated` |
| `Spinner` | `Item` | `Size(XS\|SM\|MD\|LG)`, `Tone(Accent\|Neutral\|Muted)`, `LabelPosition(Trailing\|Bottom)` | `size`, `customSize`, `tone`, `color`, `strokeWidth`, `showTrack`, `running`, `text`, `labelPosition` |
| `ShimmerText` | `Item` | — | `text`, `running` (glyph-masked sweep on a layer effect shader; idle and software backends stay zero-FBO), `color`, `shimmerColor` (defaults to bright white in Dark, accent in Light), `duration`, `bandWidth`, `tilt`, and pass-through `font`, `renderType`, `elide`, `wrapMode`, `horizontalAlignment`, `verticalAlignment`, `maximumLineCount`, `textFormat` |
| `Skeleton` | `Item` | `Shape(Rounded\|Text\|Circle\|Pill)` | `shape`, `radius`, `animated`, `lines`, `lineHeight`, `lineSpacing`, `lastLineWidth`; overridable `baseColor`, `peakColor` |

### `ToastHost` `toastDelegate` Roles
Declare any subset via `required property`:
- `toastId` (`int`), `tone` (`int`), `title` (`string`), `description` (`string`), `iconCode` (`int`), `iconSource` (`string`), `actionText` (`string`), `closable` (`bool`), `duration` (`int`), `showProgress` (`bool`), `paused` (`bool`), `contentOpacity` (`real`), `shadowVisible` (`bool`), `depth` (`int`), `contentShown` (`bool`), `invokeAction` (`var` callable), `requestDismiss` (`var` callable).
