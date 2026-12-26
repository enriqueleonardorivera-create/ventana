#!/bin/zsh
# Ventana's one-line installer. Paste this in Terminal:
#
#   /bin/zsh -c "$(curl -fsSL https://raw.githubusercontent.com/enriqueleonardorivera-create/ventana/main/install.sh)"
#
# It installs what is missing (Apple's command line tools, Rosetta, UTM), puts Ventana in ~/Ventana
# and runs `ventana install`. Paste it again to update Ventana.
# Options go after a word for $0:  /bin/zsh -c "$(curl …)" ventana --yes --vm "Windows"
# Everything is inside main(), so a download that is cut short runs nothing.

main() {
emulate -L zsh
set -euo pipefail
autoload -Uz is-at-least

local REPO=enriqueleonardorivera-create/ventana
local ARCHIVE=https://github.com/$REPO/archive/refs/heads/main.tar.gz
local DEST=$HOME/Ventana
local APPS=/Applications
local UTM_DMG=https://github.com/utmapp/UTM/releases/latest/download/UTM.dmg
local UTM_TEAM=WDNLXAD4W8        # the Developer ID that signs UTM
local MIN_UTM=5.0.9
local MARK=.installed-by-ventana

typeset -gi SPANISH=0
[[ $(defaults read -g AppleLanguages 2>/dev/null | tr -d ' "(\n') == es* ]] && SPANISH=1
m() { if (( SPANISH )); then print -r -- "$1"; else print -r -- "$2"; fi; }          # m "español" "English"
step() { print; print -r -- "==> $(m "$1" "$2")"; }
die() { print -r -- "✗ $(m "$1" "$2")" >&2; exit 1; }

# ---------------------------------------------------------------- what is missing

[[ $(sysctl -n hw.optional.arm64 2>/dev/null) == 1 ]] || die "Ventana necesita una Mac con chip de Apple (M1 o más nuevo)." "Ventana needs a Mac with Apple silicon (M1 or later)."
is-at-least 14 "$(sw_vers -productVersion)" || die "Ventana necesita macOS 14 o más nuevo." "Ventana needs macOS 14 or later."

have_tools() { xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1; }
have_rosetta() { arch -x86_64 /usr/bin/true 2>/dev/null; }

if [[ -e $DEST && ! -f $DEST/$MARK ]]; then
  die "Ya tienes una carpeta $DEST que no hizo este instalador. Muévela o cámbiale el nombre y vuelve a pegar la línea." \
      "You already have a folder $DEST that this installer did not make. Move or rename it and paste the line again."
fi

local utm_version=
if [[ -d $APPS/UTM.app ]]; then
  utm_version=$(defaults read "$APPS/UTM.app/Contents/Info" CFBundleShortVersionString)
  is-at-least $MIN_UTM "$utm_version" || die "Tienes UTM $utm_version y Ventana necesita $MIN_UTM o más nuevo. Actualízalo en https://mac.getutm.app (o en la App Store, si lo compraste ahí) y vuelve a pegar la línea." \
    "You have UTM $utm_version and Ventana needs $MIN_UTM or later. Update it at https://mac.getutm.app (or in the App Store, if you bought it there) and paste the line again."
fi

local -a missing; missing=()
have_tools || missing+=("$(m "las herramientas de Apple para compilar la app" "Apple's command line tools, to compile the app")")
have_rosetta || missing+=("$(m "Rosetta, de Apple (UTM la usa para la aceleración 3D)" "Apple's Rosetta (UTM uses it for 3D acceleration)")")
[[ -n $utm_version ]] || missing+=("$(m "UTM, de su página oficial (unos 300 MB)" "UTM, from its official page (about 300 MB)")")

if (( $#missing )); then
  m "Antes de ajustar Windows voy a instalar:" "Before tuning Windows, this will be installed:"
  local item; for item in $missing; do print -r -- "  • $item"; done
  local answer
  print -rn -- "$(m "¿Seguimos? [s/N] " "Continue? [y/N] ")"
  if (( ${@[(Ie)--yes]} )); then
    print -r -- "--yes"
  elif ! read -r answer; then
    print
    die "No hay quién conteste aquí, así que no instalé nada. Si estás de acuerdo, repite con --yes." \
        "There is nobody to answer here, so nothing was installed. If you agree, repeat with --yes."
  elif [[ $answer != [sSyY]* ]]; then
    exit 0
  fi
fi

typeset -g WORK; WORK=$(mktemp -d)
cleanup() {
  [[ -d ${WORK:?}/mnt ]] && hdiutil detach -quiet "$WORK/mnt" 2>/dev/null
  rm -rf "${WORK:?}"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# ---------------------------------------------------------------- install it

if ! have_tools; then
  step "Instalando las herramientas de Apple" "Installing Apple's command line tools"
  xcode-select --install >/dev/null 2>&1 || true
  m "Acepta en la ventana que abrió macOS. Espero aquí a que termine; puede tardar varios minutos.
Si la cerraste sin aceptar, presiona Control + C y vuelve a pegar la línea." \
"Accept in the window that macOS opened. This waits until it finishes, which can take several minutes.
If you closed it without accepting, press Control + C and paste the line again."
  until have_tools; do sleep 5; done
fi

if ! have_rosetta; then
  step "Instalando Rosetta" "Installing Rosetta"
  softwareupdate --install-rosetta || true     # Apple asks here to accept its license
  have_rosetta || die "Rosetta no quedó instalada. Corre esto en la Terminal, acepta la licencia de Apple y vuelve a empezar: softwareupdate --install-rosetta" \
                      "Rosetta was not installed. Run this in Terminal, accept Apple's license and start again: softwareupdate --install-rosetta"
fi

if [[ -z $utm_version ]]; then
  step "Descargando UTM" "Downloading UTM"
  [[ -w $APPS ]] || die "Tu usuario no puede instalar en Aplicaciones. Usa una cuenta de administrador." "Your user cannot install in Applications. Use an administrator account."
  curl -fL --progress-bar -o "$WORK/UTM.dmg" "$UTM_DMG" || die "No se pudo descargar UTM." "UTM could not be downloaded."
  mkdir "$WORK/mnt"
  hdiutil attach -quiet -readonly -nobrowse -mountpoint "$WORK/mnt" "$WORK/UTM.dmg" || die "La descarga de UTM está dañada." "The UTM download is damaged."
  codesign --verify --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$UTM_TEAM\"" "$WORK/mnt/UTM.app" 2>/dev/null \
    || die "El UTM descargado no trae la firma de sus autores; no lo voy a instalar." "The downloaded UTM is not signed by its authors; it will not be installed."
  ditto "$WORK/mnt/UTM.app" "$APPS/.UTM-ventana.app"
  mv "$APPS/.UTM-ventana.app" "$APPS/UTM.app"
  open -g "$APPS/UTM.app"
  print -r -- "    UTM $(defaults read "$APPS/UTM.app/Contents/Info" CFBundleShortVersionString)"
fi

step "Descargando Ventana" "Downloading Ventana"
mkdir "$WORK/new"
{ curl -fsSL "$ARCHIVE" | tar -xz -C "$WORK/new" --strip-components 1; } || die "No se pudo descargar Ventana." "Ventana could not be downloaded."
[[ -x $WORK/new/ventana && -d $WORK/new/guest && -f $WORK/new/launcher/main.swift ]] || die "La descarga de Ventana llegó incompleta." "The Ventana download is incomplete."
touch "$WORK/new/$MARK"
ditto "$WORK/new" "$DEST"        # an update keeps any file of yours in the folder
print -r -- "    $DEST"

print
"$DEST/ventana" install "$@"
}

main "$@"
