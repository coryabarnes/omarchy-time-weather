import QtQuick

// Stands in for KeyboardPanel inside the three copied panels (clock, world
// clock, weather). Each keeps its own state and logic, but instead of opening
// a card of its own it hands its content to the combined card in
// BarWidget.qml, which builds it, sets loadedContent, and owns the window,
// the open/close motion and the keyboard.
QtObject {
  id: slot

  // The KeyboardPanel properties the copied panels set; kept so they load
  // unchanged.
  property var anchorItem: null
  property var owner: null
  property var bar: null
  property bool open: false
  property bool centerOnBar: false
  property var focusTarget: null
  property real contentWidth: 0
  property real contentHeight: 0

  // The panel's content, built by the combined card.
  property Component content: null
  property var loadedContent: null
  readonly property real loadedContentHeight: loadedContent ? loadedContent.implicitHeight : 0
  // Read by the world clock to keep its big globe hidden while closed.
  readonly property bool visible: open

  // The combined widget, set when it loads the panel.
  property var host: null

  function ensureContent() {
    if (host && typeof host.ensureContent === "function") host.ensureContent()
    return loadedContent
  }

  function fittedContentWidth(width, cap) { return width }
  function fittedContentHeight(height, cap) { return height }
}
