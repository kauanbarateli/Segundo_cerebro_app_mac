# Release pública do app (ticket T03, ADR-0002). Passo a passo em docs/release.md.
# A assinatura é sempre ad hoc: o teste de continuidade passou com ela.

.PHONY: release test-release test-continuity

release: project ## Gera dist/: zip arm64, SHA256SUMS e notas da versão
	Scripts/release/release.sh dist build/release/DerivedData

test-release: project ## Roda o release numa pasta descartável e confere o pacote
	Scripts/release/test-release.sh

test-continuity: project ## Confere se a sessão sobrevive à troca de versão (abre o app)
	Scripts/release/continuity-test.sh
