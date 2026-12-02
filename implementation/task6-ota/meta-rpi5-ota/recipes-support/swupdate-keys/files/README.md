# Klucz publiczny do weryfikacji aktualizacji

Tu musi trafić `public.crt` (certyfikat podpisujący) przed buildem:

    source <(implementation/task6-ota/tools/gen-dev-signing-key.sh ~/ota-keys)
    cp ~/ota-keys/public.crt .

Klucz prywatny zostaje w tokenie PKCS#11 poza repozytorium.
