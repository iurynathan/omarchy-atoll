# Atoll

[![CI](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml/badge.svg)](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml) [![CodeQL](https://github.com/iurynathan/omarchy-atoll/actions/workflows/codeql.yml/badge.svg)](https://github.com/iurynathan/omarchy-atoll/actions/workflows/codeql.yml)

[Português](README.md) · [English](README.en.md)

Atoll es una isla dinámica para la barra de [Omarchy](https://omarchy.org). La píldora
muestra la hora, el clima, la música y los avisos; al abrirla se convierte en un
panel con Inicio, Mundo, Agenda y Agua. Es un plugin nativo de `omarchy-shell`
escrito en QML: se reinicia con el shell, sigue el tema activo y no ejecuta
ningún proceso aparte.

![Píldora en la barra](docs/compact.png)

<p>
  <img src="docs/expanded.png" alt="Inicio" width="32%">
  <img src="docs/agenda.png" alt="Agenda" width="32%">
  <img src="docs/world.png" alt="Mundo" width="32%">
</p>

Las capturas están en portugués; la isla también habla español e inglés.

## Instalar

Requiere Omarchy con `omarchy-shell` y soporte de plugins.

```bash
omarchy plugin add https://github.com/iurynathan/omarchy-atoll.git --enable
```

Para actualizar o quitar:

```bash
omarchy plugin update iurynathan.atoll
omarchy plugin remove iurynathan.atoll
```

Si instalaste la versión anterior, llamada Omarchy Island
(`iurynathan.island-settings`), cámbiala con los comandos de abajo. Se conservan
las preferencias, el agua y los calendarios, y los atajos de Omarchy se
actualizan solos.

```bash
omarchy plugin remove iurynathan.island-settings
omarchy plugin add https://github.com/iurynathan/omarchy-atoll.git --enable
```

La primera vez que abres Inicio, ofrece dos integraciones. Ambas se pueden
deshacer en **Ajustes → General → Integración con Omarchy**:

- hacer que los atajos de Calendario (`Super+Ctrl+Alt+D`) y Reloj mundial
  (`Super+Ctrl+Alt+E`) abran la Agenda y el Mundo de la isla;
- centrar la isla y ocultar los widgets de reloj, clima y zona horaria de serie.

Usa `curl` (clima e iCal), `libsecret` (llavero), `pipewire-audio` (sonidos) y
`libnotify` (notificaciones del agua). Opcionales: `cava` para el ecualizador
reactivo y `sound-theme-freedesktop` para los sonidos de aviso.

## Qué hace la isla

**Píldora.** Muestra las piezas que elijas: hora, fecha, clima, portada, pista,
controles, ecualizador, volumen. Los avisos aparecen en ella en tres niveles:
calma (música, enfoque), atención (una reunión en 5 minutos o menos, un
recordatorio de agua) y ahora (una reunión en curso). Si la reunión tiene enlace,
**Unirse** queda en la propia píldora; en el recordatorio de agua, un botón
registra un vaso sin abrir nada.

![Cuenta atrás para la próxima reunión](docs/meeting.png)

**Inicio.** Lo que importa ahora va primero: una reunión en los próximos 30
minutos o un bloque de enfoque activo suben arriba y se destacan. Debajo están el
clima, la música, No molestar y la semana actual con los días que tienen eventos.

**Mundo.** Hasta 12 ciudades, con la diferencia horaria y un control para probar
otra hora (de −12 h a +12 h).

**Agenda.** Hasta 10 calendarios iCal (Google, Outlook, iCloud). El enlace se
guarda en el llavero del sistema, nunca en el archivo de configuración. Muestra
el mes, los próximos eventos, un filtro por calendario, los detalles del evento y
el enlace de la reunión.

**Agua.** Meta diaria, dosis rápidas, deshacer la última dosis y recordatorios
dentro de un horario.

<p>
  <img src="docs/water.png" alt="Agua" width="49%">
  <img src="docs/presentation.png" alt="Modo presentación" width="49%">
</p>

**Modo presentación.** El botón del ojo tachado en el panel oculta los eventos,
las notificaciones y la música de la isla en todos los monitores. Puede activarse
solo al compartir o grabar la pantalla (Avisos → Notificaciones).

## Ajustes

Haz clic derecho en la píldora, usa el engranaje del panel o pulsa `Ctrl+,`.

![Ajustes](docs/settings.png)

| Pestaña | Qué contiene |
|---|---|
| Barra | orden de las piezas, opciones de cada pieza, perfiles de diseño, vista previa en vivo |
| Multimedia | estilo del ecualizador, portada, reproductores ignorados, vista previa de pista |
| Apariencia | colores, fuente y tamaño |
| Información | reloj, ciudades, clima, calendario y el orden de los bloques de Inicio |
| Avisos | calendarios, notificaciones, No molestar, agua y agenda, con botones de prueba |
| General | apertura, hover, pestañas, integración con Omarchy, idioma y restaurar valores |

Las acciones que borran algo (restablecer diseño, pieza, ciudad, agua de hoy,
todo) piden un segundo clic.

## Ratón y teclado

| Dónde | Acción |
|---|---|
| Píldora | clic abre el panel · botón central reproduce/pausa · rueda ajusta el volumen · clic derecho abre Ajustes |
| Panel | `1`–`4` o `←`/`→` cambian de pestaña · `Ctrl+,` abre Ajustes · `Esc` cierra |
| Ajustes | `1`–`6` cambian de pestaña · `PgUp`/`PgDn` desplazan · `Esc` cierra |

Si el panel se abre con hover, no le quita el teclado a quien está escribiendo;
un clic dentro le pasa el teclado al panel.

Desde la línea de comandos:

```bash
omarchy-shell atoll show agenda     # home, world, agenda, water
omarchy-shell atoll toggle home
omarchy-shell atoll hide
omarchy-shell atoll settings alerts # bar, media, look, information, alerts, general
omarchy-shell atoll focus 25        # 0 lo termina
omarchy-shell atoll drink 250
```

## Seguridad

Cada push y PR pasa por el [CI](https://github.com/iurynathan/omarchy-atoll/actions/workflows/ci.yml):

- el validador oficial de Omarchy (`omarchy plugin validate`), el mismo que ejecuta `omarchy plugin add`;
- pruebas unitarias y de contrato, incluido un contrato de seguridad;
- búsqueda de secretos en todo el historial (Gitleaks), análisis del código y de los workflows (CodeQL y zizmor) y ShellCheck.

El contrato de seguridad ([tests/unit/security_contracts.test.js](tests/unit/security_contracts.test.js)) hace fallar el CI si el plugin:

- ejecuta un programa fuera de la lista conocida, o ejecuta algo a través de un shell;
- accede a una dirección que no sea `api.open-meteo.com`, `geocoding-api.open-meteo.com` o `ipwho.is`, o usa HTTP sin TLS;
- abre un enlace sin pasar por el filtro que solo acepta `https://`;
- incluye symlinks, binarios o archivos ejecutables.

El plugin no tiene dependencias de terceros. Los enlaces iCal se quedan en el
llavero del sistema y llegan a `curl` por la entrada estándar, nunca como argumento.

## Datos

| Archivo | Contenido |
|---|---|
| `~/.config/linux-island/config.json` | preferencias |
| `~/.local/state/linux-island/water.json` | consumo de agua del día |
| `~/.cache/linux-island/` | último pronóstico y ubicación |
| llavero del sistema | enlaces iCal |

Se respetan `XDG_CONFIG_HOME`, `XDG_STATE_HOME` y `XDG_CACHE_HOME`. El nombre
`linux-island` viene del proyecto original y se mantuvo para conservar los datos.

## Desarrollo

El código está en `shell-plugin/`. Para probar un cambio en tu escritorio:

```bash
./scripts/dev-sync.sh
```

Las pruebas usan solo el runner de Node.js y Quickshell, sin dependencias `npm`:

```bash
node --test tests/unit/*.test.js                 # modelos, contratos e i18n
node --test --test-concurrency=1 tests/runtime/  # componentes QML en Quickshell
```

Las pruebas de runtime necesitan una sesión Wayland de Omarchy y se ejecutan en
directorios temporales, sin tocar tus datos.

## Créditos y licencia

Empezó como [linux-island](https://github.com/mrlazarias/linux-island), de Murilo
Azarias. Licencia MIT: [LICENSE](LICENSE).
