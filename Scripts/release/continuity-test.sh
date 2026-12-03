#!/bin/bash
# `make test-continuity`: a troca de uma versão por outra preserva o container do sandbox e os
# dados do WebKit, sem alerta de "acessar dados de outros apps"?
#
# Gera 0.1.0 e 0.1.1 a partir do pacote do release, com um identificador só de teste (o container
# do app de verdade não é tocado) e a Origem apontando para um servidor local. Instala numa pasta
# temporária, abre, troca e abre de novo. Abre janelas na tela: não responda a nenhum alerta
# durante o teste.
set -euo pipefail

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAIZ="$(cd "$AQUI/../.." && pwd)"
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
ID="com.kauanbarateli.segundocerebro.continuidade"
PORTA="${CONTINUITY_PORT:-3987}"
ESPERA="${CONTINUITY_TIMEOUT:-30}"
CONTAINER="$HOME/Library/Containers/$ID"
LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

erro() { echo "FALHOU: $1" >&2; exit 1; }
PASTA="$(mktemp -d "${TMPDIR:-/tmp}/sc-continuidade.XXXXXX")"
INSTALADO="$PASTA/Instalacao/SegundoCerebro.app"
SERVIDOR=""
limpa() {
  [ -x "$PASTA/ferramenta" ] && "$PASTA/ferramenta" quit "$ID" || true
  pkill -f "$INSTALADO/Contents/MacOS/" 2>/dev/null || true
  [ -n "$SERVIDOR" ] && { kill "$SERVIDOR"; wait "$SERVIDOR"; } 2>/dev/null || true
  [ -d "$INSTALADO" ] && "$LSREGISTER" -u "$INSTALADO" 2>/dev/null || true
  /usr/bin/find "$PASTA" -maxdepth 8 -name "*.app" -type d -prune -exec /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u {} \; 2>/dev/null || true
  rm -rf "$PASTA"
  # Só o container deste identificador de teste. O macOS pode proteger a pasta.
  if [ -d "$CONTAINER" ]; then
    rm -rf "$CONTAINER" 2>/dev/null || true
    [ -d "$CONTAINER" ] && echo "Sobrou o container de teste (protegido pelo macOS): $CONTAINER" || true
  fi
}
trap limpa EXIT

! lsof -nP -iTCP:"$PORTA" -sTCP:LISTEN >/dev/null 2>&1 || erro "porta $PORTA ocupada; use CONTINUITY_PORT"
xcrun swiftc "$AQUI/continuity-tool.swift" -o "$PASTA/ferramenta"

"$AQUI/release.sh" "$PASTA/dist" "$PASTA/DerivedData" >"$PASTA/release.log" 2>&1 \
  || { cat "$PASTA/release.log" >&2; erro "o release falhou"; }

# --- as duas versões de teste --------------------------------------------------------------------
prepara() { # prepara <versão> <build>
  local app="$PASTA/versoes/$1/SegundoCerebro.app"
  /usr/bin/ditto -x -k "$PASTA"/dist/*.zip "$PASTA/versoes/$1"
  local info="$app/Contents/Info.plist"
  /usr/bin/plutil -replace CFBundleIdentifier -string "$ID" "$info"
  /usr/bin/plutil -replace CFBundleShortVersionString -string "$1" "$info"
  /usr/bin/plutil -replace CFBundleVersion -string "$2" "$info"
  /usr/bin/plutil -replace SCWebOrigin -string "http://localhost:$PORTA" "$info"
  /usr/bin/codesign --force --sign - --timestamp=none --options runtime --identifier "$ID" \
    --entitlements "$RAIZ/App/SegundoCerebro.entitlements" "$app" 2>/dev/null || erro "assinatura de $1"
  echo "  $1: cdhash $(/usr/bin/codesign -dvvv "$app" 2>&1 | sed -n 's/^CDHash=//p')"
}
echo "Assinatura do teste: ad hoc"
prepara 0.1.0 1
prepara 0.1.1 2

MARCA="$(/usr/bin/uuidgen)"
RELATOS="$PASTA/relatos.jsonl"
: >"$RELATOS"
/usr/bin/python3 -I "$AQUI/continuity-server.py" "$PORTA" "$MARCA" "$RELATOS" &
SERVIDOR=$!

instala() { # instala <versão>
  rm -rf "$INSTALADO"
  mkdir -p "$(dirname "$INSTALADO")"
  /usr/bin/ditto "$PASTA/versoes/$1/SegundoCerebro.app" "$INSTALADO"
}

abre() { # abre <rótulo> <relato esperado>
  local antes relato="" alertas i
  antes="$(wc -l <"$RELATOS" | tr -d ' ')"
  alertas="$("$PASTA/ferramenta" alerts)"
  open -n "$INSTALADO"
  for ((i = 0; i < ESPERA * 2; i++)); do
    if [ "$(wc -l <"$RELATOS" | tr -d ' ')" -gt "$antes" ]; then relato="$(tail -1 "$RELATOS")"; break; fi
    sleep 0.5
  done
  # Dá tempo para um alerta aparecer e para o WebKit gravar cookie e localStorage.
  sleep 5
  local novos
  novos="$(comm -13 <(sort <<<"$alertas") <("$PASTA/ferramenta" alerts | sort) | sed '/^$/d')"
  [ -z "$novos" ] || erro "$1: apareceu uma janela de alerta do sistema ($novos)"
  [ -n "$relato" ] || erro "$1: a página não carregou em ${ESPERA}s"
  echo "  $1: $relato"
  [ "$relato" = "$2" ] || erro "$1: esperava $2"
  "$PASTA/ferramenta" quit "$ID" || erro "$1: o app não encerrou"
  sleep 2
}

VAZIO='{"cookie": false, "localStorage": false}'
CHEIO='{"cookie": true, "localStorage": true}'
INICIO="$(date '+%Y-%m-%d %H:%M:%S')"
echo "O que o app já tinha guardado em cada abertura:"
instala 0.1.0
abre "0.1.0, primeira abertura " "$VAZIO"
abre "0.1.0, reaberta         " "$CHEIO"
instala 0.1.1
abre "0.1.1, no lugar da 0.1.0" "$CHEIO"
abre "0.1.1, reaberta         " "$CHEIO"
instala 0.1.0
abre "volta para a 0.1.0      " "$CHEIO"

# Registro do sistema: o TCC chegou a avaliar o acesso a dados de outro app?
PEDIDOS="$(/usr/bin/log show --start "$INICIO" --style compact \
  --predicate "process == \"tccd\" AND eventMessage CONTAINS \"SystemPolicyAppData\" AND eventMessage CONTAINS \"$ID\"" \
  2>/dev/null | grep -c "$ID" || true)"
echo "Linhas do tccd sobre SystemPolicyAppData para o app de teste: $PEDIDOS"

echo
echo "test-continuity (ad hoc): container e sessão preservados, sem alerta."
