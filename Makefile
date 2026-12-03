.PHONY: all docs serve lint verify-lint test secrets clean
all: lint verify-lint secrets test docs

docs:      ## zbuduj dokumentację (strict)
	python3 -m mkdocs build --strict -f github-pages/mkdocs.yml
serve:     ## podgląd lokalny
	python3 -m mkdocs serve -f github-pages/mkdocs.yml
lint:      ## shellcheck wszystkich skryptów
	shellcheck -S warning github-pages/scripts/*.sh zadanie-0*/artefakty/*.sh github-pages/implementation/task6-ota/tools/*.sh \
	  github-pages/implementation/task7-pki/ca/*.sh github-pages/implementation/task7-pki/device/*.sh github-pages/implementation/task7-pki/test/*.sh \
	  github-pages/implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-confirm \
	  github-pages/implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-counter \
	  github-pages/implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-apply \
	  github-pages/implementation/task6-ota/meta-rpi5-ota/recipes-core/ota-tools/files/ota-check-rollback
verify-lint: ## składnia + shellcheck skryptów weryfikacyjnych + spójność ID z docs + identyczne kopie skryptów
	@for f in github-pages/verification/*.sh github-pages/verification/stage-*/*.sh zadanie-0*/weryfikacja/*.sh; do bash -n "$$f" || exit 1; done
	@shellcheck -S warning github-pages/verification/*.sh github-pages/verification/stage-*/*.sh zadanie-0*/weryfikacja/*.sh
	@github-pages/scripts/check-verification-ids.sh
	@github-pages/scripts/check-copies.sh

secrets:   ## brak kluczy/tokenów w repo
	github-pages/scripts/check-secrets.sh
test:      ## testy lokalne (wymaga: softhsm2 opensc libengine-pkcs11-openssl mosquitto mosquitto-clients)
	python3 github-pages/implementation/task6-ota/tools/model-bootlogic.py
	bash github-pages/implementation/task6-ota/tools/test-signing.sh
	bash github-pages/implementation/task7-pki/test/local-test.sh
clean:
	rm -rf site
