# Clyra-Flip patches

Patches for [isiddharthsarkar/Clyra-Flip](https://github.com/isiddharthsarkar/Clyra-Flip),
kept here because they are needed to use that kernel with this OrangeFox tree.

Apply from the Clyra-Flip source root:

```bash
git clone https://github.com/isiddharthsarkar/Clyra-Flip
cd Clyra-Flip
git apply /path/to/Orangefox-Ruan-Dizi/patches/clyra-flip/0001-recovery-do-not-rewrite-the-theme-resolution.patch
```

| Patch | Why |
|---|---|
| `0001-recovery-do-not-rewrite-theme-resolution.patch` | Clyra's installer rewrites `twres/ui.xml` from the theme design width (1080) to the panel width (2560). TWRP scales the theme from that design width, so the rewrite badly distorts the UI and makes the installer re-patch recovery on every flash. |

See [../../docs/CLYRA-FLIP.md](../../docs/CLYRA-FLIP.md) for the full compatibility notes.
