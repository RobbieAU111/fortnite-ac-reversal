# EAC-EOS architecture notes (general)

Supplementary public-knowledge notes on how Easy Anti-Cheat (EOS) is structured and deployed. Everything here is `[ext]`/`[inf]` — public documentation, vendor statements, and community research. It is not byte-verified against a specific build; use the pinned docs for build-specific claims.

## 1. Components

Easy Anti-Cheat EOS ships in four cooperating pieces:

- **Launcher/preflight** (`*_EAC_EOS.exe`) — verifies the install, fetches the module, runs environment gates, and starts the service before the game.
- **User-mode service** (`EasyAntiCheat_EOS.exe`) — pipe server, session framing, TPM attestation, and telemetry.
- **In-game module** — loaded into the title process, runs periodic scanners and reports.
- **Kernel driver** (`EasyAntiCheat_EOS.sys`) — object/process/thread callbacks, file minifilter, device IOCTL surface, integrity rescan.

## 2. Trust boundary

- The client detects and reports; it does not adjudicate permanent bans. Enforcement lives on Epic's backend and is applied with deferred/wave timing.
- Transport is encrypted and authenticated (session signing + PKI catalogue). The service validates the module and the game validates the EOS client interface.
- Telemetry flows over HTTPS to Epic endpoints tagged with account/session/build identity fields.

## 3. Detection pipeline (by ring)

- **Ring 3 (in-game):** module/VAD enumeration, window-class/title checks, integrity hashing of the game image and system DLLs, input statistics, and periodic environment-drift sampling.
- **Ring 0 (driver):** process/thread/handle callbacks, image-load callbacks, a file minifilter on game paths, driver-list enumeration, and a per-EPROCESS-authorized IOCTL surface used to read target memory for inspection.
- **Service:** attestation (TPM quote), pipe framing, and report assembly.

## 4. Attestation and identity

- TPM-backed attestation provides a hardware-rooted identity signal.
- A composite hardware/OS fingerprint is assembled from CPUID, SMBIOS, disk/volume identifiers, MAC addresses, GPU identifiers, and machine GUIDs. This is what makes a ban stick to a machine rather than an account.
- Registry anchors under the EOS keys persist across uninstall and are cheap cross-boot reads.

## 5. Enforcement model

- Local: kick from session, launcher refusal (preflight error keys), refusal to start.
- Backend: account action reasons (violation, cooldown, temporary/permanent ban) with cross-session correlation and deferred application.
- Rules updates ship independently of the game build via CDN, so blacklists can change without a game patch.

## 6. Research implications

- Build-specific offsets, IOCTL codes, and handler RVAs rotate per CDN build. Treat any table as structural and re-derive it against a pinned binary.
- Static analysis starts from imports → `DriverEntry` → device creation → dispatch table → callback registration.
- Dynamic analysis needs a disposable VM with kernel debugging; never run captures on a daily-driver host.
- Always record the build identifier and binary hashes alongside any captured fact, and tag each claim `[byte]`/`[observed]`/`[inf]`/`[ext]`.
