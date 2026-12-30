# Fortnite EAC Reverse Engineering & Cheat Architecture Research

Research repository for reverse engineering Easy Anti-Cheat (EAC) behavior in Fortnite, documenting cheat/spoofer architecture, external vs. internal approaches, and emulator-related research.

## Scope

- EAC components, driver/device interfaces, and communication paths
- External cheat architecture (read-only memory access, overlay/input)
- Internal cheat architecture (module injection, hooking, runtime interaction)
- Emulator / execution-environment research
- Kernel/user-mode spoofing and detection-surface documentation
- Offsets, symbols, and versioned analysis notes

## Repository layout

```
/docs          Research notes and architecture documents
/offsets       Versioned offset and symbol tables
/src           Proof-of-concept and tooling source
/tools         Analysis, dumping, and automation scripts
/notes         Raw findings, experiment logs, and references
```

## Roadmap

1. Inventory EAC processes, services, drivers, and device objects
2. Document user-mode ↔ kernel-mode communication and IOCTL surfaces
3. Build a repeatable offset/schema extraction pipeline
4. Document external memory-access and overlay components
5. Document internal module and hooking concepts
6. Document input / mouse path research
7. Document detection surfaces and mitigation testing in controlled environments
8. Publish versioned offset tables and build notes

## Status

Initial scaffold. Research artifacts from the existing `vxwork/` directory can be imported once the repository is connected.
