import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

Column {
  id: root
  required property var theme
  required property var weather
  required property var store
  required property var strings
  required property date now
  property bool showHours: false
  readonly property var report: weather ? weather.report : null
  readonly property bool stale: !!report && (weather.stale || (weather.fetchedAt > 0 && now.getTime() - weather.fetchedAt > 1800000))
  readonly property string forecastMinute: report
    ? new Date(now.getTime() + (report.utcOffset || 0) * 1000).toISOString().slice(0,16) : ""
  readonly property var futureHours: report && report.hours
    ? report.hours.filter(hour => hour.time > forecastMinute) : []
  readonly property bool failed: !!weather && !!weather.error
  visible: !!weather
  spacing: Style.spacing.sm

  function timeLabel(timestamp) {
    if (!timestamp) return ""
    if (store.value("clock_24h",true)===true) return timestamp.slice(11,16)
    const clock = new Date(2000,0,1,Number(timestamp.slice(11,13)),Number(timestamp.slice(14,16)))
    return clock.toLocaleTimeString(Qt.locale(strings.language),"h:mm AP")
  }

  // A temperatura atual é o dado principal: grande, à esquerda, como o resto do
  // painel. Local e sensação ficam como apoio; a fonte e o horário dos dados só
  // aparecem quando estão desatualizados ou falharam (senão, ficam na dica).
  readonly property string dataLine: root.report && root.report.time
    ? root.strings.t(root.stale?"weather.stale":"weather.sourceTime").arg((root.stale ? root.report.time.slice(0,10) + " " : "") + root.timeLabel(root.report.time))
    : root.strings.t("weather.source")
  // Falha na atualização vem primeiro; a previsão que ficou continua datada ao lado.
  readonly property string sourceLine: root.failed
    ? root.strings.t("weather.refreshError") + (root.report && root.report.time ? " · " + root.dataLine : "")
    : root.dataLine
  RowLayout {
    width: parent.width
    spacing: Style.spacing.lg
    PanelText {
      objectName: "weatherNow"
      theme: root.theme
      visible: !!root.report
      text: root.report ? root.weather.label : ""
      font.pixelSize: Style.font.heading
      font.bold: true
      wrapMode: Text.NoWrap
    }
    Column {
      Layout.fillWidth: true
      spacing: Style.space(1)
      PanelText {
        theme: root.theme
        width: parent.width
        visible: !!root.report && !!root.weather.locationLabel
        text: visible ? root.weather.locationLabel : ""
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
        wrapMode: Text.NoWrap
        opacity: 0.8
      }
      PanelText {
        theme: root.theme
        width: parent.width
        visible: !!root.report && typeof root.report.feelsLike==="number" && root.store.value("weather_feels_like",true)===true
        text: visible ? root.strings.t("weather.feelsLike").arg(root.report.feelsLike+"°") : ""
        font.pixelSize: Style.font.bodySmall
        opacity: 0.8
      }
    }
    Button { foreground:root.theme.foreground;
      iconText: "\uf021"
      iconSpinning: !!root.weather && root.weather.busy === true
      tooltipText: root.strings.t("weather.refresh") + " · " + root.sourceLine
      Accessible.name: root.strings.t("weather.refresh")
      Accessible.description: root.sourceLine
      focusable: true
      enabled: !!root.weather && typeof root.weather.refresh==="function" && !root.weather.busy
      onClicked: root.weather.refresh()
    }
    Button { fontFamily:root.theme.family; foreground:root.theme.foreground; accent:root.theme.accent;
      text: root.strings.t("weather.hourly")
      visible: root.futureHours.length > 0
      selected: root.showHours
      focusable: true
      onClicked: root.showHours = !root.showHours
    }
  }
  PanelText {
    objectName: "weatherSourceLine"
    theme: root.theme
    width: parent.width
    visible: !root.report || root.stale || root.failed
    text: root.sourceLine
    font.pixelSize: Style.font.bodySmall
    color: root.failed ? Commons.Color.urgent : root.theme.foreground
    opacity: root.failed ? 1 : 0.8
  }
  Row {
    id: hoursRow
    width: parent.width
    visible: hourly.count > 0
    spacing: Style.spacing.xs
    Repeater {
      id: hourly
      model: root.showHours ? root.futureHours : []
      delegate: Column {
        required property var modelData
        width: (hoursRow.width - hoursRow.spacing * (hourly.count - 1)) / Math.max(1, hourly.count)
        spacing: Style.spacing.xs
        PanelText {
          theme: root.theme
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: root.timeLabel(parent.modelData.time)
          font.pixelSize: Style.font.caption
        }
        PanelText {
          theme: root.theme
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          text: parent.modelData.temperature+"°"
          font.bold: true
        }
        PanelText {
          theme: root.theme
          width: parent.width
          horizontalAlignment: Text.AlignHCenter
          visible: parent.modelData.rain!==null
          text: visible ? root.strings.t("weather.rainChance").arg(parent.modelData.rain) : ""
          font.pixelSize: Style.font.caption
        }
      }
    }
  }
}
