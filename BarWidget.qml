import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "clock" as ClockParts
import "clock/Model.js" as ClockModel

// Date, time and weather in one bar item. A click opens one card holding
// Omarchy's world clock (spinning globe, people in each city), its calendar,
// and its full weather panel side by side. Right click walks the date/time
// formats like the stock clock; middle click opens the timezone picker.
//
// The three panels are copies of Omarchy's own (clock/, elsewhen/, weather/),
// changed only to hand their content to this card through PanelSlot.qml.
BarWidget {
  id: root
  moduleName: "io.github.coryabarnes.time-weather"

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ---- The bar label

  property date displayDate: wallClock.date
  // A bar down the side of the screen stacks short lines, as the stock clock
  // does, with the weather icon as the last one.
  readonly property string configuredFormat: vertical
    ? setting("verticalFormat", "HH\n—\nmm")
    : setting("format", "ddd d MMM HH:mm")
  readonly property string configuredAltFormat: vertical
    ? setting("verticalFormatAlt", "dd\nMMM\n'W'ww\n''yy")
    : setting("formatAlt", "d MMMM 'W'ww yyyy")
  readonly property var formatRing: ClockModel.clockFormatRing(configuredFormat, configuredAltFormat, ClockModel.clockFormats(vertical))
  readonly property bool showsSeconds: ClockModel.clockNeedsSeconds(configuredFormat)
  // Day and month names follow the Omarchy language, not the system locale.
  readonly property var formatLocale: Qt.locale(I18n.formatLocale)

  function formatted(date) {
    var week = ClockModel.isoWeekLiteral(date.getFullYear(), date.getMonth(), date.getDate())
    week = week.split("").map(function(digit) { return I18n.formatNumber(digit) }).join("")
    return date.toLocaleString(root.formatLocale, configuredFormat.replace(/ww/g, week))
  }

  readonly property var weather: weatherLoader.item
  // "showWeather": false keeps the bar to the date and time; the card still
  // has the forecast.
  readonly property bool showWeather: String(setting("showWeather", true)) !== "false"
  readonly property string weatherText: {
    if (!showWeather || !weather || weather.label === "") return ""
    return weather.reportTempNum !== "" ? weather.label + " " + weather.reportTempNum + "°" : weather.label
  }
  readonly property var verticalLines: {
    var lines = formatted(displayDate).split("\n")
    if (showWeather && weather && weather.label !== "") lines.push(weather.label)
    return lines
  }
  readonly property string labelText: weatherText !== ""
    ? formatted(displayDate) + "   " + weatherText
    : formatted(displayDate)

  // The cycled format is written to shell.json, so it sticks.
  function cycleFormat() {
    var current = String(configuredFormat)
    var next = ClockModel.nextClockFormat(formatRing, current)
    if (next === "" || next === current) return
    var entry = { id: root.moduleName }
    for (var key in root.settings) if (key !== "id") entry[key] = root.settings[key]
    entry[vertical ? "verticalFormat" : "format"] = next
    root.settings = entry
    if (root.bar && root.bar.shell && typeof root.bar.shell.updateEntryInline === "function")
      root.bar.shell.updateEntryInline(root.moduleName, entry)
  }

  ClockParts.WallClock {
    id: wallClock
    step: root.showsSeconds ? 1000 : 60000
    onDateChanged: root.displayDate = date
  }

  // Omarchy resyncs its own clock after a wake by IPC to omarchy.clock, which
  // this widget is not. A cheap look every few seconds catches the same case.
  Timer {
    interval: 5000
    running: true
    repeat: true
    onTriggered: if (Math.abs(Date.now() - wallClock.date.getTime()) > wallClock.step + 2000) root.resync()
  }

  function resync() {
    wallClock.resync()
    if (clockLoader.item) clockLoader.item.resync()
  }

  function refresh() {
    root.displayDate = new Date()
    var all = root.panels()
    for (var i = 0; i < all.length; i++) if (all[i] && all[i].refresh) all[i].refresh()
  }

  // ---- The three panels. Loaded at startup, as the stock widgets are, so
  //      the weather keeps the bar label current while the card is closed.

  Loader {
    id: worldLoader
    source: "elsewhen/Panel.qml"
    visible: false
    onLoaded: root.inject(item)
  }
  Loader {
    id: clockLoader
    source: "clock/Panel.qml"
    visible: false
    onLoaded: root.inject(item)
  }
  Loader {
    id: weatherLoader
    source: "weather/Panel.qml"
    visible: false
    onLoaded: root.inject(item)
  }

  // In keyboard order: world clock, calendar, weather.
  function panels() { return [worldLoader.item, clockLoader.item, weatherLoader.item] }

  // They all share this widget's shell.json entry; their settings have
  // different keys (cities and people, weekStartDay, unit, and so on).
  function inject(target) {
    if (!target) return
    target.bar = root.bar
    target.settings = root.settings
    target.anchorItem = button
    target.hostWidget = root
    target.slot.host = root
  }

  function injectAll() {
    var all = panels()
    for (var i = 0; i < all.length; i++) inject(all[i])
  }

  onBarChanged: injectAll()
  onSettingsChanged: injectAll()

  // ---- Opening and closing. Shape contract for shell.summon/hide/toggle:
  //      open/close/opened on the bar-widget root.

  property bool opened: false
  property bool popoutSwitchClosing: false
  property int focusIndex: 0

  function ensureContent() { panel.ensureContent() }

  function open() { openAt(0) }

  // Opens with the keyboard on one of the three: 0 the world clock, 1 the
  // calendar, 2 the weather.
  function openAt(index) {
    if (opened) { focusPanel(index); return }
    var all = panels()
    if (!all[0] || !all[1] || !all[2]) return
    panel.ensureContent()
    focusIndex = index
    opened = true
    all[0].open()
    all[1].open()
    all[2].openFromHotkey()
  }

  function close() {
    if (!opened) return
    opened = false
    var all = panels()
    for (var i = 0; i < all.length; i++) if (all[i] && all[i].opened) all[i].close()
  }

  function togglePanel() { opened ? close() : open() }

  function closeForPopoutSwitch() {
    popoutSwitchClosing = true
    close()
    Qt.callLater(function() { root.popoutSwitchClosing = false })
  }

  // Escape in any of the three closes that panel; the card goes with it.
  Connections {
    target: worldLoader.item
    function onOpenedChanged() { if (!worldLoader.item.opened && root.opened) root.close() }
  }
  Connections {
    target: clockLoader.item
    function onOpenedChanged() { if (!clockLoader.item.opened && root.opened) root.close() }
  }
  Connections {
    target: weatherLoader.item
    function onOpenedChanged() { if (!weatherLoader.item.opened && root.opened) root.close() }
  }

  // Tab and Shift+Tab move the keyboard between the three.
  readonly property var focusedContent: {
    var p = panels()[focusIndex]
    return p && p.slot ? p.slot.loadedContent : null
  }

  function focusPanel(index) {
    focusIndex = (index + 3) % 3
    var target = focusedContent
    if (target) target.forceActiveFocus()
  }

  // A click inside one of the three brings the keyboard to it. It waits a
  // beat first: a click on a text field (add a city, the weather location)
  // gives that field the keyboard, and it must keep it.
  function focusFromPointer(index) {
    focusIndex = index
    Qt.callLater(function() {
      var target = root.focusedContent
      if (!root.opened || !target || root.focusIndex !== index) return
      var held = target.Window.activeFocusItem
      for (var item = held; item; item = item.parent) if (item === target) return
      target.forceActiveFocus()
    })
  }

  // A hotkey for one of the three: opens the card on it, moves to it when the
  // card is open elsewhere, and closes the card when it is already there.
  function togglePanelAt(index) {
    if (opened && focusIndex === index) close()
    else openAt(index)
  }

  function cycleFocus(from, direction) {
    var at = panels().indexOf(from)
    focusPanel((at < 0 ? focusIndex : at) + (direction < 0 ? -1 : 1))
  }

  readonly property real openPanelIndicatorWidth: button.labelWidth

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  ShellIpc {
    target: "io.github.coryabarnes.time-weather"
    function open(): void { root.open() }
    function close(): void { root.close() }
    function show(): void { root.open() }
    function hide(): void { root.close() }
    function toggle(): void { root.togglePanel() }
    function refresh(): void { root.refresh() }
    function resync(): void { root.resync() }
    function cycleFormat(): void { root.cycleFormat() }
    function world(): void { root.togglePanelAt(0) }
    function calendar(): void { root.togglePanelAt(1) }
    function weather(): void { root.togglePanelAt(2) }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.vertical ? "" : root.labelText
    labelVisible: !root.vertical
    hasVisualContent: root.vertical ? root.verticalLines.length > 0 : text !== ""
    fixedHeight: root.vertical ? root.verticalLines.length * Style.bar.iconSlot : -1
    horizontalMargin: 8.75
    verticalPadding: 8.75
    tooltipText: strings.t("tooltip")
    // Text to read, not an icon to press: a click never shrinks it.
    pressFeedbackButtons: Qt.NoButton

    onPressed: function(b) {
      if (b === Qt.RightButton) root.cycleFormat()
      else if (b === Qt.MiddleButton) { if (root.bar) root.bar.run("omarchy-menu-timezone") }
      else root.togglePanel()
    }

    Column {
      visible: root.vertical
      anchors.fill: parent

      Repeater {
        model: root.vertical ? root.verticalLines : []

        OpticalGlyph {
          required property string modelData
          width: button.width
          height: Style.bar.iconSlot
          text: modelData
          fontFamily: button.fontFamily
          fontSize: modelData.length > 3 ? button.fontSize * 0.9 : button.fontSize
          color: button.foreground
        }
      }
    }
  }

  // ---- The card: the world clock beside the calendar, and the weather
  //      across the full width under them.

  readonly property int worldWidth: Style.space(340)
  readonly property int calendarWidth: Style.space(480)
  readonly property int columnGap: Style.space(26)
  readonly property int rowGap: Style.space(18)
  readonly property int boardWidth: worldWidth + calendarWidth + columnGap * 2 + Style.spacing.hairline

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    centerOnBar: false
    focusTarget: root.focusedContent
    // contentWidth counts the card's padding and border too.
    contentWidth: panel.fittedContentWidth(root.boardWidth + panel.padding * 2 + Style.space(4))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: Item {
      id: board
      anchors.fill: parent
      implicitHeight: upper.height + weatherBlock.height + root.rowGap * 2 + Style.spacing.hairline

      readonly property color foreground: root.bar ? root.bar.foreground : Commons.Color.foreground

      readonly property real calendarHeight: calendarView.item ? calendarView.item.implicitHeight : 0
      readonly property real worldHeight: worldView.item ? worldView.item.implicitHeight : 0
      // The world clock may run taller than the calendar (many cities, or the
      // big globe), but never so tall that the weather leaves the screen:
      // past that its own list scrolls.
      readonly property real upperRoom: panel.availableCardHeight - panel.verticalContentInset
        - weatherBlock.height - root.rowGap * 2 - Style.spacing.hairline
      readonly property real upperHeight: Math.max(calendarHeight, Math.min(worldHeight, Math.max(calendarHeight, upperRoom)))

      // A short cascade on open: world clock, calendar, then weather, each
      // rising a few pixels as it fades in. The card's own grow comes first.
      property real revealWorld: 0
      property real revealCalendar: 0
      property real revealWeather: 0

      function reveal() {
        cascade.stop()
        revealWorld = 0; revealCalendar = 0; revealWeather = 0
        cascade.start()
      }

      ParallelAnimation {
        id: cascade
        NumberAnimation { target: board; property: "revealWorld"; to: 1; duration: Style.duration(200); easing.type: Easing.OutCubic }
        SequentialAnimation {
          PauseAnimation { duration: Style.duration(50) }
          NumberAnimation { target: board; property: "revealCalendar"; to: 1; duration: Style.duration(200); easing.type: Easing.OutCubic }
        }
        SequentialAnimation {
          PauseAnimation { duration: Style.duration(100) }
          NumberAnimation { target: board; property: "revealWeather"; to: 1; duration: Style.duration(200); easing.type: Easing.OutCubic }
        }
      }

      Connections {
        target: root
        function onOpenedChanged() { if (root.opened) board.reveal() }
      }
      Component.onCompleted: if (root.opened) reveal()

      Row {
        id: upper
        width: parent.width
        height: board.upperHeight
        spacing: root.columnGap

        Loader {
          id: worldView
          width: root.worldWidth
          height: parent.height
          sourceComponent: worldLoader.item ? worldLoader.item.slot.content : null
          onLoaded: worldLoader.item.slot.loadedContent = item
          opacity: board.revealWorld
          transform: Translate { y: (1 - board.revealWorld) * Style.space(8) }
          PointHandler { onActiveChanged: if (active) root.focusFromPointer(0) }
        }

        Rectangle {
          width: Style.spacing.hairline
          height: parent.height
          color: board.foreground
          opacity: 0.1 * board.revealCalendar
        }

        Loader {
          id: calendarView
          width: root.calendarWidth
          height: item ? item.implicitHeight : 0
          sourceComponent: clockLoader.item ? clockLoader.item.slot.content : null
          onLoaded: clockLoader.item.slot.loadedContent = item
          opacity: board.revealCalendar
          transform: Translate { y: (1 - board.revealCalendar) * Style.space(8) }
          PointHandler { onActiveChanged: if (active) root.focusFromPointer(1) }
        }
      }

      Rectangle {
        id: rule
        anchors.top: upper.bottom
        anchors.topMargin: root.rowGap
        width: parent.width
        height: Style.spacing.hairline
        color: board.foreground
        opacity: 0.1 * board.revealWeather
      }

      Item {
        id: weatherBlock
        anchors.top: rule.bottom
        anchors.topMargin: root.rowGap
        width: parent.width
        height: weatherView.item ? weatherView.item.implicitHeight : 0

        Loader {
          id: weatherView
          anchors.fill: parent
          sourceComponent: weatherLoader.item ? weatherLoader.item.slot.content : null
          onLoaded: weatherLoader.item.slot.loadedContent = item
          opacity: board.revealWeather
          transform: Translate { y: (1 - board.revealWeather) * Style.space(8) }
          PointHandler { onActiveChanged: if (active) root.focusFromPointer(2) }
        }
      }
    }
  }
}
