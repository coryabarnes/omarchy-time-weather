import QtQuick
import QtQuick.Shapes
import qs.Commons
import "Model.js" as Model
import "../elsewhen"

// The sun's path today: an arc from sunrise to sunset over a horizon line,
// with the sun where it is now. After dark the moon, in tonight's phase,
// takes the same arc from sunset to the next sunrise, its path and glow in
// the foreground color. Without the next sunrise to time the night by, the
// sun rests on the horizon at the end it set at (or will rise from), dimmed.
Item {
  id: arc

  // { hour, minute } in the place's own time, and the minute of the day there now.
  property var sunrise: null
  property var sunset: null
  property real nowMinutes: 0
  property string sunriseText: ""
  property string sunsetText: ""
  // Tomorrow's sunrise ({ hour, minute }, null if unknown) and the moon's phase
  // (0 new .. 0.5 full), for the night.
  property var nextSunrise: null
  property string nextSunriseText: ""
  property real moonPhase: 0
  property color foreground: "white"
  property color accent: "white"
  property string fontFamily: ""
  // False while the card is closed, so opening it sends the sun along its path.
  property bool shown: true

  readonly property real riseMinutes: sunrise ? sunrise.hour * 60 + sunrise.minute : 0
  readonly property real setMinutes: sunset ? sunset.hour * 60 + sunset.minute : 0
  readonly property bool known: !!sunrise && !!sunset && setMinutes > riseMinutes
  readonly property bool up: known && nowMinutes >= riseMinutes && nowMinutes <= setMinutes
  // The night so far (null by day or when it can't be timed): see Model.nightArc.
  readonly property var night: Model.nightArc(riseMinutes, setMinutes,
    nextSunrise ? nextSunrise.hour * 60 + nextSunrise.minute : null, nowMinutes)
  // 0 at sunrise, 1 at sunset; before sunrise 0, after sunset 1.
  readonly property real progress: !known ? 0
    : Math.max(0, Math.min(1, (nowMinutes - riseMinutes) / (setMinutes - riseMinutes)))
  // The sun and the moon each glide to their own place. They are kept apart so
  // that at sunset the sun doesn't sweep back as the moon starts from the left:
  // each fades out where it is while the other fades in at its own spot.
  property real sunDrawn: shown ? progress : 0
  Behavior on sunDrawn { NumberAnimation { duration: Style.duration(300); easing.type: Easing.OutCubic } }
  // The moon keeps its last place when the night ends, so it fades out there.
  property real nightProgress: 0
  onNightChanged: if (night) nightProgress = night.progress
  Component.onCompleted: if (night) nightProgress = night.progress
  property real moonDrawn: shown ? nightProgress : 0
  Behavior on moonDrawn { NumberAnimation { duration: Style.duration(300); easing.type: Easing.OutCubic } }

  readonly property real sunSize: Style.space(10)
  readonly property real radiusX: (width - sunSize * 2) / 2
  readonly property real radiusY: skyHeight - sunSize
  readonly property real skyHeight: height - labels.height - Style.space(6)
  readonly property real centerX: width / 2
  readonly property real horizonY: skyHeight
  readonly property real angle: Math.PI * (1 + sunDrawn)
  readonly property real moonAngle: Math.PI * (1 + moonDrawn)
  // Sunrise is on the left; a right-to-left layout flips the whole item.
  readonly property real sunX: centerX + radiusX * Math.cos(angle)
  readonly property real sunY: horizonY + radiusY * Math.sin(angle)
  readonly property real moonX: centerX + radiusX * Math.cos(moonAngle)
  readonly property real moonY: horizonY + radiusY * Math.sin(moonAngle)

  implicitWidth: Style.space(190)
  implicitHeight: Style.space(92)
  visible: known

  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer

    // The whole path, faint.
    ShapePath {
      strokeColor: Qt.rgba(arc.foreground.r, arc.foreground.g, arc.foreground.b, 0.22)
      strokeWidth: 1.5
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: arc.centerX; centerY: arc.horizonY
        radiusX: arc.radiusX; radiusY: arc.radiusY
        startAngle: 180; sweepAngle: 180
      }
    }
  }

  // The part already traveled: the sun's in the accent by day, the moon's in
  // the foreground at night. Each fades out where it is as the other fades in.
  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    opacity: arc.up ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
    ShapePath {
      strokeColor: arc.accent
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: arc.centerX; centerY: arc.horizonY
        radiusX: arc.radiusX; radiusY: arc.radiusY
        startAngle: 180; sweepAngle: Math.max(0.01, 180 * arc.sunDrawn)
      }
    }
  }
  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    opacity: arc.night ? 0.55 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
    ShapePath {
      strokeColor: arc.foreground
      strokeWidth: 2
      fillColor: "transparent"
      capStyle: ShapePath.RoundCap
      PathAngleArc {
        centerX: arc.centerX; centerY: arc.horizonY
        radiusX: arc.radiusX; radiusY: arc.radiusY
        startAngle: 180; sweepAngle: Math.max(0.01, 180 * arc.moonDrawn)
      }
    }
  }

  // The horizon.
  Rectangle {
    x: 0
    y: arc.horizonY
    width: parent.width
    height: Style.spacing.hairline
    color: arc.foreground
    opacity: 0.22
  }

  // A soft glow behind each, then the sun, or at night the moon.
  Rectangle {
    width: arc.sunSize * 2.2
    height: width
    radius: width / 2
    x: arc.sunX - width / 2
    y: arc.sunY - height / 2
    color: arc.accent
    opacity: arc.up ? 0.22 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
  }
  Rectangle {
    width: arc.sunSize * 2.2
    height: width
    radius: width / 2
    x: arc.moonX - width / 2
    y: arc.moonY - height / 2
    color: arc.foreground
    opacity: arc.night ? 0.12 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
  }
  Rectangle {
    width: arc.sunSize
    height: width
    radius: width / 2
    x: arc.sunX - width / 2
    y: arc.sunY - height / 2
    color: arc.up || arc.night ? arc.accent : arc.foreground
    opacity: arc.night ? 0 : arc.up ? 1 : 0.35
    Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
  }
  MoonDot {
    width: arc.sunSize
    height: width
    x: arc.moonX - width / 2
    y: arc.moonY - height / 2
    color: arc.foreground
    phase: arc.moonPhase
    opacity: arc.night ? 1 : 0
    visible: opacity > 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(300) } }
  }

  Item {
    id: labels
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    height: riseLabel.implicitHeight

    Text {
      id: riseLabel
      anchors.left: parent.left
      textFormat: Text.PlainText
      text: arc.night ? arc.sunsetText : arc.sunriseText
      color: Qt.darker(arc.foreground, 1.4)
      font.family: arc.fontFamily
      font.pixelSize: Style.font.bodySmall
    }
    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: !arc.night ? arc.sunsetText
        : arc.night.toMinutes === arc.riseMinutes ? arc.sunriseText : arc.nextSunriseText
      color: Qt.darker(arc.foreground, 1.4)
      font.family: arc.fontFamily
      font.pixelSize: Style.font.bodySmall
    }
  }
}
