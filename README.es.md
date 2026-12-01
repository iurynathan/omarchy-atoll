# Omarchy Island

[Português](README.md) · [English](README.en.md)

Isla nativa de **omarchy-shell**, desarrollada en QML/Quickshell: reloj,
clima, música MPRIS, ecualizador y avisos en la barra. El panel contiene Inicio,
Mundo, Agenda y Agua. Reinicia con el shell, sin runtime Python, ventana GTK
ni autostart separado.

![Barra](docs/compact.png)
![Panel abierto](docs/expanded.png)

## Instalar o actualizar

Requiere Omarchy con soporte de plugins en `omarchy-shell`:

```bash
omarchy plugin add https://github.com/iurynathan/omarchy-island.git --enable
omarchy plugin update iurynathan.island-settings
omarchy plugin remove iurynathan.island-settings
```

Al abrir **Inicio** por primera vez, la propia isla te pregunta:
- si deseas **sustituir los atajos globales** de Calendario (`Super+Ctrl+Alt+D`) y Reloj mundial (`Super+Ctrl+Alt+E`) en `~/.config/hypr/bindings.lua` para abrir Agenda y Mundo de la isla;
- y, si los widgets estándar (`omarchy.clock`, `omarchy.weather`, `omarchy.elsewhen`) siguen activos junto a ella, ofrece **1 clic para centrar la isla y ocultarlos**.

Ambas opciones siguen disponibles y reversibles en **Preferencias → General → Integración con Omarchy** (desactivar los atajos restaura los paneles originales de Omarchy). Los datos quedan fuera del directorio del plugin.

Dependencias básicas: Quickshell y Omarchy.
Los recursos usan `curl` (clima/iCal), `dbus` (`dbus-monitor`, avisos),
`libsecret` (`secret-tool`, llavero para iCal), `pipewire-audio` (`pw-play`, sonidos),
`libnotify` (`notify-send`, acciones de agua) y `sound-theme-freedesktop`.
Audio y MPRIS usan Quickshell. El paquete Arch **`cava`** es opcional para
el ecualizador reactivo.

## Uso y preferencias

- Clic o hover abre el panel según los ajustes. Clic derecho (o `Ctrl+,` con el panel abierto) abre preferencias;
  `Esc` cierra el panel.
- El panel se abre junto a la isla según su posición en la barra y se coordina con los paneles nativos de Omarchy. En las barras laterales, la isla muestra el reloj, la reproducción y los avisos en formato compacto. En Barra, usa Tab y Enter para seleccionar una pieza y las flechas del inspector para moverla.
- Si hay varios reproductores disponibles, elige la fuente en Inicio. La elección se aplica a todos los monitores de la sesión y vuelve a Automático cuando se cierra el reproductor elegido.
- Inicio muestra hora, pronóstico, próximo evento (**A continuación**), bloque de enfoque, reproductor, volumen y calendario. Mundo
  muestra ciudades/husos con simulador de hora (**-12h a +12h**), diferencia relativa e indicador día/noche; Agenda usa iCal; Agua ofrece dosis rápidas y dos diseños.
- Barra permite ordenar piezas, activarlas y configurar espaciado, fuente,
  color y tamaño con límites, además de formatos propios de cada pieza.
- En **Información → Inicio**, usa las flechas para ordenar los siete bloques y elige cuáles aparecen bajo la hora y la fecha. En **Información → Reloj**, busca una ciudad, comprueba su hora local y guárdala. Puedes renombrar o eliminar cada uno de los 12 relojes permitidos.
- **Clima:** Inicio muestra la fuente y la hora de los datos, con actualización manual y un pronóstico de seis horas. En Información → Clima, busca por nombre de ciudad o usa la ubicación automática.
- **Perfiles de diseño:** En Barra, guarda distintas versiones de la apariencia y el orden. Importa y exporta esas preferencias visuales en JSON.
- **No molestar:** En Avisos, silencia la isla durante 30 minutos, una hora o hasta desactivarlo. Se sigue respetando No molestar de Omarchy. Activa Mostrar No molestar en Inicio para elegir la duración desde el panel y ver cuándo termina el plazo.
- La vista previa muestra la pieza seleccionada incluso desactivada y ofrece
  escenarios de música y avisos; también existe captura de la barra real.
  La demostración no controla música, envía avisos ni registra agua.
- Multimedia incluye portada redondeada, reproductores ignorados, previsualización
  de canción y estilos del EQ. El volumen PipeWire sigue cambios externos.
- Apariencia tiene selectores visuales de color. General configura animaciones,
  hover, pestañas e idioma. Automático sigue Omarchy y usa inglés por defecto.
- Avisos incluye pruebas inmediatas de notificación, agua, agenda y sonidos,
  sin configurar datos ni esperar. Se respeta No molestar.
- Avisos reúne notificaciones, no molestar, agua y agenda. Notificaciones
  generales activadas por defecto; un `false` guardado se respeta. La vista de
  canción puede continuar por separado. Durante no molestar requiere la excepción
  explícita de Multimedia; sonidos y otros avisos permanecen silenciados.

En Inicio, los días con eventos muestran los colores de sus calendarios. Selecciona un día para abrir sus eventos en Agenda. Tras reiniciar el shell, Inicio puede recuperar el último pronóstico si tiene menos de 24 horas. Muestra la fecha y la hora de los datos recuperados y omite las horas pasadas.

![Preferencias](docs/settings.png)

El calendario mensual queda fijo mientras se desplazan los eventos. Los días están marcados y cada evento muestra el nombre y el color de su calendario. Abre un evento para consultar su horario, descripción y enlace de reunión cuando exista.

- **Próxima reunión y acciones rápidas en la barra:** Activa el aviso en Avisos → Agenda y ajusta la antelación. Cuando hay enlace de reunión, **Unirse** aparece directamente en la barra (y **Copiar enlace** junto a Unirse en Inicio y Agenda). Los recordatorios de agua también incluyen **+250 ml** directo en la barra. Se respetan el sonido y No molestar.
- **Temporizador de enfoque y contexto inteligente:** Inicia bloques de enfoque (15m, 25m o 45m) desde Inicio o IPC, con cuenta atrás en la barra y pausa opcional de notificaciones/agua manteniendo avisos de reuniones. En Avisos → Notificaciones puedes activar el **Modo presentación automático** al compartir/grabar pantalla y **pausar sonidos y agua durante llamadas** con micrófono activo.
- **Modo presentación:** Abre la isla y pulsa el ojo tachado junto a las pestañas (o activa la detección automática). La barra indica cuándo está activo. Pulsa de nuevo para desactivarlo. El modo oculta el contenido de la isla en todas las pantallas durante la sesión.
- **Error al actualizar:** Abre el estado de Agenda para ver el motivo y la última actualización válida. Los eventos ya cargados siguen disponibles durante la sesión y los avisos quedan pausados para esa fuente.

![Cuenta atrás para la próxima reunión](docs/meeting.png)
![Modo presentación activo](docs/presentation.png)

Añade hasta 10 calendarios en Avisos → Calendarios. Define nombre, color, cuenta opcional y recordatorios por fuente. Filtra por calendario y abre los eventos para consultar horarios y descripción. La lista abarca 7 días por defecto, ajustables de 1 a 30.

Agenda acepta enlaces HTTPS/webcal iCal, guardados mediante `secret-tool` en el
llavero, sin URL en JSON ni argumentos de procesos. Incluye actualización y
recurrencias limitadas; las reglas no soportadas muestran resultado parcial.
Necesita el llavero desbloqueado. **OAuth de Google y Spotify queda en backlog**,
incluyendo playlists y dispositivos remotos. Los reproductores locales siguen
funcionando mediante MPRIS, también Spotify.

Configuración: `~/.config/linux-island/config.json`. Agua:
`~/.local/state/linux-island/water.json`. Se respetan `XDG_CONFIG_HOME` y
`XDG_STATE_HOME`. Se conservan nombres históricos para preservar datos; claves
antiguas sin consumidor quedan inertes. No borres el llavero al actualizar.
Restablecer todo requiere confirmación y no desconecta el llavero iCal.

```bash
omarchy-shell shell summon iurynathan.island-settings '{"page":"bar"}'
omarchy-shell island toggle home   # home, world, agenda, water
omarchy-shell island show agenda
omarchy-shell island hide
omarchy-shell island focus 25      # 0 o stopFocus lo detiene
omarchy-shell island drink 250
omarchy restart shell
```

## Desarrollo y validación

Runtime en `shell-plugin/`; sincronización local de desarrollo con `./scripts/dev-sync.sh`.
Toda la suite de pruebas utiliza el runner nativo de Node.js (`node --test`, sin
paquetes `npm` ni Python) y fixtures QML puras ejecutadas en Quickshell (`qs -p`):

```bash
node --test                         # ejecuta toda la suite (unitarios, contratos estáticos y runtime QML)
node --test tests/unit/*.test.js    # modelos JS, manifiestos, i18n, contratos QML y dev-sync (~0.4s)
node --test tests/runtime/*.test.js # pruebas QML aisladas en Quickshell con mocks de red/llavero/audio
```

Las pruebas QML requieren Omarchy/Wayland y usan directorios temporales aislados
con simulación de red, llavero, audio y Hyprland. Haz backup antes de pruebas
manuales que escriban configuración y restáuralo al terminar. Revisa capturas
con `grim`; prueba arrastrar manualmente. Decisiones y pruebas pendientes en
[el plan](docs/PLANO-PAINEL-CONFIGURACOES.md) (portugués).

Licencia MIT: [LICENSE](LICENSE).
