# d3DSe

Decrypt and re-encrypt Nintendo 3DS images (`.3ds`, `.cci`, `.cxi`, `.app`,
`.cia`).

**d3DSe ships no keys.** Point it at your own `aes_keys.txt`:

```bash
python3 -m pip install -r requirements.txt
python3 decrypt.py GAME.3ds --keys aes_keys.txt -o out/
python3 encrypt.py out/GAME.decrypted.3ds --keys aes_keys.txt -o out/
```

`--seeddb seeddb.bin` handles seed-encrypted titles (firmware 9.6+). A missing
key is reported with the exact line to add to your key file.

Source, tests and documentation: <https://github.com/OpenROMs/d3DSe>

Licence: GPL-3.0-or-later. See [LICENSE](LICENSE).
