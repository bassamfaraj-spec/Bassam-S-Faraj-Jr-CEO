# Cloud migration and offload runbook

© 2026 Bassam S Faraj Jr, also known as Bassam Faraj. All rights reserved.

Prepared December 17, 2026, for the owner's MacBook Air (Mac14,15, 8 GiB RAM, macOS 27.2 per [PRODUCT-FOOTPRINT-MAP.md](./PRODUCT-FOOTPRINT-MAP.md)). It covers shrinking "System Data", backing up and offloading to the Toshiba external drive, moving files to iCloud and other clouds, and finding the legal notices in Settings.

**Status:** nothing here has been run yet. The cloud session that wrote this could not reach the Mac: the Remote Control connection was refused five times with no cause given. Every step runs on the Mac. Read-only steps are marked; anything that erases or deletes waits for the owner's explicit yes.

## Ground rules

1. Back up before deleting anything: step 3 finishes before steps 4, 5 and 6 start.
2. Never delete an original until its copy is verified (step 5).
3. Erasing a drive destroys everything on it. Confirm what is on the Toshiba drive first.
4. No passwords, recovery codes, private keys or banking credentials go into any offload or cloud folder (Product Rule 1 of the Product Lineup).
5. Keep Xcode projects and git repositories out of iCloud Drive: syncing can evict or corrupt `.git` and build folders.

## Step 1 — Measure (read-only)

1. Open **System Settings → General → Storage** and note the size of each category, especially **System Data** and **Developer**.
2. In Terminal, these commands only read:

```bash
df -h /
```

```bash
du -sh ~/Library/Developer/Xcode/DerivedData ~/Library/Developer/Xcode/Archives ~/Library/Developer/Xcode/"iOS DeviceSupport" ~/Library/Developer/CoreSimulator ~/Library/Caches 2>/dev/null
```

```bash
tmutil listlocalsnapshots /
```

On a Mac used for Xcode work, build caches, simulators and device support files are usually the largest part of System Data.

## Step 2 — Prepare the Toshiba drive

1. Connect the drive and open **Disk Utility → View → Show All Devices**.
2. Check its format. Many portable drives ship as NTFS, which macOS can read but not write, or as exFAT.
3. Choose a layout. This is the owner's decision:
   - **Mac only:** APFS, with two volumes in one container: `TOSHIBA-TM` for Time Machine and `TOSHIBA-Offload` for files.
   - **Mac and Windows:** add a separate exFAT partition for files that other computers must read. Time Machine still needs APFS.
4. If the drive must be erased (Disk Utility → Erase → APFS, GUID Partition Map), copy anything already on it somewhere else first. **Erasing deletes all of it.**

## Step 3 — Back up first

**System Settings → General → Time Machine → Add Backup Disk** → choose `TOSHIBA-TM`. Let the first backup finish completely before going on.

## Step 4 — Shrink System Data safely

| What | How | Safe because |
|---|---|---|
| Xcode build caches | Storage → Developer → delete Xcode caches, if listed; or delete `~/Library/Developer/Xcode/DerivedData` | Rebuilt on the next build (BSFJ Studio's curation already treats these as regenerable) |
| Unavailable simulators | `xcrun simctl delete unavailable` | Removes only simulators for runtimes no longer installed |
| Old device support | Delete folders in `~/Library/Developer/Xcode/iOS DeviceSupport` for iOS versions you no longer test on | Recreated when that device connects again |
| iPhone and iPad backups | Finder → select the device → Manage Backups | Copy any you want to keep to the Toshiba drive first |
| Local Time Machine snapshots | macOS thins these automatically; remove one with `tmutil deletelocalsnapshots <date>` | Step 3's external backup already holds the data |

Do not delete anything under `/System`, `/Library`, or folders in `~/Library` you do not recognize.

## Step 5 — Offload to the Toshiba drive (copy, verify, then remove)

Copy with macOS's own `ditto`, which keeps file metadata:

```bash
ditto "$HOME/Movies" "/Volumes/TOSHIBA-Offload/Movies"
```

Verify: this prints nothing when the copy is identical.

```bash
diff -rq "$HOME/Movies" "/Volumes/TOSHIBA-Offload/Movies"
```

Delete the original only after the check prints nothing. Repeat per folder, largest first, using the sizes from step 1.

## Step 6 — iCloud

1. **System Settings → [your name] → iCloud**: turn on iCloud Drive and, if wanted, Desktop & Documents Folders. Turn on **Optimize Mac Storage** so older files stay in iCloud and download when opened.
2. **Photos → Settings → iCloud → Optimize Mac Storage** keeps full-size photos in iCloud.
3. Check the iCloud+ plan has room before syncing large folders.

**This explains the Sentinel blocker.** The footprint map says Sentinel's source files are "iCloud placeholders". That is what Optimize Mac Storage does: it evicts files and leaves placeholders. To get them back, right-click the Sentinel folder in Finder and choose **Keep Downloaded** (or **Download Now**), wait for the cloud icons to clear, then build. Afterwards, move the project out of iCloud Drive (ground rule 5).

## Step 7 — Other clouds, for every platform

iCloud covers Apple devices. For Windows, Android and Linux, pick one cross-platform cloud. This is the owner's decision:

| Option | Fits |
|---|---|
| Google Drive for desktop, OneDrive or Dropbox | Everyday files on every OS, with online-only (stream) mode |
| Amazon S3 or Google Cloud Storage, through `rclone` | Long-term archives and large media at low cost per GB |

Credentials go into a vault, never into chat or source code (A–Z gate C). The Bassam System blueprint already lists `MultiCloudStorage.swift`, a cloud-routing layer across storage backends ([BLUEPRINTS.md](./BLUEPRINTS.md)), which can later send files to iCloud or the chosen cloud.

## Step 8 — Legal notices in Settings

- **Mac:** Apple menu → System Settings → General → About, then scroll to the bottom. The software license agreement, regulatory certification and related legal links are there; the exact labels vary by macOS version. Each app's own notices are under its app menu → About.
- **iPhone and iPad:** Settings → General → Legal & Regulatory.
- **To keep copies:** where a pane allows it, print to PDF into `TOSHIBA-Offload/Legal`.

## A–Z checklist for this migration

| Gate | Done when |
|---|---|
| A – Access | The Mac connection works, or the owner runs the steps at the Mac |
| B – Build | The backup is built: step 3's first Time Machine backup has finished |
| C – Credentials | Cloud account credentials are in a vault |
| D – Decisions | The owner has chosen the drive layout, the clouds, and what to delete |
| E – Export | Every offloaded folder passed the `diff -rq` check |
| Z – Zero blockers | Nothing above is open; only then are originals deleted |

See [PRODUCT-CATALOG-A-Z.md](./PRODUCT-CATALOG-A-Z.md) for Amber Bloom, the candidate product built on this plan.
