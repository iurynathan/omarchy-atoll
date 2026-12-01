import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons

// Textos do painel no mesmo idioma da ilha: a chave "language" do config.json
// manda; em "auto", vale o idioma do Omarchy (Setup > Language) e, sem ele,
// as variáveis de ambiente, como a ilha faz em i18n.detect().
QtObject {
  id: root

  property var directory: ""
  property string choice: "auto"

  readonly property var supported: ["pt", "en", "es"]
  readonly property string language: {
    if (supported.indexOf(choice) >= 0) return choice
    var shellCode = String(omarchyLanguage.text() || "").trim().split("-")[0]
    if (supported.indexOf(shellCode) >= 0) return shellCode
    var vars = ["LANGUAGE", "LC_ALL", "LC_MESSAGES", "LANG"]
    for (var i = 0; i < vars.length; i++) {
      var parts = String(Quickshell.env(vars[i]) || "").split(":")
      for (var j = 0; j < parts.length; j++) {
        var code = parts[j].slice(0, 2).toLowerCase()
        if (supported.indexOf(code) >= 0) return code
      }
    }
    return "en"
  }
  readonly property string directoryPath: String(directory).replace(/^file:\/\//, "").replace(/\/+$/, "")

  readonly property var englishStrings: parseCatalog(englishFile.text())
  readonly property var languageStrings: parseCatalog(languageFile.text())

  function t(key, fallback) {
    var value = root.languageStrings[key]
    if (typeof value !== "string" || value.length === 0) value = root.englishStrings[key]
    if (typeof value === "string" && value.length > 0) return value
    return fallback !== undefined ? fallback : key
  }

  function parseCatalog(raw) {
    try {
      var parsed = JSON.parse(raw || "{}")
      return (parsed && typeof parsed === "object" && !Array.isArray(parsed)) ? parsed : ({})
    } catch (e) {
      return ({})
    }
  }

  property FileView omarchyLanguage: FileView {
    path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/omarchy/language"
    watchChanges: true
    printErrors: false
    blockLoading: true
    onFileChanged: reload()
  }
  property FileView englishFile: FileView {
    path: root.directoryPath + "/en.json"
    printErrors: false
    blockLoading: true
  }
  property FileView languageFile: FileView {
    path: root.language !== "en" ? root.directoryPath + "/" + root.language + ".json" : ""
    printErrors: false
    blockLoading: true
  }
}
