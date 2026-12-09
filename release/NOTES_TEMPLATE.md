## What's new

- ...

## Downloads

- **Installer:** `PyGamer-Server-X.Y.Z-setup.exe`
- **Portable:** `PyGamer-Server-X.Y.Z-portable.zip`: unzip anywhere and run `pygamer-server.exe`. Keep `ViGEmClient.dll` in the same folder; the server needs it to create the virtual controller.
- **Checksums:** `SHA256SUMS`

## If your browser or antivirus flags the download

This build is not code-signed yet, so Chrome or Windows SmartScreen may warn about it.

1. In Chrome, open the downloads list and choose **Keep** on the blocked item.
2. If Windows shows "Windows protected your PC", click **More info**, then **Run anyway**.
3. To check your copy is the real one, run this in PowerShell and compare with `SHA256SUMS`:

   `Get-FileHash .\PyGamer-Server-X.Y.Z-setup.exe -Algorithm SHA256`
