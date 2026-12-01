import QtQuick
import qs.Ui

// Interruptor com teclado e leitor de tela. O ToggleSwitch do Omarchy só
// responde ao mouse: aqui ele entra no Tab, responde a Espaço/Enter e se
// anuncia com o título da linha de configuração onde está.
ToggleSwitch {
  id: root
  // O nome vem do primeiro ancestral com título (a SettingRow), mesmo quando o
  // toggle está dentro de um Loader ou de uma Row no slot da linha.
  property string accessibleName: {
    for (var item = parent; item; item = item.parent)
      if (typeof item.title === "string" && item.title !== "") return item.title
    return ""
  }
  activeFocusOnTab: true
  hasCursor: activeFocus
  Accessible.role: Accessible.CheckBox
  Accessible.name: root.accessibleName
  Accessible.checkable: true
  Accessible.checked: root.checked
  Accessible.onPressAction: root.toggled()
  // Segurar a tecla não fica alternando; ocupado, o teclado respeita como o mouse.
  function keyToggle(event) { if (!event.isAutoRepeat && root.enabled && !root.busy) root.toggled() }
  Keys.onSpacePressed: function(event) { root.keyToggle(event) }
  Keys.onReturnPressed: function(event) { root.keyToggle(event) }
  Keys.onEnterPressed: function(event) { root.keyToggle(event) }
}
