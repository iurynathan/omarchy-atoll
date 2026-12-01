import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../shell-plugin" as Island
import "../../shell-plugin/Pages" as Pages

ShellRoot {
  id: root
  readonly property bool testRollback: Quickshell.env("ISLAND_TEST_HYPR_ROLLBACK") === "true"

  Island.Services { id: services }
  Island.Strings { id: strings; directory: Quickshell.env("ISLAND_I18N_DIR"); choice: "en" }

  QtObject {
    id: hostShell
    function serviceFor(name) { return services }
  }

  QtObject {
    id: hostBar
    property var shell: hostShell
    property bool vertical: false
    property int barSize: 33
    property color barForeground: "#e5e9f0"
    property string position: "top"
  }

  PanelWindow {
    screen: Quickshell.screens[0]
    anchors { top: true }
    implicitWidth: 520
    implicitHeight: 33
    color: "#1a1b26"
    exclusionMode: ExclusionMode.Ignore
    Island.Island { id: widget; bar: hostBar; anchors.centerIn: parent }
  }

  PanelWindow {
    screen: Quickshell.screens[0]
    visible: false
    implicitWidth: 700
    implicitHeight: 500
    Pages.General {
      id: generalPage
      width: 640
      store: services.settingsStore
      strings: strings
      services: services
    }
  }

  function find(item, name) {
    if (!item) return null
    if (item.objectName === name) return item
    const list = item.data || item.children || []
    for (let i = 0; i < list.length; i++) {
      const found = find(list[i], name)
      if (found) return found
    }
    if (item.contentItem) return find(item.contentItem, name)
    return null
  }

  Timer {
    interval: 450
    running: true
    onTriggered: {
      widget.openExpanded("home")
      const expanded = find(widget, "islandExpanded")
      const card = find(expanded, "islandHomeOnboarding")
      const acceptBtn = find(expanded, "islandOnboardingAcceptShortcuts")
      const centerBtn = find(expanded, "islandOnboardingCenterBar")
      if (!card || !card.visible || !acceptBtn || !acceptBtn.visible || !centerBtn || !centerBtn.visible)
        throw new Error("First-run onboarding card missing on Home")
      acceptBtn.clicked()
      stepAfterAccept.start()
    }
  }

  Timer {
    id: stepAfterAccept
    interval: 650
    onTriggered: {
      if (root.testRollback) {
        if (services.integration.busy || services.integration.shortcutsEnabled || services.integration.errorKey !== "integration.shortcutError")
          throw new Error("Hyprland error did not roll back shortcuts cleanly: enabled="
            + services.integration.shortcutsEnabled + " errorKey=" + services.integration.errorKey)
        services.settingsStore.flush()
        console.log("ISLAND_HOST_ROLLBACK_OK")
        done.start()
        return
      }
      if (services.integration.busy || !services.integration.shortcutsEnabled || services.integration.showShortcutOnboarding)
        throw new Error("Accepting shortcuts failed: enabled=" + services.integration.shortcutsEnabled + " busy=" + services.integration.busy)
      const toggle = find(generalPage, "generalShortcutsToggle")
      if (!toggle || !toggle.checked)
        throw new Error("General shortcuts toggle did not reflect active shortcuts")
      toggle.toggled()
      stepAfterDisable.start()
    }
  }

  Timer {
    id: stepAfterDisable
    interval: 550
    onTriggered: {
      if (services.integration.busy || services.integration.shortcutsEnabled)
        throw new Error("Disabling shortcuts in General did not restore bindings.lua")
      const expanded = find(widget, "islandExpanded")
      find(expanded, "islandOnboardingCenterBar").clicked()
      stepAfterCenter.start()
    }
  }

  Timer {
    id: stepAfterCenter
    interval: 650
    onTriggered: {
      if (services.integration.busy || !services.integration.islandCenteredAlone || services.integration.showBarOnboarding)
        throw new Error("Bar center takeover did not complete cleanly")
      services.settingsStore.flush()
      console.log("ISLAND_HOST_INTEGRATION_OK")
      done.start()
    }
  }

  Timer { id: done; interval: 200; onTriggered: Qt.quit() }
}
