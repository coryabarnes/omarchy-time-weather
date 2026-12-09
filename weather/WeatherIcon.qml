import QtQuick
import qs.Commons

// The big condition icon, with a little weather of its own: clouds drift,
// rain and snow fall beneath them, a storm flickers, and a clear sky breathes.
// Still when `animated` is false or Omarchy's animations are off.
Item {
  id: icon

  property string text: ""
  // "sun", "moon", "cloud", "rain", "snow", "storm" or "" (see Model.iconMotion).
  property string motion: ""
  property bool animated: true
  property color color: "white"
  property string fontFamily: ""
  property real pixelSize: 64

  readonly property bool moving: animated && visible && motion !== "" && !Style.reduceMotion
  readonly property bool falling: moving && (motion === "rain" || motion === "snow")

  implicitWidth: glyph.implicitWidth
  implicitHeight: glyph.implicitHeight

  property real drift: 0
  property real breath: 1
  property real flash: 1

  Text {
    id: glyph
    textFormat: Text.PlainText
    text: icon.text
    color: icon.color
    font.family: icon.fontFamily
    font.pixelSize: icon.pixelSize
    x: icon.drift
    scale: icon.breath
    opacity: icon.flash
  }

  // Clouds of every kind wander a few pixels from side to side.
  SequentialAnimation {
    running: icon.moving && icon.motion !== "sun" && icon.motion !== "moon"
    loops: Animation.Infinite
    onRunningChanged: if (!running) icon.drift = 0
    NumberAnimation { target: icon; property: "drift"; from: 0; to: 3; duration: 2600; easing.type: Easing.InOutSine }
    NumberAnimation { target: icon; property: "drift"; from: 3; to: -3; duration: 5200; easing.type: Easing.InOutSine }
    NumberAnimation { target: icon; property: "drift"; from: -3; to: 0; duration: 2600; easing.type: Easing.InOutSine }
  }

  // A clear sky swells and settles, slowly.
  SequentialAnimation {
    running: icon.moving && (icon.motion === "sun" || icon.motion === "moon")
    loops: Animation.Infinite
    onRunningChanged: if (!running) icon.breath = 1
    NumberAnimation { target: icon; property: "breath"; from: 1; to: 1.05; duration: 3200; easing.type: Easing.InOutSine }
    NumberAnimation { target: icon; property: "breath"; from: 1.05; to: 1; duration: 3200; easing.type: Easing.InOutSine }
  }

  // Lightning: two quick dips, then a long wait.
  SequentialAnimation {
    running: icon.moving && icon.motion === "storm"
    loops: Animation.Infinite
    onRunningChanged: if (!running) icon.flash = 1
    PauseAnimation { duration: 3800 }
    NumberAnimation { target: icon; property: "flash"; to: 0.45; duration: 70 }
    NumberAnimation { target: icon; property: "flash"; to: 1; duration: 90 }
    NumberAnimation { target: icon; property: "flash"; to: 0.6; duration: 60 }
    NumberAnimation { target: icon; property: "flash"; to: 1; duration: 220 }
  }

  // Three drops or flakes fall from under the cloud, one after another.
  Repeater {
    model: icon.falling ? 3 : 0

    Rectangle {
      id: drop
      required property int index
      readonly property bool snow: icon.motion === "snow"
      readonly property real fallTime: snow ? 2100 : 900
      property real fall: 0

      width: snow ? 3 : 2
      height: snow ? 3 : 6
      radius: width / 2
      color: icon.color
      x: icon.drift + glyph.width * (0.3 + 0.2 * index) + (snow ? Math.sin(fall * Math.PI * 2) * 2 : 0)
      y: glyph.height * 0.84 + fall * Style.space(12)
      opacity: fall < 0.15 ? fall / 0.15 * 0.7 : (1 - fall) * 0.7

      SequentialAnimation {
        running: icon.falling
        loops: Animation.Infinite
        PauseAnimation { duration: drop.fallTime / 3 * drop.index }
        NumberAnimation { target: drop; property: "fall"; from: 0; to: 1; duration: drop.fallTime }
        PauseAnimation { duration: drop.fallTime / 3 * (2 - drop.index) }
      }
    }
  }
}
