import QtQuick
import Quickshell
import Quickshell.Io
import "HostIntegrationModel.js" as Model

Item {
  id: root
  required property var store

  readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")
  readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")
  readonly property string omarchyRoot: Quickshell.env("OMARCHY_PATH") || "/usr/share/omarchy"
  readonly property string bindingsPath: configHome + "/hypr/bindings.lua"
  readonly property string backupDir: stateHome + "/linux-island/backups"
  readonly property string backupPath: backupDir + "/bindings.lua.bak"
  readonly property string userShellPath: configHome + "/omarchy/shell.json"
  readonly property string defaultShellPath: omarchyRoot + "/config/omarchy/shell.json"

  property string bindingsRaw: ""
  property string userShellRaw: ""
  property string defaultShellRaw: ""
  property bool bindingsMissing: false
  property bool bindingsUnreadable: false
  property bool busy: false
  property string errorKey: ""

  property string rollbackRaw: ""
  property bool rollbackWasMissing: false
  property string pendingWriteRaw: ""
  property bool pendingHadOriginal: false
  property string savePhase: ""

  readonly property bool shortcutsEnabled: Model.hasIslandShortcuts(bindingsRaw)
  readonly property var barState: Model.barStatus(userShellRaw, defaultShellRaw, "iurynathan.atoll")
  readonly property bool hasDuplicateStockWidgets: barState.hasDuplicates
  readonly property bool islandCenteredAlone: barState.islandInCenter && !barState.hasDuplicates
  readonly property bool canCenterCleanly: barState.canCenterCleanly

  readonly property bool showShortcutOnboarding: store.loaded && !store.unreadable
    && store.value("shortcuts_prompted", false) !== true && !shortcutsEnabled && !bindingsUnreadable
  readonly property bool showBarOnboarding: store.loaded && !store.unreadable
    && store.value("bar_takeover_prompted", false) !== true && hasDuplicateStockWidgets

  function dismissShortcutPrompt() {
    store.set("shortcuts_prompted", true)
  }

  function dismissBarPrompt() {
    store.set("bar_takeover_prompted", true)
  }

  function setShortcutsEnabled(enable) {
    if (busy || bindingsUnreadable) return false
    errorKey = ""
    store.set("shortcuts_prompted", true)
    const nextRaw = Model.updateBindingsLua(bindingsRaw, enable === true)
    if (nextRaw === bindingsRaw) return true
    busy = true
    rollbackRaw = bindingsRaw
    rollbackWasMissing = bindingsMissing
    pendingHadOriginal = !bindingsMissing
    pendingWriteRaw = nextRaw
    prepareDirs.running = true
    return true
  }

  function centerAndHideStockWidgets() {
    if (busy) return false
    errorKey = ""
    store.set("bar_takeover_prompted", true)
    busy = true
    barTakeoverProc.step = 0
    barTakeoverProc.nextStep()
    return true
  }

  Process {
    id: prepareDirs
    command: ["mkdir", "-p", root.configHome + "/hypr", root.backupDir]
    onExited: function(code) {
      if (code !== 0) {
        root.busy = false
        root.errorKey = "integration.shortcutError"
        return
      }
      if (root.pendingHadOriginal) {
        backupFile.setText(root.rollbackRaw)
      }
      root.savePhase = "apply"
      root.bindingsRaw = root.pendingWriteRaw
      root.bindingsMissing = false
      bindingsFile.setText(root.pendingWriteRaw)
    }
  }

  Process {
    id: reloadHyprProc
    command: ["hyprctl", "reload"]
    onExited: function() {
      checkHyprErrorsProc.output = ""
      checkHyprErrorsProc.running = true
    }
  }

  Process {
    id: checkHyprErrorsProc
    property string output: ""
    command: ["hyprctl", "configerrors"]
    stdout: StdioCollector {
      onStreamFinished: checkHyprErrorsProc.output = text.trim()
    }
    onExited: function() {
      if (checkHyprErrorsProc.output !== "") {
        root.savePhase = "rollback"
        root.bindingsRaw = root.rollbackRaw
        root.bindingsMissing = root.rollbackWasMissing
        root.errorKey = "integration.shortcutError"
        bindingsFile.setText(root.rollbackRaw)
        return
      }
      root.busy = false
    }
  }

  Process {
    id: rollbackReloadProc
    command: ["hyprctl", "reload"]
    onExited: function() {
      root.busy = false
    }
  }

  Process {
    id: barTakeoverProc
    property int step: 0
    readonly property var commands: [
      ["omarchy", "plugin", "disable", "omarchy.clock"],
      ["omarchy", "plugin", "disable", "omarchy.weather"],
      ["omarchy", "plugin", "disable", "omarchy.elsewhen"],
      ["omarchy", "bar", "move", "iurynathan.atoll", "--section", "center", "--index", "0"]
    ]
    function nextStep() {
      if (step >= commands.length) {
        userShellFile.reload()
        root.busy = false
        return
      }
      command = commands[step]
      step++
      running = true
    }
    onExited: function(code) {
      // Disabling a stock widget that is already disabled may exit non-zero; only move must succeed.
      if (step === commands.length && code !== 0) {
        root.errorKey = "integration.barError"
        root.busy = false
        return
      }
      nextStep()
    }
  }

  FileView {
    id: backupFile
    path: root.backupPath
    atomicWrites: true
    printErrors: false
  }

  FileView {
    id: bindingsFile
    path: root.bindingsPath
    watchChanges: true
    atomicWrites: true
    blockLoading: true
    printErrors: false
    onLoaded: {
      root.bindingsRaw = text()
      root.bindingsMissing = false
      root.bindingsUnreadable = false
      // Shortcuts saved before the rename point at the old IPC target: rewrite them.
      if (Model.hasLegacyShortcuts(root.bindingsRaw)) Qt.callLater(function() { if (!root.busy) root.setShortcutsEnabled(true) })
    }
    onLoadFailed: function(err) {
      if (err === FileViewError.FileNotFound) {
        root.bindingsRaw = ""
        root.bindingsMissing = true
        root.bindingsUnreadable = false
      } else {
        root.bindingsUnreadable = true
      }
    }
    onSaved: {
      var phase = root.savePhase
      root.savePhase = ""
      if (phase === "apply") reloadHyprProc.running = true
      else if (phase === "rollback") rollbackReloadProc.running = true
    }
    onSaveFailed: {
      root.savePhase = ""
      root.errorKey = "integration.shortcutError"
      root.busy = false
    }
    onFileChanged: if (!root.busy) reload()
  }

  FileView {
    id: userShellFile
    path: root.userShellPath
    watchChanges: true
    blockLoading: true
    printErrors: false
    onLoaded: root.userShellRaw = text()
    onLoadFailed: root.userShellRaw = ""
    onFileChanged: reload()
  }

  FileView {
    id: defaultShellFile
    path: root.defaultShellPath
    blockLoading: true
    printErrors: false
    onLoaded: root.defaultShellRaw = text()
    onLoadFailed: root.defaultShellRaw = ""
  }
}
