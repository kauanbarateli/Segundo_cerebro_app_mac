#!/bin/bash
# Confere um zip de Release já pronto:  Scripts/release/verify.sh <zip>
set -euo pipefail

ZIP="${1:-}"
[ -f "$ZIP" ] || { echo "uso: $0 <SegundoCerebro-x.y.z-arm64.zip>" >&2; exit 2; }
AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"

erro() { echo "RECUSADO: $1" >&2; exit 1; }
ok() { echo "  ok  $1"; }

PASTA="$(mktemp -d "${TMPDIR:-/tmp}/sc-verify.XXXXXX")"
# Desregistra do Launchpad/Spotlight os apps temporários antes de apagar a pasta.
desregistra() { /usr/bin/find "$1" -maxdepth 8 -name "*.app" -type d -prune -exec /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u {} \; 2>/dev/null || true; }
trap 'desregistra "$PASTA"; rm -rf "$PASTA"' EXIT
/usr/bin/ditto -x -k "$ZIP" "$PASTA/baixado"
[ "$(ls -A "$PASTA/baixado")" = "SegundoCerebro.app" ] || erro "o zip deve ter só SegundoCerebro.app"
APP="$PASTA/baixado/SegundoCerebro.app"
INFO="$APP/Contents/Info.plist"
campo() { /usr/bin/plutil -extract "$1" raw -o - "$INFO" 2>/dev/null || true; }

echo "Conferindo $(basename "$ZIP"):"

/usr/bin/codesign --verify --deep --strict "$APP" 2>"$PASTA/verify.log" \
  || { cat "$PASTA/verify.log" >&2; erro "a assinatura não confere"; }
ok "codesign --verify --deep --strict"

DETALHE="$(/usr/bin/codesign -dvv "$APP" 2>&1)"
grep -qE '^CodeDirectory .*flags=0x[0-9a-f]+\([^)]*runtime' <<<"$DETALHE" || erro "sem Hardened Runtime"
grep -qx "Signature=adhoc" <<<"$DETALHE" || erro "a assinatura não é ad hoc"
grep -qx "TeamIdentifier=not set" <<<"$DETALHE" || erro "o app leva um TeamIdentifier"
! grep -q "^Authority=" <<<"$DETALHE" || erro "o app leva o nome de um certificado"
ok "assinatura ad hoc com Hardened Runtime"

/usr/bin/codesign -d --entitlements - --xml "$APP" >"$PASTA/entitlements.plist" 2>/dev/null
/usr/bin/python3 -I "$AQUI/release-tool.py" check-entitlements "$PASTA/entitlements.plist"

[ "$(campo CFBundleIdentifier)" = "com.kauanbarateli.segundocerebro" ] || erro "identificador inesperado"
[ "$(campo LSMinimumSystemVersion)" = "27.0" ] || erro "LSMinimumSystemVersion diferente de 27.0"
ok "LSMinimumSystemVersion 27.0"
[ "$(campo SCWebOrigin)" = "https://www.segundocerebroapp.com.br" ] || erro "a Origem não é a de produção"
ok "Origem canônica de produção"
VERSAO="$(campo CFBundleShortVersionString)"
[ "$(basename "$ZIP")" = "SegundoCerebro-$VERSAO-arm64.zip" ] || erro "o nome do zip não bate com a versão $VERSAO"
ok "versão $VERSAO no nome do zip"
[ "$(campo CFBundleIconName)" = "AppIcon" ] && [ -f "$APP/Contents/Resources/Assets.car" ] || erro "sem o ícone"
ok "ícone AppIcon"

# Todo Mach-O do pacote, e não só o executável principal.
binarios=0
while IFS= read -r -d '' arquivo; do
  case "$(/usr/bin/file -b "$arquivo")" in
    *Mach-O*)
      binarios=$((binarios + 1))
      [ "$(/usr/bin/lipo -archs "$arquivo")" = "arm64" ] || erro "$(basename "$arquivo") não é só arm64"
      ;;
  esac
done < <(find "$APP" -type f -print0)
[ "$binarios" -gt 0 ] || erro "nenhum executável no pacote"
ok "só arm64 ($binarios Mach-O)"

/usr/bin/python3 -I "$AQUI/release-tool.py" check-package "$RAIZ" "$PASTA/baixado" "$ZIP"
