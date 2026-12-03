.PHONY: all docs serve lint verify-lint test secrets clean
all: lint verify-lint secrets test docs

docs:      ## zbuduj dokumentację (strict)
	python3 -m mkdocs build --strict -f github-pages/mkdocs.yml
serve:     ## podgląd lokalny
	python3 -m mkdocs serve -f github-pages/mkdocs.yml
lint:      ## shellcheck wszystkich skryptów
	shellcheck -S warning scripts/*.sh zadanie-0*/artefakty/*.sh implementation/task6-ota/tools/*.sh \
	  implementation/task7-pki/ca/*.sh implementation/task7-pki/device/*.sh implementation/task7-pki/test/*.sh \
	  implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-confirm \
	  implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-counter \
	  implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-apply \
	  implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-check-rollback
verify-lint: ## składnia + shellcheck skryptów weryfikacyjnych + spójność ID z docs + identyczne kopie skryptów
	@for f in verification/*.sh verification/stage-*/*.sh zadanie-0*/weryfikacja/*.sh; do bash -n "$$f" || exit 1; done
	@shellcheck -S warning verification/*.sh verification/stage-*/*.sh zadanie-0*/weryfikacja/*.sh
	@scripts/check-verification-ids.sh
	@scripts/check-copies.sh

secrets:   ## brak kluczy/tokenów w repo
	scripts/check-secrets.sh
test:      ## testy lokalne (wymaga: softhsm2 opensc libengine-pkcs11-openssl mosquitto mosquitto-clients)
	python3 implementation/task6-ota/tools/model-bootlogic.py
	bash implementation/task6-ota/tools/test-signing.sh
	bash implementation/task7-pki/test/local-test.sh
clean:
	rm -rf site
