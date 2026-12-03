#!/usr/bin/python3
"""Conferências e notas do `make release`. Roda com `/usr/bin/python3 -I`.

  release-tool.py notas <CHANGELOG.md> <versão> <saída> <zip>
  release-tool.py check-entitlements <entitlements.plist>
  release-tool.py check-package <raiz> <pasta ou zip>...

`check-package` recusa arquivos de assinatura ou ambiente, marcas de segredo e dados desta
máquina (team ID, e-mail e nome do certificado, caminhos pessoais). Os valores são lidos na hora
e **nunca são escritos na saída**.

Adaptado do release-tool.py do Timbro.
"""

import os
import plistlib
import pwd
import re
import subprocess
import sys
import zipfile

EXPECTED_ENTITLEMENTS = {
    "com.apple.security.app-sandbox",
    "com.apple.security.network.client",
    "com.apple.security.files.user-selected.read-write",
    "com.apple.security.files.downloads.read-write",
}

FORBIDDEN_NAMES = re.compile(
    r"(\.xcconfig|\.mobileprovision|\.provisionprofile|\.p12|\.pem|\.key)$|(^|/)\.env(\.|$)",
    re.IGNORECASE)

SECRET_MARKS = {
    "chave privada": re.compile(rb"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    "chave secreta do Supabase": re.compile(rb"sb_secret_[A-Za-z0-9_-]{16,}"),
    "JWT": re.compile(rb"eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,}"),
    "token do GitHub": re.compile(rb"gh[pousr]_[A-Za-z0-9]{36}"),
    "variável de equipe de assinatura": re.compile(rb"DEVELOPMENT_TEAM\s*="),
}

#: Menor que isto, um valor casaria por acaso com os bytes de um binário.
SHORTEST_VALUE = 6


def run(command, text_in=None):
    """A saída de um comando, ou vazio se ele não existe ou falha."""
    try:
        done = subprocess.run(command, input=text_in, capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return ""
    return done.stdout if done.returncode == 0 else ""


# --- De onde vêm os valores a procurar ----------------------------------------------------------


def from_xcconfig(root):
    """O team do `Signing.local.xcconfig` deste repositório e, num worktree, do checkout principal."""
    roots = [root]
    common = run(["git", "-C", root, "rev-parse", "--path-format=absolute", "--git-common-dir"])
    if common.strip():
        roots.append(os.path.dirname(common.strip()))
    for item in dict.fromkeys(roots):
        try:
            with open(os.path.join(item, "App", "Signing.local.xcconfig"), encoding="utf-8") as file:
                text = file.read()
        except OSError:
            continue
        for value in re.findall(r"^\s*DEVELOPMENT_TEAM\s*=\s*([^\s/;]+)", text, re.MULTILINE):
            yield "team ID", value


def from_security():
    """Os certificados de assinatura do chaveiro: o nome de cada identidade e o assunto dela."""
    security = "/usr/bin/security"
    listing = run([security, "find-identity", "-p", "codesigning"])
    for common_name in dict.fromkeys(re.findall(r'"([^"]+)"', listing)):
        # "Apple Development: pessoa@exemplo.com (ABCDE12345)"
        match = re.match(r"[^:]+:\s*(.*?)\s*(?:\(([A-Z0-9]{10})\))?$", common_name)
        if match:
            who, identifier = match.group(1), match.group(2)
            yield ("e-mail do certificado" if "@" in who else "nome do certificado"), who
            if identifier:
                yield "identificador do certificado", identifier
        pem = run([security, "find-certificate", "-c", common_name, "-p"])
        if not pem:
            continue
        subject = run(
            ["/usr/bin/openssl", "x509", "-noout", "-subject", "-nameopt", "multiline,utf8"], pem)
        for field, value in re.findall(r"^\s*(\w+)\s*=\s*(.+?)\s*$", subject, re.MULTILINE):
            if field == "organizationalUnitName":
                yield "team ID", value
            elif field == "organizationName":
                yield "nome do certificado", value
            elif field == "emailAddress":
                yield "e-mail do certificado", value


def local_paths(root):
    for home in (pwd.getpwuid(os.getuid()).pw_dir, os.environ.get("HOME", "")):
        yield "caminho da sua pasta pessoal", home
    yield "caminho do repositório", os.path.realpath(root)


def needles(value):
    """As formas em que um texto aparece num app: UTF-8 e, num plist binário, UTF-16."""
    lowered = value.lower()
    return {lowered.encode("utf-8"), lowered.encode("utf-16-le"), lowered.encode("utf-16-be")}


# --- A procura -----------------------------------------------------------------------------------


def contents(target):
    """(nome, bytes) de cada arquivo. Um zip entra inteiro e entrada por entrada."""
    if os.path.isdir(target):
        for folder, folders, files in os.walk(target):
            folders.sort()
            for name in sorted(files):
                path = os.path.join(folder, name)
                shown = os.path.relpath(path, target)
                if os.path.islink(path):
                    yield shown, os.readlink(path).encode("utf-8")
                else:
                    with open(path, "rb") as file:
                        yield shown, file.read()
        return
    name = os.path.basename(target)
    with open(target, "rb") as file:
        yield name, file.read()
    if zipfile.is_zipfile(target):
        with zipfile.ZipFile(target) as archive:
            for entry in archive.infolist():
                yield f"{name} › {entry.filename}", archive.read(entry)


def check_package(root, targets):
    certificate = [(label, value) for label, value in
                   list(from_xcconfig(root)) + list(from_security()) if len(value) >= SHORTEST_VALUE]
    if not certificate:
        print("  AVISO  sem certificado nesta máquina: só os caminhos pessoais foram comparados.")
    wanted = {value: label for label, value in local_paths(root) if len(value) >= SHORTEST_VALUE}
    wanted.update({value: label for label, value in certificate})
    searched = [(label, value, needles(value)) for value, label in wanted.items()]

    def mask(text):
        for value in wanted:
            text = re.sub(re.escape(value), "***", text, flags=re.IGNORECASE)
        return text

    found, files = set(), 0
    for target in targets:
        for shown, data in contents(target):
            files += 1
            lowered, name = data.lower(), shown.lower()
            if FORBIDDEN_NAMES.search(shown):
                found.add(("arquivo de assinatura ou ambiente", mask(shown)))
            for label, mark in SECRET_MARKS.items():
                if mark.search(data):
                    found.add((label, mask(shown)))
            for label, value, forms in searched:
                if value.lower() in name:
                    found.add((label, "um nome de arquivo"))
                elif any(form in lowered for form in forms):
                    found.add((label, mask(shown)))
    if found:
        print("RECUSADO: o pacote leva o que não pode ser publicado:", file=sys.stderr)
        for label, where in sorted(found):
            print(f"  - {label} em {where}", file=sys.stderr)
        return 1
    print(f"  ok  sem xcconfig, team, segredos ou caminhos pessoais ({files} arquivos conferidos)")
    return 0


# --- Entitlements e notas ------------------------------------------------------------------------


def check_entitlements(path):
    try:
        with open(path, "rb") as file:
            found = plistlib.load(file)
    except (OSError, ValueError, plistlib.InvalidFileException):
        print("RECUSADO: o app não tem entitlements legíveis", file=sys.stderr)
        return 1
    enabled = {key for key, value in found.items() if value is True}
    if set(found) != EXPECTED_ENTITLEMENTS or enabled != EXPECTED_ENTITLEMENTS:
        extra = sorted(set(found) - EXPECTED_ENTITLEMENTS)
        missing = sorted(EXPECTED_ENTITLEMENTS - enabled)
        print(f"RECUSADO: entitlements fora do esperado (a mais: {extra}; faltando: {missing})",
              file=sys.stderr)
        return 1
    print("  ok  entitlements: sandbox, network.client, user-selected e downloads, nada além")
    return 0


def write_notes(changelog, version, output, zip_name):
    with open(changelog, encoding="utf-8") as file:
        text = file.read()
    match = re.search(
        rf"^## \[?{re.escape(version)}\]?[^\n]*\n(.*?)(?=^## |\Z)", text, re.MULTILINE | re.DOTALL)
    if not match or not match.group(1).strip():
        print(f"erro: o CHANGELOG.md não tem a seção da versão {version}", file=sys.stderr)
        return 1
    with open(output, "w", encoding="utf-8") as file:
        file.write(f"""# Segundo Cérebro para Mac {version}

{match.group(1).strip()}

## Instalação

Requer macOS 27 em Mac com Apple Silicon. O app é assinado ad hoc, sem notarização.

1. Baixe `{zip_name}` e abra o arquivo para descompactar.
2. Arraste **SegundoCerebro.app** para a pasta **Aplicativos**.
3. Abra o app. O macOS vai avisar que não conseguiu verificá-lo: clique em **OK** (não mova para o Lixo).
4. Vá em **Ajustes do Sistema > Privacidade e Segurança**, role até **Segurança** e clique em **Abrir Mesmo Assim**.
5. Confirme com Touch ID ou senha. Esse passo se repete a cada versão baixada.

## Conferir o download

Com o zip e o `SHA256SUMS` na mesma pasta:

```bash
shasum -a 256 -c SHA256SUMS
```
""")
    return 0


def main(argv):
    command, args = (argv[0], argv[1:]) if argv else ("", [])
    if command == "notas" and len(args) == 4:
        return write_notes(*args)
    if command == "check-entitlements" and len(args) == 1:
        return check_entitlements(*args)
    if command == "check-package" and len(args) >= 2:
        return check_package(args[0], args[1:])
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
