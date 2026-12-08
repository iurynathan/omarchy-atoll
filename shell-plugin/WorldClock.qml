import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "ExpandedModel.js" as Model

Item {
  id: root
  required property string city
  required property string zone
  property bool clock24h: true
  property bool active: false
  property int offsetMinutesShift: 0
  property string language: "en"
  property string localLabel: "Local"
  // Cores e fonte da ilha (texto escolhido pelo usuário); sem tema, as do menu.
  property var theme: null
  readonly property color ink: theme ? theme.foreground : Commons.Color.menu.text
  readonly property string family: theme ? theme.family : Style.font.family
  // Deslocamento da cidade no instante mostrado (targetEpochMs): no horário
  // simulado ele pode ser outro, se o horário de verão mudar no intervalo.
  property var zoneOffsetMinutes: null
  property date referenceNow: new Date()

  readonly property var localeObj: Qt.locale(root.language || "en")
  readonly property real targetEpochMs: referenceNow.getTime() + root.offsetMinutesShift * 60000
  readonly property var computed: zoneOffsetMinutes === null ? null
    : Model.shiftedZoneParts(targetEpochMs, zoneOffsetMinutes, root.clock24h, localeObj.amText, localeObj.pmText)

  readonly property string time: computed ? computed.time : "—"
  readonly property string date: computed
    ? new Date(computed.year, computed.month, computed.day, 12).toLocaleDateString(localeObj, "ddd d MMM")
    : ""
  readonly property string relativeLabel: {
    if (zoneOffsetMinutes === null) return ""
    const localOffset = -new Date(targetEpochMs).getTimezoneOffset()
    return Model.formatRelativeOffset(zoneOffsetMinutes - localOffset, root.localLabel)
  }
  readonly property string periodGlyph: computed ? (computed.daytime ? "☀" : "☾") : ""

  implicitHeight: Style.space(64)

  function refresh() {
    referenceNow = new Date()
    if (active && !probe.running && !zoneCheck.running) zoneCheck.running = true
  }

  onActiveChanged: if (active) refresh()
  onZoneChanged: {
    zoneOffsetMinutes = null
    if (active) refresh()
  }
  onClock24hChanged: referenceNow = new Date()
  onOffsetMinutesShiftChanged: {
    referenceNow = new Date()
    if (active) shiftSettled.restart()
  }

  // Consulta o fuso do horário simulado quando o controle para, não a cada passo.
  Timer {
    id: shiftSettled
    interval: 400
    onTriggered: {
      if (probe.running || zoneCheck.running) restart()
      else root.refresh()
    }
  }

  // Com o controle parado, o horário simulado anda com o relógio e pode cruzar a
  // troca de horário: consulta o fuso de novo quando ele passa para outro minuto.
  property real probedMinute: NaN
  readonly property real simulatedMinute: Math.floor(referenceNow.getTime() / 60000) + offsetMinutesShift
  Timer {
    interval: 15000
    repeat: true
    running: root.active
    onTriggered: {
      root.referenceNow = new Date()
      if (root.offsetMinutesShift !== 0 && !shiftSettled.running && root.simulatedMinute !== root.probedMinute) root.refresh()
    }
  }
  Timer {
    interval: 300000
    repeat: true
    running: root.active
    onTriggered: root.refresh()
  }

  Process {
    id: zoneCheck
    command: ["test", "-f", "/usr/share/zoneinfo/" + root.zone]
    onExited: function(code) {
      if (code === 0) probe.running = true
      else root.zoneOffsetMinutes = null
    }
  }
  Process {
    id: probe
    command: ["env", "TZ=" + root.zone, "date", "--date=@" + Math.floor(root.targetEpochMs / 1000), "+%z"]
    onStarted: root.probedMinute = root.simulatedMinute
    stdout: StdioCollector {
      onStreamFinished: {
        root.zoneOffsetMinutes = Model.parseZoneOffset(text.trim())
        root.referenceNow = new Date()
      }
    }
    onExited: function(code) {
      if (code !== 0) root.zoneOffsetMinutes = null
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: Style.space(10)
    color: Util.alpha(root.ink, 0.035)
  }
  Column {
    anchors.left: parent.left
    anchors.leftMargin: Style.spacing.lg
    anchors.verticalCenter: parent.verticalCenter
    width: parent.width * 0.54
    spacing: Style.spacing.xxs
    Text {
      textFormat: Text.PlainText
      width: parent.width
      elide: Text.ElideRight
      text: root.city
      color: root.ink
      font.family: root.family
      font.pixelSize: Style.font.body
    }
    Text {
      visible: root.relativeLabel !== ""
      textFormat: Text.PlainText
      width: parent.width
      elide: Text.ElideRight
      text: (root.periodGlyph ? root.periodGlyph + " " : "") + root.relativeLabel
      color: Qt.darker(root.ink, 1.25)
      font.family: root.family
      font.pixelSize: Style.font.caption
    }
  }
  Column {
    anchors.right: parent.right
    anchors.rightMargin: Style.spacing.lg
    anchors.verticalCenter: parent.verticalCenter
    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: root.time
      color: root.ink
      font.family: root.family
      font.pixelSize: Style.font.heading
    }
    Text {
      anchors.right: parent.right
      textFormat: Text.PlainText
      text: root.date
      color: Qt.darker(root.ink, 1.25)
      font.family: root.family
      font.pixelSize: Style.font.caption
    }
  }
}
