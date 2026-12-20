# Firmware Dump via Factory Mode (Optional)

The files in this folder are the research payload used to dump the firmware through the Anyka Factory mode hook. They are **not needed for normal use** once the RTSP payload is running.

## Provenance

All files in `payload/` are original work (MIT) for this project; no third-party binaries/libraries are included. See [../CREDITS.md](../CREDITS.md) for full attribution.

## How it works

- Anyka firmware checks for a `Factory/` folder at the SD card root at boot. If `Factory/config.sh` exists, the firmware runs it (as root) instead of starting the camera app.
- `config.sh` here writes `diag.txt`, copies a few system files, and dumps every `/dev/mtd*` partition (about 8 MB total flash) to `mtdN.bin`, then renames `Factory` to `Factory.done` and reboots.
- `factory_test.sh` is the variant invoked by the stock script; see `docs/02-sd-autostart-mechanism.md`.

## Steps

1. SD card **FAT32**, LF line endings on all scripts.
2. Copy the `Factory` folder to the card root so it becomes `X:\Factory\config.sh`.
3. Make sure there is no `debug` or `update` folder at the card root (those trigger other modes).
4. Insert the card before powering the camera on, then power it on.
5. Wait 2-3 minutes. The camera app will not start in this mode - that is expected when the trigger works.
6. Power off the camera, take out the card, and read `Factory/diag.txt`, `Factory/progress.txt`, and the `Factory/mtd*.bin` files.

If `diag.txt` does not appear: the card was not mounted at boot, the format is not FAT32, or your firmware does not use this hook.

## Warning

- Factory mode stops the camera app; the camera does not record during this mode.
- Only run this on your own camera. Firmware dumps may contain keys/device identity - never upload them to a repo/public place without cleaning them first.
