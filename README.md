<p align="center"><img src="docs/icon.png" width="128" alt=""></p>

# Ventana

**Windows 11 en tu Mac con un solo clic.** · [English](README.en.md)

Ventana toma una máquina virtual de Windows 11 en [UTM](https://mac.getutm.app) y la ajusta para que se sienta como una app más de tu Mac:

- **Se abre con un clic.** Una app con el nombre de tu Windows lo prende directo. UTM trabaja por detrás, sin ícono en el Dock ni ventanas extra.
- **El mouse llega a toda la pantalla** sin capturarlo ni presionar Control + Opción.
- **Usa la GPU de tu Mac.** Instala el driver DirectX de UTM (sobre Metal), en vez de dibujar todo con el procesador.
- **Se ve nítido.** Resolución Retina que sigue el tamaño de la ventana.
- **Se cierra solo.** Al apagar Windows, también se cierran UTM y la app.

Ventana no incluye Windows, ni una licencia, ni UTM.

> **Proyecto nuevo, probado en una sola Mac:** MacBook Air M4, macOS 27.2.1, UTM 5.0.9 y Windows 11 ARM (compilación 26300). Ahí se probaron la instalación completa y `undo --restore` en un Windows recién instalado, y los mismos ajustes se usan a diario. La línea que instala UTM y lo demás se probó por partes, no en una Mac recién estrenada. En otros equipos puede fallar: respalda antes los archivos que tengas en Windows.

## Qué necesitas

- Mac con chip de Apple (M1 o más nuevo) y macOS 14 o más nuevo.
- Espacio para Windows, si todavía no lo tienes. En la Mac de prueba ocupa unos 30 GB.
- Una licencia de Windows 11.

## Instalación

Abre la app **Terminal**, pega esta línea y presiona Enter:

```bash
/bin/zsh -c "$(curl -fsSL https://raw.githubusercontent.com/enriqueleonardorivera-create/ventana/main/install.sh)"
```

1. **Instala lo que te falte** y te pregunta antes: las herramientas de Apple, Rosetta y [UTM](https://mac.getutm.app).
2. **Si no tienes Windows, te explica cómo ponerlo.** Ventana no puede incluirlo, porque es de Microsoft. Sigue la [guía de UTM](https://docs.getutm.app/guides/windows/), deja marcada la casilla **Install drivers and SPICE tools** y, cuando llegues al escritorio de Windows, pega otra vez la misma línea.
3. **Guarda una copia de seguridad y ajusta Windows.** Tarda unos 5 minutos. Windows se apaga y se prende solo varias veces.

macOS pregunta si la Terminal puede controlar UTM: dale **Permitir**.

Al terminar, busca tu Windows en Aplicaciones o en Spotlight, y arrástralo al Dock si quieres. macOS vuelve a pedir el permiso, ahora para la app nueva.

Si en pantalla completa ves todo muy chiquito, corre esto con Windows abierto y en pantalla completa:

```bash
~/Ventana/ventana scale 200
```

Para actualizar Ventana, pega otra vez la línea de instalación.

### Que lo instale Claude por ti

Si usas [Claude Code](https://claude.com/claude-code) en tu Mac (la pestaña **Code** de la app de Claude, o la Terminal), pídeselo así:

> Instala Ventana en esta Mac. Sigue el archivo CLAUDE.md de https://github.com/enriqueleonardorivera-create/ventana

También puedes bajar el ZIP desde el botón **Code** de GitHub, abrir esa carpeta en Claude Code y decirle «instala esto».

Claude revisa qué te falta, te pregunta antes de tocar tu Windows y corre la instalación. A ti te toca dar los permisos que pide macOS, aceptar las licencias y tener Windows instalado; si no lo tienes, Claude te guía.

Un chat normal de Claude, en la web o en el celular, no puede hacerlo porque no tiene acceso a tu Mac.

<details>
<summary>Instalarlo a mano, sin <code>install.sh</code></summary>

Necesitas UTM 5.0.9 o más nuevo en Aplicaciones, Windows 11 ARM instalado en UTM, las herramientas de Apple (`xcode-select --install`) y Rosetta (`softwareupdate --install-rosetta`).

```bash
git clone https://github.com/enriqueleonardorivera-create/ventana.git
cd ventana
./ventana install
```

</details>

## Más comandos

| Comando | Qué hace |
| --- | --- |
| `~/Ventana/ventana status` | Muestra cómo está la máquina virtual, sin cambiar nada |
| `~/Ventana/ventana scale 200` | Cambia el tamaño de las cosas en Windows |
| `~/Ventana/ventana mac-folder` | Pone en el escritorio de Windows una carpeta con los archivos que compartes en UTM. **Son los archivos reales: lo que borres ahí se borra en la Mac** |
| `~/Ventana/ventana clean` | Borra la copia de seguridad y libera espacio |
| `~/Ventana/ventana undo` | Quita la app y deja Windows como está |
| `~/Ventana/ventana undo --restore` | Quita la app y regresa Windows a la copia de seguridad. **Se pierde todo lo que hiciste en Windows desde que instalaste Ventana** |

`~/Ventana/ventana help` muestra las opciones, como `--vm`, `--app-name` e `--icon`.

## Lo que debes saber

- **Apaga Windows desde Inicio → Apagar.** El botón rojo de la ventana lo apaga de golpe.
- **Al reiniciar Windows, la ventana puede cerrarse.** Vuelve a abrir la app.
- **El driver de video es nuevo** y lo hace el equipo de UTM. Algunos programas y juegos pueden fallar.
- **Los juegos con anti-cheat** suelen bloquear las máquinas virtuales.
- **El modo «Capturar mouse» de UTM** puede no mover el puntero, porque Ventana apaga el mouse relativo. Para volver a prenderlo: Administrador de dispositivos → Mouse → Habilitar.

## Cómo funciona

- [`install.sh`](install.sh) descarga UTM de su página oficial, comprueba que venga firmado por sus autores y deja Ventana en `~/Ventana`.
- [`ventana`](ventana) controla UTM con AppleScript y corre los scripts de [`guest/`](guest) dentro de Windows por medio del agente de QEMU.
- **Mouse:** el agente de SPICE manda el puntero a la pantalla equivocada cuando Windows ve dos. Con `-spice agent-mouse=off`, el puntero va por la tableta USB absoluta que UTM ya incluye.
- **Video:** cambia la pantalla a `virtio-ramfb-gl` e instala [viogpu3d](https://github.com/utmapp/viogpu-wddm) v0.6, bajado de su página oficial. Comprueba su SHA-256 y la firma de Microsoft antes de instalarlo.
- **App:** [`launcher/main.swift`](launcher/main.swift) abre UTM escondido, prende la máquina y le pasa el foco. Se compila en tu Mac.

## Autor, créditos y licencia

Autor: [enriqueleonardorivera-create](https://github.com/enriqueleonardorivera-create)

El trabajo pesado es de [UTM](https://github.com/utmapp/UTM), [QEMU](https://www.qemu.org) y [viogpu-wddm](https://github.com/utmapp/viogpu-wddm). El código de Ventana tiene [licencia MIT](LICENSE).

Ventana es un proyecto independiente, sin relación con Microsoft ni con UTM. Windows es una marca de Microsoft.
