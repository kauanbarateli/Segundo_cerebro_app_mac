#!/bin/bash
# `make test-release`: roda o release numa pasta descartável, confere o resultado e prova que as
# conferências recusam pacotes adulterados. Não toca em dist/.
set -euo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PASTA="$(mktemp -d "${TMPDIR:-/tmp}/sc-test-release.XXXXXX")"
# Desregistra do Launchpad/Spotlight os apps temporários antes de apagar a pasta.
desregistra() { /usr/bin/find "$1" -maxdepth 8 -name "*.app" -type d -prune -exec /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u {} \; 2>/dev/null || true; }
trap 'desregistra "$PASTA"; rm -rf "$PASTA"' EXIT
falha() { echo "FALHOU: $1" >&2; exit 1; }

"$AQUI/release.sh" "$PASTA/dist" "$PASTA/DerivedData"

echo
echo "Conferindo a pasta de saída:"
ZIPS=("$PASTA/dist"/SegundoCerebro-*-arm64.zip)
[ "${#ZIPS[@]}" = 1 ] && [ -f "${ZIPS[0]}" ] || falha "esperava exatamente um zip"
ZIP="${ZIPS[0]}"
NOME="$(basename "$ZIP")"
VERSAO="${NOME#SegundoCerebro-}"; VERSAO="${VERSAO%-arm64.zip}"
(cd "$PASTA/dist" && /usr/bin/shasum -a 256 -c SHA256SUMS >/dev/null) || falha "SHA256SUMS não confere"
echo "  ok  SHA256SUMS"
grep -q "^# Segundo Cérebro para Mac $VERSAO\$" "$PASTA/dist/release-notes.md" || falha "notas sem a versão"
grep -q "Abrir Mesmo Assim" "$PASTA/dist/release-notes.md" || falha "notas sem a instalação"
echo "  ok  release-notes.md"

# --- controles negativos: cada adulteração precisa ser recusada ----------------------------------
echo
echo "Controles negativos:"
recusa() { # recusa <descrição> <trecho esperado> <função que adultera>
  local palco="$PASTA/negativo"
  rm -rf "$palco"; mkdir -p "$palco"
  /usr/bin/ditto -x -k "$ZIP" "$palco/app"
  "$3" "$palco/app/SegundoCerebro.app"
  /usr/bin/ditto -c -k --keepParent "$palco/app/SegundoCerebro.app" "$palco/$NOME"
  if "$AQUI/verify.sh" "$palco/$NOME" >"$palco/saida.log" 2>&1; then falha "aceitou: $1"; fi
  grep -q "$2" "$palco/saida.log" || { cat "$palco/saida.log" >&2; falha "recusou '$1' por outro motivo"; }
  echo "  ok  recusa $1"
}
assina() { # assina <app> <entitlements>
  /usr/bin/codesign --force --sign - --timestamp=none --options runtime --entitlements "$2" "$1" 2>/dev/null
}
RAIZ="$(cd "$AQUI/../.." && pwd)"
entitlement_a_mais() {
  cp "$RAIZ/App/SegundoCerebro.entitlements" "$PASTA/extra.entitlements"
  /usr/libexec/PlistBuddy -c "Add :com.apple.security.get-task-allow bool true" "$PASTA/extra.entitlements"
  assina "$1" "$PASTA/extra.entitlements"
}
origem_de_desenvolvimento() {
  /usr/bin/plutil -replace SCWebOrigin -string "http://localhost:3000" "$1/Contents/Info.plist"
  assina "$1" "$RAIZ/App/SegundoCerebro.entitlements"
}
xcconfig_no_pacote() {
  echo "// exemplo" >"$1/Contents/Resources/Signing.local.xcconfig"
  assina "$1" "$RAIZ/App/SegundoCerebro.entitlements"
}
caminho_pessoal() {
  echo "$HOME/projeto" >"$1/Contents/Resources/rastro.txt"
  assina "$1" "$RAIZ/App/SegundoCerebro.entitlements"
}
assinatura_quebrada() { echo "alterado" >"$1/Contents/Resources/depois-da-assinatura.txt"; }

recusa "entitlement a mais" "entitlements fora do esperado" entitlement_a_mais
recusa "Origem de desenvolvimento" "não é a de produção" origem_de_desenvolvimento
recusa "xcconfig no pacote" "arquivo de assinatura" xcconfig_no_pacote
recusa "caminho pessoal no pacote" "pasta pessoal" caminho_pessoal
recusa "arquivo posto depois da assinatura" "assinatura não confere" assinatura_quebrada

echo
echo "test-release: tudo certo."
