# Segundo Cérebro para Mac · comandos do dia a dia. Rode `make help`.
#
# O Makefile usa o Xcode inteiro, sem mudar o xcode-select global, por DEVELOPER_DIR.
export DEVELOPER_DIR ?= /Applications/Xcode.app/Contents/Developer

SHELL := /bin/bash -o pipefail

KIT       := Packages/ShellKit
PROJECT   := App/SegundoCerebro.xcodeproj
SCHEME    := SegundoCerebro
DERIVED   := build/DerivedData
CONFIG    ?= Debug
APP       := $(DERIVED)/Build/Products/$(CONFIG)/SegundoCerebro.app
SIGNING   := App/Signing.local.xcconfig

.DEFAULT_GOAL := help
.PHONY: help project build run test test-kit signing clean

help: ## Lista os comandos
	@grep -hE '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F ':.*## ' '{printf "  make %-14s %s\n", $$1, $$2}'

project: ## Gera App/SegundoCerebro.xcodeproj a partir de App/project.yml
	@command -v xcodegen >/dev/null || { echo "Falta o XcodeGen: brew install xcodegen" >&2; exit 1; }
	cd App && xcodegen generate --spec project.yml --quiet

build: project ## Compila o app em build/DerivedData (CONFIG=Debug|Release)
	@mkdir -p build
	@echo "Compilando o Segundo Cérebro ($(CONFIG))…"
	@xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration $(CONFIG) \
	  -destination 'platform=macOS,arch=arm64' -derivedDataPath $(DERIVED) build \
	  > build/xcodebuild.log 2>&1 \
	  || { grep -E 'error:' build/xcodebuild.log | sort -u; \
	       echo "FALHOU. Log completo em build/xcodebuild.log" >&2; exit 1; }
	@grep -E 'warning:' build/xcodebuild.log | grep -v appintentsmetadataprocessor | sort -u || true
	@echo "Compilado: $(APP)"

run: build ## Compila e abre o app (reinicia se já estiver aberto)
	@pkill -x SegundoCerebro || true
	open $(APP)

test: test-kit ## Todos os testes automatizados

test-kit: ## Testes do pacote ShellKit (política de navegação e regras puras)
	swift test --package-path $(KIT)

signing: ## Gera App/Signing.local.xcconfig com o seu Personal Team (fora do git)
	App/Scripts/gen-signing.sh

clean: ## Apaga o build e o projeto gerado (e tira as cópias do Launchpad)
	@[ -d build ] && /usr/bin/find build -maxdepth 8 -name "*.app" -type d -prune -exec /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u {} \; 2>/dev/null || true
	rm -rf build App/SegundoCerebro.xcodeproj App/Generated $(KIT)/.build

# Alvos extras de cada frente (release, ícone etc.) ficam em mk/*.mk.
-include mk/*.mk
