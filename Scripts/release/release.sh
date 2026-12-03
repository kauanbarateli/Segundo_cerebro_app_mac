#!/bin/bash
# Empacota a Release pública do Segundo Cérebro para Mac (ADR-0002). `make release` chama:
#
#   Scripts/release/release.sh <pasta de saída> <DerivedData>
#
# Compila em Release, tira os símbolos de depuração, assina ad hoc, gera
# SegundoCerebro-<versão>-arm64.zip, SHA256SUMS e release-notes.md. Tudo é conferido num
# palco temporário: se algo falha, a pasta de saída fica como estava. Não publica nada.
set -euo pipefail

SAIDA="${1:-}"
DERIVADOS="${2:-}"
[ -n "$SAIDA" ] && [ -n "$DERIVADOS" ] || { echo "uso: $0 <pasta de saída> <DerivedData>" >&2; exit 2; }

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
ID_DO_APP="com.kauanbarateli.segundocerebro"

erro() { echo "erro: $1" >&2; exit 1; }
ferramenta() { /usr/bin/python3 -I "$AQUI/release-tool.py" "$@"; }

[ -d "$RAIZ/App/SegundoCerebro.xcodeproj" ] || erro "falta o projeto; rode make project"

PALCO="$(mktemp -d "${TMPDIR:-/tmp}/sc-release.XXXXXX")"
# Desregistra do Launchpad/Spotlight os apps temporários antes de apagar a pasta.
desregistra() { /usr/bin/find "$1" -maxdepth 8 -name "*.app" -type d -prune -exec /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u {} \; 2>/dev/null || true; }
trap 'desregistra "$PALCO"; rm -rf "$PALCO"' EXIT

# --- build limpo, sem herdar o Signing.local.xcconfig --------------------------------------------
mkdir -p "$DERIVADOS"
rm -rf "$DERIVADOS/Build"
echo "Compilando em Release…"
# As variáveis na linha de comando vencem o xcconfig: nenhum team entra no pacote.
xcodebuild -project "$RAIZ/App/SegundoCerebro.xcodeproj" -scheme SegundoCerebro \
  -configuration Release -destination 'platform=macOS,arch=arm64' \
  -derivedDataPath "$DERIVADOS" \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= \
  CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
  clean build >"$DERIVADOS/xcodebuild.log" 2>&1 \
  || { grep -E 'error:' "$DERIVADOS/xcodebuild.log" | sort -u >&2 || true
       erro "o build falhou; log em $DERIVADOS/xcodebuild.log"; }

ORIGEM="$DERIVADOS/Build/Products/Release/SegundoCerebro.app"
[ -d "$ORIGEM" ] || erro "o build não gerou $ORIGEM"

# --- sem símbolos de depuração e assinado de novo ------------------------------------------------
APP="$PALCO/SegundoCerebro.app"
/usr/bin/ditto --norsrc --noextattr --noqtn --noacl "$ORIGEM" "$APP"
# Os símbolos guardam o caminho completo dos fontes, com o nome da pasta de quem compila.
xcrun strip -S -x "$APP/Contents/MacOS/SegundoCerebro" 2>"$PALCO/strip.log" \
  || { cat "$PALCO/strip.log" >&2; erro "o strip falhou"; }
# --options runtime: numa assinatura ad hoc o Xcode desliga o Hardened Runtime sozinho.
/usr/bin/codesign --force --sign - --timestamp=none --options runtime \
  --identifier "$ID_DO_APP" --entitlements "$RAIZ/App/SegundoCerebro.entitlements" \
  "$APP" 2>"$PALCO/codesign.log" || { cat "$PALCO/codesign.log" >&2; erro "a assinatura falhou"; }

VERSAO="$(/usr/bin/plutil -extract CFBundleShortVersionString raw -o - "$APP/Contents/Info.plist")"
ZIP="SegundoCerebro-$VERSAO-arm64.zip"

ferramenta notas "$RAIZ/CHANGELOG.md" "$VERSAO" "$PALCO/release-notes.md" "$ZIP"

/usr/bin/ditto -c -k --keepParent --norsrc --noextattr --noqtn --noacl "$APP" "$PALCO/$ZIP"
(cd "$PALCO" && /usr/bin/shasum -a 256 "$ZIP" >SHA256SUMS)

# --- conferências sobre o zip, como quem baixa o recebe ------------------------------------------
"$AQUI/verify.sh" "$PALCO/$ZIP"

# --- publicar na pasta de saída ------------------------------------------------------------------
mkdir -p "$SAIDA"
rm -f "$SAIDA"/SegundoCerebro-*-arm64.zip "$SAIDA/SHA256SUMS" "$SAIDA/release-notes.md"
for arquivo in "$ZIP" release-notes.md SHA256SUMS; do
  cp "$PALCO/$arquivo" "$SAIDA/$arquivo"
  chmod 644 "$SAIDA/$arquivo"
done

echo
echo "Release $VERSAO pronta em $SAIDA (assinatura ad hoc):"
for arquivo in "$ZIP" SHA256SUMS release-notes.md; do
  printf '  %-36s %9s bytes\n' "$arquivo" "$(/usr/bin/stat -f %z "$SAIDA/$arquivo")"
done
sed 's/^/  /' "$SAIDA/SHA256SUMS"
echo "Nada foi publicado. Próximo passo: docs/release.md."
