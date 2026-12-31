# tFolderAudit user guide

A tab-by-tab guide to the interface. In the app, press **F1** to open the section for the current tab, or use **ⓘ › User guide**.
The guide window has the contents on the left (click to jump), a search box (Ctrl+F, Enter / F3 for the next match), a guide
language picker, a **Copy** button on every command block and **Open in browser** for printing.
The command line (Task Scheduler, Server Core, NAS) has its own guide: **ⓘ › Command-line guide**.

The **audit** tabs (Folder tree → Shared folders) are **read-only**: they never rename, delete, change permissions or
Active Directory, close files or disconnect sessions. Only the **Tools** tab changes data – always with a dry run,
a confirmation, a log and undo where possible.

## Getting started: scan a drive / folder {#start}

![Main window after a scan](tree)

1. Pick a source in the **Drive / folder** box: type a path (`D:\Data`, `\\server\share`), click **Sources ▾** to choose a drive / share,
   or **Browse folder…** – quickest: **drag & drop** a folder / drive from Explorer onto the window to scan it right away (dropping a
   file scans its folder; dropping several folders scans them together as multiple sources – PRO).
2. Click **SCAN** (F5). The status bar shows progress; **Stop** (Esc) ends the scan – what has been scanned stays available.
3. All tabs below share the scan result. F5 rescans the whole root; Shift+F5 rescans only the branch selected in the tree
   (faster right after cleaning up one folder).

- **Run as administrator**: the button in the top bar restarts the app through UAC so it can read folders you are denied
  (enables `SeBackupPrivilege`).
- **Multi-source scan** (PRO): **Sources ▾ › Source sets…** groups several drives / shares into a named set, scanned as one tree
  with one level-1 branch per source. The path box also accepts `source 1|source 2`.
- **From tNetKit**: endpoints / shared folders found by tNetKit offer **Open in tFolderAudit** (scans that share and opens the
  Permissions or Largest files tab) and **Export shares for tFolderAudit…** (saved as a source set, scanned as one tree).
- **Remote sources** (experimental, enable in Settings): **Sources ▾ › FTP / SFTP · OneDrive / SharePoint…**.
- **Click the tFolderAudit logo / name** (top left) to open About.
- **Version button** (always shown, first of the right-hand buttons – next to Administrator): **green** = latest version · **orange** = an update is available (*1.0.25 available*), downloading, or downloaded and waiting for a restart · **red** = the version in use is **outdated** (a newer one has been out for 30 days, or it is 2+ releases behind) · dark = not checked yet. Clicking does the right thing: About, the update window (what's new + Update now), restart into the new version, or check now.
- The top bar also has the language button, font size **Aa** (language / font size changes **apply instantly**, no restart – scan results, the open tab and running tasks such as scans, copies and folder watching are kept; if a dialog is open, it applies as soon as the dialog closes), **Guide** (F1 – opens the section for the current tab), **ⓘ** About & Pro activation and **Settings** (Ctrl+, – far right).
- Each scan saves a small summary on this computer for later comparison (trend, growth / shrink).

## Folder tree {#tree}

The size tree: one row per folder (optionally files too), a % bar relative to the parent folder, file / folder counts, modified date.

- Click a column header to sort; right-click a header to show / hide columns.
- Expand-level button (1, 2, 3 levels / *Expand all*), back / forward / parent folder (Alt+← / Alt+→ / Alt+↑), path bar,
  **Ctrl+F** to find in the tree (F3 / Shift+F3 next / previous match).
- **Filter** (View menu): hide empty folders, show only one file category (images, video…), filter by name pattern.
- **Storage map** on the right (treemap): bigger boxes are heavier; click a box to select that folder in the tree.
- **Right-click** a folder: Open, Show in Explorer, Copy path, Scan this folder, Rescan branch, Export report for this folder,
  Export folder tree diagram, Set as data group, Exclude from results, CMD / PowerShell here, Delete… – plus the Windows
  context menu (Shift + right-click: extended commands).
- **Del** = Recycle Bin, **Shift+Del** = delete permanently (asks first). Results update without rescanning.
- **Export this table as shown** (Ctrl+Shift+E): PDF / HTML / CSV with exactly the visible columns, order, sorting, filters and expanded branches.

## Data groups {#units}

![Data groups tab](units)

Data groups are the folders a report is keyed on (departments, projects…), at any level.

- Quick setup: right-click a folder in the tree › **Set as data group** / **Set subfolders as data groups**.
- **Edit data groups…**: a *Folder → Display name → Group* grid (e.g. `Accounting` → *Accounting Dept.* → *Back office*); pick many
  folders at once with **Browse folder…**. Data groups sharing a group get an extra table in the report.
- **Exclude nested groups from parent** (on by default): when both `Accounting` and `Accounting\Invoices` are chosen, each byte counts
  for one group only and the total is 100%. Turn it off to count the parent like Windows Properties does.
- The **vs. previous** column shows growth / shrink since the previous scan.
- At the bottom: **Storage trend** – total and largest groups (up to 180 days), growth per month, predicted date the drive fills up.
- Data groups are stored in the selected **report profile** (the *Profile* box on the tab).

## File breakdown {#class}

Three sub-tabs: **By file type**, **By file age** (with a storage map, export as shown) and **By owner**.

### By file type {#types}

![By file type](types)

Size and file count by category (documents, images, video, audio, archives & backups, source code…) and by extension.
Open a category to see its extensions; right-click to filter the tree by that type.

### By file age {#ages}

Size by last-modified date (under 30 days, 1–6 months, 6–12 months, 1–2 years, 2–5 years, over 5 years) – for archiving plans
or cleaning up old data. The "old file" threshold is set in the report profile.

### By owner {#owners}

Who uses how much space: click **Read owners** – reads the owner of every file in the scan (in the background; slow on large
folders / network drives). Table: owner, size, %, files, cost / year (when Storage cost is on). **Unknown accounts (orphaned SIDs)**
are shown in orange – **Fix unknown accounts…** opens Permissions › Back up & repair permissions. Export CSV.

## Find files {#findgrp}

### Quick search {#quick}

![Quick search](quick)

Search by **name** across whole drives with results as you type – **no scan needed** ("Everything"-style). Open it with **Ctrl+Shift+F**.

- Windows + **NTFS** drive + running **as administrator**: reads the MFT directly via the USN change journal – seconds for a million
  files, then keeps itself up to date from the journal (new / renamed / deleted files show up at once). Other drives (FAT, exFAT,
  network), no admin rights, Linux / NAS: walks the folders once and keeps the index in memory (click **Rebuild index** to re-read).
- Scope: **All hard drives** or one drive. Only names are indexed – size and modified time are read for the shown results only. Files
  with several names (hard links, e.g. system files in `System32` that also live in `WinSxS`) show one path when read via the MFT.
- Syntax (the **?** button): `contract` (all words, case-insensitive, accents optional) · `"monthly report"` (exact phrase) ·
  `*.bak`, `~$*` (name patterns) · `ext:pdf,docx` · `path:Accounting` · `folder:` / `file:` · `size:>1gb`, `size:<10kb` ·
  `modified:>2026-01-01` · `!temp` (exclude).
- Right-click a result: **Open**, **Open containing folder**, **Copy path**, **Scan the size of this folder**.
- Unlike **By conditions** next to it (which filters the *scan result* – folder sizes, attributes, file age…), Quick search finds names
  on whole drives without scanning first.

### By conditions {#find}

![Find files by conditions](findq)

Searches the scan result (no extra disk reads): name / exclude name (`* ?` patterns), extension, containing folder, size, modified date,
attributes (hidden, system, read-only, online-only…) – all conditions must match.

- 10 built-in sets (Outlook .pst, large videos, files older than 1 year…); **Save** your own sets.
- Type the short syntax directly, e.g. `ext=pst,ost; size>=1GB; age>=365` (same as the `--find` command-line option).
- Right-click a result: open, show in Explorer, copy path, delete… Export PDF / HTML / CSV.

### By format {#ftype}

Lists files by **group**: Video, Images, Music & audio, Documents, Spreadsheets, Presentations, PDF, E-books, Archives, Disk images & ISO,
Backups, Email, Databases, Programs & installers, Scripts & shortcuts, Source code, Fonts, Design & CAD.

- **Basic (free)**: by file extension, straight from the scan – no file is read. Minimum size, filter by name / folder, sort by column, CSV export.
- **Detect real type (PRO)**: reads the first 64 KB of each file and identifies it by its content signature (like `file` / libmagic) –
  finds files whose **extension was changed** or that have **no extension**. Status of each file:
  - **Wrong extension** – e.g. `movie.dat` is really an MP4 video, `report.xlsx` is really a Word document.
  - **No extension** – the type is known but the name has no extension.
  - **Disguised – dangerous** – a program / script with an image or document extension (`invoice.jpg` is an exe), a double extension
    (`invoice.pdf.exe`), a right-to-left override character in the name. Do not open it – check it with your antivirus.
  - **Content does not match extension** – `.docx`, `.jpg`, `.pdf`… but the content is not that type: a damaged file; random-looking
    content may mean it was **encrypted by ransomware**.
- **Show** filters by status (default *Issues* when *All groups* is selected). **Info** column: images – size, date taken, camera (EXIF);
  video – frame size, duration (MP4 / MOV / AVI).
- **Fix extensions…** renames *Wrong extension* / *No extension* files to the right extension (`movie.dat` → `movie.mp4`) – rename only,
  logged in `type-log\`, right-click › *Undo the last extension fix*. Never renames to a program extension; disguised files are not fixed and cannot be opened from here.
- Results are cached (`typecache.tsv`) – later runs only read new / changed files; online-only cloud files are skipped (no download is triggered).

### Largest files {#files}

The 1,000 largest files in the scan result, sorted by size; same context menu as *By conditions*.

### Duplicates {#dup}

![Find duplicate files](dup)

Finds files with **identical content** (byte for byte, regardless of name or date). Click **Find duplicates**.

- Reads as little as possible: same size → hash of start / middle / end → full hash (xxHash64). A hash cache means later runs only hash changed files.
- No false matches: hard links, online-only files (OneDrive not downloaded) and system files are skipped.
- Files < 500 KB are skipped by default; filter by category. **Wasted space** = (copies − 1) × size, also per data group.
- The **copy to keep** follows a rule (oldest, newest, shortest path, preferred folder); right-click › *Keep this copy* to choose manually.
- Default is **report only**. **Process…** acts only on the ticked surplus copies, by level: move to a quarantine folder (undoable) ·
  Recycle Bin · replace with a hard link · delete permanently. Every level shows a warning and needs a tick; the heavy ones need you
  to type the number of files. Files are re-hashed right before processing – changed / locked files are skipped. Logs in `dup-log\`.

**Modes** (PRO – no content is read, only name, size and date from the scan, so they are very fast):

- **Same name** – same file name in different folders (ignoring case and Vietnamese accents); flags *same size* (likely duplicates) or *different size*.
- **Similar names** – removes accents, separators and copy suffixes (`Copy`, `(1)`, `final`, `_v2`…) and compares name similarity within the same extension; set **Similar ≥** (default 85%).
- **Backup / version series** – same base name, different timestamp (`accounting_2026-12-01.bak`, `site_20261201_2300.zip`, `01-12-2026`…) or version number (`_v2`, `(3)`, `.001`, `.bak`).
  The timestamp comes from the name, otherwise the modified date. **Retention policy**: N newest · copies from N days (min. M) · GFS (newest per day / week / month / year) – type your own, change it any time without searching again; copies **outside the policy** can be cleaned up. **Backup health** warns about a stale newest copy, missing backups and unusually small copies. Each folder is its own series by default – tick *Merge series across folders* to merge.
- **Sort** groups: most wasted · name · file size · newest · most copies · path. Right-click › **Not a duplicate** hides a group (it won't show again – `dup-ignore.txt`).
- Name-based groups may differ in content → only **Quarantine** / **Recycle Bin**; size & modified date are re-checked right before acting.
- Scheduled runs: **Settings › Schedules & tasks › New schedule › Check backup series** (report + *Backup health* email alert).

## Permissions {#perm}

![Permission matrix](perm)

An **account × folder** matrix of NTFS permissions (read-only). Choose a depth and click **Build matrix**.

- icacls codes: **F** Full control · **M** Modify · **RX** Read & execute · **R** Read · **W** Write; **`*`** = special permissions /
  partial Deny (click the cell for details); **✕** = denied. Cells are coloured by the level where the permission is set.
- **Query Active Directory**: expands groups into members (including nested groups) and reads names / departments. Untick to use local groups only.
- On the matrix: **▸N** on a header = N more subfolders → double-click to go one level deeper; right-click a header to collapse a
  branch or exclude a folder; double-click a name / department cell to edit it, then **Save names** (CSV mapping file).
- **Sort & hide**: reorder accounts / folders (Alt+arrows), hide temporarily, show / hide the *Name*, *Department*, *Note* columns.
- **Excluded (N)**: folders / accounts left out of the audit (e.g. a backup service account) – reports always state the scope.
- **Exceptions & risks** view: broad groups with write access, permissions granted directly to users, Full control for normal accounts,
  orphaned SIDs, disabled accounts, Deny, inheritance turned off… with recommendations.
- **Changes** view: compared with the previous audit (newly granted, revoked, new / removed accounts).
- Permission **profiles** (*Profile* box, ⋯ button) remember depth, per-branch depth, names, scope, colours and view settings.
- **Export…**: colour Excel (.xlsx), HTML, CSV – *as shown* or *full*, choose columns / accounts / folders, with preview.
  **Report details…** sets title, document number, recipient, classification; **Unbranded report** (PRO) removes tFolderAudit branding.
- If the same root has been scanned for size, folder headers also show the size of each branch.

The **Permissions** tab has 4 sub-tabs: **Permission matrix** (above) · **Access check** · **Temporary access** · **Back up & repair permissions**.

### Access check {#access}

![Access check](access)

"Why can't this person open the folder?" – type or **pick the account** (▾ button: recently used, already has access to the folder, built-in groups, this computer's accounts; type 2+ letters to search Active Directory) – user or group: `COMPANY\lan.nguyen`, `lan.nguyen`, a group name – and
the **folder**, click **Why is access denied?**. Right-click a folder in the tree › *Access check…* opens this tab too.

- tFolderAudit computes **effective access** like Windows' *Effective Access* tab: all of the user's groups (including nested AD groups,
  Everyone, Authenticated Users), **share** permissions (when accessed through `\\server\share` – or a local share containing the folder)
  and **NTFS** permissions, taking the overlap.
- Verdict: *Full control / Modify / Read only / No access* + **what blocks it**: share permissions lower than NTFS · a **Deny** entry of
  which group (inherited from which folder) · no permission entry at all · the folder **blocks inheritance**. The table lists every entry
  that applies to the user (layer, allow / deny, rights, account / group, inherited from) and the user's groups.
- Quick fix: **Grant Read… / Grant Modify…** (adds exactly one entry, logged in `perm-fix-log.csv`) or **Grant temporarily…** (PRO).
  Prefer granting a department **group** instead of individuals.
- Linux / NAS: uses the uid + groups (`id` command) against POSIX ACLs / owner – group – others. Free.

### Temporary access {#tempaccess}

![Temporary access](tempaccess)

Grant access **with an expiry date** (e.g. a 7-day audit, a 2-week stand-in): folder, account, **Read / Modify**, duration (1 – 90 days),
reason → **Grant temporary access**.

- When it expires tFolderAudit **revokes exactly the entry it added** (other permissions untouched): the *Revoke temporary access* schedule
  runs every hour (created automatically in Settings › Schedules & tasks); opening the tab also revokes overdue entries. Email reminder
  1 day before (if email is set up).
- List: folder, account, access, from – expires, time left, state, granted by, reason; **Revoke now…**, **Extend 7 days**,
  *Show revoked entries too*. Every grant / revoke is logged. PRO.

### Denied during scan {#denied}

Folders / files whose access was denied (*Access denied*) or that failed during the scan (broken path, locked) with the reason.
Many *Access denied* rows → scan again with **Run as administrator**, or use **Access check** to see where the account is blocked.

### Access review {#review}

![Access review](review)

Periodic user access review (ISO/IEC 27001 A.5.18): the owner of each data group confirms who keeps access and who must be
revoked – best done every quarter.

1. **New review campaign**: reads the folder permissions of every **data group** (no groups → pick the shared data folder, each
   subfolder is a group) – one row per account / group: highest access, granted directly or inherited, Deny. **Unknown** or
   **disabled** accounts are pre-marked REVOKE.
2. **Send to owners…** (PRO): each group goes to the group's recipients (Settings › Email & alerts › Recipients by data group)
   with a CSV file – the owner fills the *Decision* column with **KEEP** (GIỮ) or **REVOKE** (THU HỒI) and sends it back.
3. **Import filled files…** (several at once) – or right-click rows › KEEP / REVOKE inside the app.
4. **Revoke the REVOKE rows…** (PRO): **backs up the folder permissions** first, then removes the account's explicit entries.
   **Inherited** access is not removed here – it is flagged to be revoked on the parent folder (where it was granted).
5. **Minutes…**: HTML minutes (print / save PDF) – per group, decision, who decided, when, result, signature lines.

**Review schedule…** (PRO): starts a new campaign and mails the owners every 3 / 6 / 12 months. Command line: `--access-review`,
`--access-review-import`, `--access-review-apply`, `--access-review-minutes`.

### Back up & repair permissions {#permfix}

![Back up & repair permissions](permfix)

Three sub-tabs – for when folder permissions were changed by mistake, before moving data to a new server, or on "Access denied".

- **Permission backup**: saves owner + permission list (ACL) of the whole folder tree (optionally files too, plus SACL – needs admin
  rights) into 2 files: `.tfaacl` (tFolderAudit reads, compares, restores it) and `.icacls` – restorable with the built-in Windows command
  on a machine without tFolderAudit: `icacls "<parent of the root>" /restore "<file>.icacls"`. Linux: POSIX ACLs via `getfacl`
  (restore with `setfacl --restore`). The **recent backups** list – double-click to restore. **Schedule…** (PRO): a daily *Permission
  backup* job that keeps several copies.
- **Restore permissions**: choose a backup, **Compare with current** (which items differ: current ↔ in the backup), then **Restore
  permissions…** – only differing items are written, parents before children. *Restore into* another folder after moving the data to
  another drive / machine; optionally restore the owner too.
- **Repair permissions** (Windows / NTFS): **Enable inheritance** (folder blocking inheritance) · **Reset permissions of all children to
  the parent** (like `icacls /reset /t` – PRO) · **Remove unknown accounts** (permissions of deleted accounts, shown as `S-1-5-21-…`) ·
  **Take ownership** (owner → Administrators + Full control for Administrators, like `takeown` + `icacls /grant`). **Dry run** lists what
  would change; **Repair permissions…** always **backs up** the current permissions first (`perm-backups` in the config folder) – **Undo
  last repair** restores that backup. Every change is logged to `perm-fix-log.csv`. Whole-tree changes are refused on system folders
  (Windows, Program Files, ProgramData) and drive roots.
- Free: backup, restore, repairing a single folder. PRO: **Include subfolders**, reset, scheduled permission backups, MCP `perm_fix`.

## Security {#sec}

Two sub-tabs: **Security findings** (read-only) and **Ransomware canaries**.

![Security tab](security)

**Security findings** – a quick check runs from the scan result (no extra disk reads); **Deep check** reads more (in the background, some items need
administrator rights). Select a group / row for its meaning and recommendation. Findings are hints to investigate – false positives are possible.

- **Ransomware** signs: extensions of known families, ransom-note files, many documents with the same odd extension added,
  many files modified within one hour.
- **EFS encryption** (high if there is no recovery agent), **CLSID-disguised folders**, **alternate data streams (ADS)**,
  **owners** that are deleted accounts, **hidden** files / folders, over-long paths, invalid names, links, compressed / sparse / cloud files.
- **Access auditing (SACL)** (deep check, needs administrator): audit entries of the folders, compared with the computer's
  *Audit File System* policy.
- Export HTML / CSV.

### Ransomware canaries {#canary}

![Ransomware canaries](canary)

Detect ransomware **as soon as it starts encrypting**, before it reaches all data: place **canary files** (honeyfiles) in important
shared folders – 2 files per folder, named to sort **first** and **last** (ransomware usually encrypts in name order). Real users never
need them; a canary that is **modified, deleted or renamed** (odd extension added) raises the alarm.

- **Place canaries** / **Remove** / **Re-arm** (after the incident is handled) / **Check now**. While the app is open it checks every
  15 seconds and shows an alarm window + log (even on other tabs) – free.
- **Urgent email** (PRO): to the normal recipients + the *urgent alert* recipients (Settings › Email & alerts).
- **Disconnect the suspect's SMB sessions** (PRO, Windows, administrator on the server): the user holding the canary / most files
  open for writing on the server loses all share connections – stopping the encryption from spreading. **Disconnect suspect** does it by hand.
- **Watch continuously (app closed)…** (PRO): a background schedule every hour, each run watches for 59 minutes (checks every 30 seconds).
- When the alarm fires: unplug the suspect computer, pause the shares, check **Shadow Copies** / backups (Drives › Overview).
- Command line: `--canary-place`, `--canary-check` (exit code 3 = tripped), `--canary-watch <minutes>`, `--canary-list`,
  `--canary-rearm`, `--canary-remove`. AI assistant tool: `ransomware_canaries`.

## Drives {#vol}

Four sub-tabs: **Drive overview** · **Recent growth** · **Disk health** · **Recycle Bin**.

![Drives tab](volume)

**Drive overview** (Windows): the drive / server holding the selected folder (for `\\server\share` the server is queried – needs
administrator rights). Click **Check**.

- **BitLocker**: status, algorithm, protectors – warns about unencrypted data drives or missing recovery passwords.
- **Shadow Copy / VSS**: number of copies, oldest / newest. NTFS and FSRM **quotas**.
- Top: **Needs attention** (severity, area, finding, recommendation – shares included); below: the drive table.

## Shared folders {#shares}

![Shared folders](shares)

Like Windows *Computer Management › Shared Folders*, sharing the same **Check** as Drives › Overview:

- **Shares & effective access**: SMB shares; network access = the stricter of share and NTFS permissions at the share root.
- **SMB sessions**: computer, user, open files, connected / idle time.
- **Open files** (listing only): files open over the network by folder, who opened them, mode, locks.
- **File locks**: apps / services holding files on this computer.

### Recent growth {#growth}

![Recent growth](growth)

"Who just filled the drive?" – choose a drive / folder / `\\server\share` and a period (**last hour / 24 hours / 7 days**) → **Show**:
**new or grown** files grouped by **owner** (usually the creator) and by **folder**, plus the largest files – no full rescan.

- Windows + NTFS drive + administrator: reads the **USN change journal** – seconds. Network shares, no admin rights, Linux / NAS: walks
  folders by modified time (slower). The USN journal only keeps recent changes (limited by its size).
- Right-click a folder in the tree › *Recent growth…*. Double-click a file = show in Explorer.
- PRO: **Scheduled alert…** (daily, email when one person adds more than N GB), **Export HTML…**. Viewing is free.

### Disk health {#disk}

![Disk health](disk)

The **Disk health** sub-tab reads S.M.A.R.T. of every physical disk (HDD, SATA SSD, NVMe, USB disks if the enclosure supports it) –
**read-only**, no self-test, nothing is written to the disk. Windows needs **administrator rights**; Linux / NAS needs `smartctl`
(smartmontools package) and root.

- Top table: **Health** (Good · Needs attention · Danger), volumes (C: D:), model, type, size, **life left**, temperature, power-on time,
  **data written / warranty write limit (TBW)**, a **plain-language verdict** (e.g. "No errors yet but heavily used – plan to replace it
  within the next 6–12 months").
- Below: findings of the selected disk (reallocated / pending sectors, uncorrectable errors, NVMe critical warnings, overheating,
  unexpected power losses, SATA cable errors…) and the S.M.A.R.T. **attribute table** (ID, Current, Worst, Threshold, Raw, decoded
  value, meaning).
- **Warranty TBW…**: TBW comes from tFolderAudit's table of manufacturer specs (for reference); enter it yourself for unknown models.
- PRO: **trend** (TB written per month, % life lost per year), **forecast** of when the warranty limit / NAND life will be reached,
  **new errors** since the previous reading, **Export report** HTML / CSV, **Track on a schedule…** (a daily "Disk health" schedule that
  emails you when a disk needs attention / is in danger / gets new errors / nears its warranty limit). Every reading is recorded (also
  in the free edition), so the history is ready when you activate PRO.
- Disks behind a hardware RAID controller, virtual disks (VMs) or unsupported USB enclosures cannot be read – use the vendor's tool.

### Recycle Bin {#recycle}

![Recycle Bin](recycle)

The **Recycle Bin** sub-tab shows how much each drive's Recycle Bin holds (size, item count, oldest item) – Windows (`$Recycle.Bin`),
Linux (Trash) and NAS share recycle bins (`#recycle`, `@Recycle`, `.recycle`). The drive bar at the top also shows *"Recycle Bin 12.4 GB"*;
in the folder tree `$Recycle.Bin` / `#recycle` appear as "Recycle Bin (…)".

- Item list: name, original location, deletion date, size – filter *In the Recycle Bin for more than 7 / 14 / 30 / 60 / 90 days* (PRO).
- **Restore** puts items back where they were (an existing name gets "(restored N)"). **Delete permanently…** the selected items.
- **Empty Recycle Bin…** asks for confirmation (drive, owner, how many items / GB, *cannot be undone*); select a row above to empty only
  that Recycle Bin; pick an age filter to delete only old items. Every emptying / restore is logged in `recycle-log.csv` (config folder).
- PRO: **Every user** (every account on the computer – needs administrator rights; other users' item names are not listed by default
  for privacy, only counts & sizes; emptying someone else's bin needs an extra confirmation), **server / NAS** (path box – `\\fs01\Data`
  reads the server's local Recycle Bin via `\\fs01\D$`; deleting over SMB does **not** use the Recycle Bin), age filter, **Schedule…**
  (an *Empty Recycle Bin* schedule: items older than N days, weekly), alerts when a drive's Recycle Bin gets too large.
- **Clean other junk…** opens **tCleanKit** (tinsoftware's cleanup app – temp files, browser caches, Windows Update, Zalo, AI &
  developer caches; preview, quarantine, undo). In the folder tree, right-click a junk / cache folder (Temp, Cache, `node_modules`,
  `.ollama`, Zalo…) › **Clean with tCleanKit…** opens the matching tCleanKit tab. If tCleanKit is missing, tFolderAudit offers to
  download & install it.

## Tools {#tools}

Six tools – the ones that **change data / permissions** always offer a **Dry run** to see the plan first, ask again with a summary
before acting, log every operation and can be reverted with **Undo**.

### Create folders {#mk}

![Create folders in bulk](mkdir)

Builds whole folder trees from a **template** + a **list** (pasted from Excel, opened from CSV or taken from data groups).

- One folder per template line, indentation = subfolder; variables `{ten}`, `{yyyy}`, `{t:00}`…; line suffixes `[loop: t = 1..12]`,
  `[if: store = yes]`, `[sort: column]`.
- Preview: green = will be created · grey = exists · red = error. Only **creates** new folders – never touches files or permissions.
- **Undo** the last run = remove the folders it created **if they are still empty**. Save templates for reuse (3 examples included).

### Copy & move {#copy}

![Copy & move](copy)

Many sources → one destination: **Copy**, **Move** (copies everything before deleting the source) or **One-way sync (mirror)** (PRO).

- Name conflicts: skip · overwrite if source is newer · if different · always overwrite · keep both. Filter files with the Find-files syntax, skip folders.
- Keep NTFS permissions, SHA-256 verification (PRO), keep overwritten copies. On Windows robocopy is used when possible (multi-threaded).
- Save jobs; selecting several jobs = a queue; **Schedule…** (PRO) opens **Settings › Schedules & tasks** with the selected job.

### Organize by rules {#org}

![Organize files by rules](organize)

**IF – AND / OR – THEN** rule sets for one or more folders (e.g. Downloads).

- Conditions: name, extension, category, size, modified / created date, path, attributes. Actions: move / copy to a folder, rename,
  quarantine, Recycle Bin, leave as is. Destinations use patterns such as `{year} {month} {category}…`. Each file follows the first matching rule.
- Built-in presets: sort by type, photos & videos by year/month, old files → Archive, old temp files → Recycle Bin.
- Run manually (free), **Schedule…** (opens Settings › Schedules & tasks) or **Watch folders** (PRO – runs in the background from the system tray).

### Compare folders {#cmp}

![Compare folders](cmp)

Compares **A ↔ B** (read-only) by name + size + modified date; by byte content or NTFS permissions (PRO);
or verifies against a previously exported **SHA-256 manifest** (match / modified / missing / new).

- Filter by status, sort by column, export HTML / CSV.
- **Verdict** right below the info line: **COMPLETE** (green – every file of A is in B; states whether contents match byte
  for byte or only name + size + modified date) or **INCOMPLETE** (amber – how many files are only in A, different, read errors).
  Files only in B do not affect the verdict. The HTML report includes the verdict – use it as *reconciliation evidence* before
  deleting the originals.
- When comparing contents, files with **identical contents and only a different modified date** (copies that did not keep the date) count as Same.
- **Search anywhere in B** (PRO): files only in A / different are matched byte for byte against every folder of B – for when B
  was reorganized (e.g. `Photos\2024` → `Archive\Photos`). Status **In B (elsewhere)**, the *Differences* column shows the path in B.
  Always compares contents.
- **Copy missing…** opens *Copy & move* with exactly the items found only in A.
- **Delete from A files already in B…** (PRO) – free up A after saving it to B: only files **verified byte for byte** against
  the copy in B are processed (needs *Compare contents* or *Search anywhere in B*). Choose **Move to quarantine** (undoable) ·
  **Recycle Bin** (local drives only) · **Delete permanently**; the critical warning dialog needs a confirmation tick
  (permanent delete: type the file count). Right before each file, both sides are re-read and compared – files just changed,
  locked, missing from B or system files are skipped; **B is never touched**. With an INCOMPLETE verdict you are asked again
  (only verified files are processed, the rest stays). Refused when A and B are nested. Empty folders on processed paths are
  removed; log in `cmp-log\`. **Undo a quarantine run…** is on the same button.

### File server migration {#migrate}

![File server migration](migrate)

Move data to a new server / NAS in **7 steps** – select a step and click **Run selected step** (or double-click); progress is saved, so
you can continue the next day:

1. **Pre-check** (read-only, free): file count, size, free space on the target, paths over 255 characters, invalid names, links
   (junctions), unreadable folders, shares pointing into the source, files open over the network.
2. **Back up permissions** (a `.tfaacl` backup – to restore / compare permissions on the target).
3. **Copy**: Windows `robocopy /E /COPY:DATSO /DCOPY:DAT /MT:16` (as administrator also `/COPY:DATSOU /B`; keeps permissions, owner, timestamps); Linux `rsync -aAXH`. Own log.
4. **Delta sync**: run again right before cutover (outside working hours) – copies changes only.
5. **Verify**: file count, size, files missing / different size / extra on the target; target permissions vs. the backup.
6. **Cutover shares**: PowerShell `New-SmbShare` commands to recreate the shares on the target (copied) + notes on turning off old shares,
   updating DFS / drive mappings.
7. **Record**: printable HTML (steps, results, differences, signature boxes).

Steps 2 – 7 are PRO.

### Recover hidden files (USB) {#usbfix}

![Recover hidden files (USB)](usbfix)

USB stick / memory card hit by the **"shortcut virus"**: folders and files vanish, only shortcuts with the same names remain (clicking
them runs the virus).

- Choose the USB drive (removable drives are listed) or any folder → **Check** (read-only): folders / files set *Hidden + System*
  (real system folders are skipped), **fake shortcuts** (named like a hidden folder, or running `cmd`, `wscript`, `rundll32`, `powershell`,
  `.vbs`, `.js`…), `autorun.inf`, scripts at the drive root. Items to quarantine are pre-ticked.
- **Unhide hidden files**: removes the Hidden / System / Read-only attributes (like `attrib -h -s -r /s /d`). **Quarantine selected…**:
  moves fake shortcuts / `autorun.inf` / scripts into a quarantine folder (`usb-fix` in the config folder, renamed `.quarantine` – cannot
  run), **never deleted**. **Undo last fix** puts everything back.
- tFolderAudit is **not an antivirus** – after recovering, click **Open Windows Security** to scan the USB. Free.

## Export report {#export}

![Export report](export)

The **Export report** button (Ctrl+E) – a full report following the selected **report profile**: HTML, PDF (fonts embedded, no PDF printer needed), CSV.

- Live **preview** on the right, updated as you change profile / options; *Open in browser* = the HTML version.
- **Split by data group**: one report per group (or per group of groups) plus a summary, or a single file with several parts.
- **Include permissions**, **Include size by owner**, **Include SHA-256 manifest** (PRO) – slow parts, read only when exporting.
- The ▸ arrow next to the button: export the current tab as shown, folder tree diagram, **Scan schedule & email reports…** (PRO – opens
  Settings › Schedules & tasks with a new schedule for the folder being viewed).
- **File server handover document…** (arrow ▸): one printable HTML page for whoever takes over – drives (size, BitLocker, Shadow
  Copy, quotas), shares & share permissions, FSRM quotas, main folders (size, owner, explicit permissions, blocked inheritance, a
  *Responsible person* column to fill in), tFolderAudit schedules & tasks, active temporary access, estimated cost and handover notes.

## Report profile {#profiles}

![Report profiles](profiles)

Named report settings: *Detailed for IT*, *Executive summary*, *Cleanup & archiving*, *By department* + your own.

- Choose report sections, tree depth, top N, old-file threshold, full-drive warning threshold, **scope** (everything / data groups only), data groups.
- **Doc no., date…**: title, period, document number, recipient, classification, organisation, author, logo; patterns `{month}`, `{year}`…
- **Layout…**: fonts, sizes, paper, margins, accent colour – with preview. **Unbranded report** (PRO): removes tFolderAudit branding.

## Settings {#settings}

![Settings](settings)

The **Settings** tab at the end of the tab bar (gear button · Ctrl+,). Groups on the left, each page scrolls; changes apply immediately:

- **View**: tree & list, storage map, % of parent, units / decimals.
- **Scan**: folders always skipped, **scan history** (how many recent scans to keep per folder), source sets, remote connections,
  experimental features (remote sources – SFTP on Windows uses `curl\curl.exe` bundled with the portable package).
- **Email & alerts** · **Schedules & tasks** · **Report recipients** (PRO) – see below.
- **Context menu**: compact / extended tFolderAudit menu, Windows menu, and the **t F o l d e r A u d i t ▸** menu in Explorer
  (right-click a folder, drive, folder background or file – Windows 11: *Show more options*). Turn each command on / off:
  - Order (separators between groups): **Storage scan** · **Find duplicates** · **Recent growth** ─ **Who has this folder open** ─
    **Access check…** · **Permission matrix** · **Back up & repair permissions…** ─ **Copy path** · **Copy network path (UNC)** ·
    **Open command line here ▸** ─ **Attributes & dates…** · **Copy / move to…** · **Delete empty folders…** ─ **Place ransomware
    canaries…** (look first – who has it open – permissions – paths & command line – commands that change data – rarely used setup last).
  - Files only show: **Access check…** ─ **Copy path** · **Copy network path (UNC)** · **SHA-256 hash…** (paste the vendor's hash to
    compare: MATCH / NO MATCH) ─ **Attributes & dates…**.
  - **Copy network path (UNC)**: mapped Z: → `\\server\share\…`; folders inside a share of this computer → `\\computer\share\…`.
    **Attributes & dates…**: Read-only / Hidden / System / Archive, created / modified / accessed; optionally for all subfolders – only
    what you changed is applied. **Delete empty folders…**: lists them and asks; folders with desktop.ini / Thumbs.db are kept.
  - **Open command line here ▸**: Command Prompt · PowerShell (PowerShell 7 when installed) · Windows Terminal – normal or **as
    administrator** (shield icon, UAC prompt); network folders `\\server\share` work too (Command Prompt maps a temporary drive with `pushd`).
  - **One window**: commands that open a tab (scan, duplicates, permissions, who has it open…) go to the tFolderAudit window already
    open – a folder inside the scanned tree jumps to that branch without rescanning; selecting several folders and Scan = one combined
    scan (Multi-source – PRO); while scanning you are asked *Stop & scan the new folder / Open a new window / Cancel*. **Hold Shift** =
    new window; Settings has *Always open a new window*. Quick commands (copy path, SHA-256, attributes, empty folders, command line)
    always run on their own.
  - Computers with the old "Scan with tFolderAudit" item (≤ 1.0.22) switch to the new menu the next time the app opens. Command line /
    mass deployment: `tFolderAudit-cli.exe --explorer-menu on [--off 11hash,14empty]` · `--explorer-menu off`.
- **AI assistant (MCP)** (PRO): connect Claude Desktop, Claude Code, VS Code, Cursor and ask in plain words ("which folders take the
  most space?", "how much can be cleaned up?", "who can write to the Accounting folder?") – the assistant calls `tFolderAudit-cli --mcp`
  (read-only by default), log `mcp-log.csv`. The **Add to every AI assistant on this computer** button (and *Add / fix* · *Remove* per row: Claude Desktop, Claude Code,
  Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio) writes the right config file. The page also has **step-by-step instructions for Claude Desktop** (Settings › Developer › Edit
  Config; if the file already has content, add only `"mcpServers"` **inside** the outer `{ }` pair with a comma – do not paste a second
  `{ }` block), the snippet with your path (Copy button), the Claude Code command and **example questions**. Details and common errors:
  CLI guide, section *AI assistants*.
- **Linked apps**: whether tNetKit and tVideoAuto are on this machine (version, path) – buttons **Open**, **Install / reinstall…**
  (downloads the latest version from the official release page, SHA-256 checked, installs **straight into the folder you choose** – no
  extra subfolder; suggested next to tinsoftware apps you already have, e.g. `E:\SOFTWARE\tFolderAudit` → `E:\SOFTWARE\tNetKit`, otherwise
  `%LOCALAPPDATA%\tinsoftware\<app>`; a folder holding other files offers a subfolder – no admin rights), **Choose path…** (app kept
  elsewhere), **Move…** (when installed: moves its whole install folder, keeping settings and fixing shortcuts; the app fixes its Explorer
  menu and schedules on its first start there), **About**. Drives tab › *Find network shared folders with tNetKit…* opens
  tNetKit to pick shares and send them back to tFolderAudit for scanning.
  - **Browser – tKit tinsoftware extension** (bottom of the page): **CONNECT BROWSERS** registers tFolderAudit with Chrome, Edge,
    Chromium, Brave, Cốc Cốc and Firefox found on this computer (current user only, no admin rights) · **Disconnect**; the status line
    shows which browsers are connected. Install the *tKit tinsoftware* extension and click *Refresh* in it: select / right-click a
    folder path (`D:\Data\Accounting`, `\\fs01\Data`) or a `file:///…` link › **Open in tFolderAudit** (scans, then opens the page
    straight away – Folder tree by default); the popup has a **Clean up Downloads** button (opens *Largest files* of your Downloads
    folder, with *By file age* · *Duplicates* buttons). The extension only opens the app with the folder you chose – it does not read
    files, open network ports or read your browsing history; any deleting / cleaning is done in the tFolderAudit window. After
    **Move…** of the install folder the registration points to the new place automatically.
- **License & updates**: Pro status, Activate Pro, Buy a license, automatic updates, check for updates. Automatic updates work on
  Windows and Linux: the `.tar.gz` edition replaces its files in the background; the `.deb` edition asks for the administrator password
  and installs with apt. **Install folder** of tFolderAudit + **Open folder** · **Move…**: copies the whole install folder (settings,
  license, portable data) to the new location, reopens the app there and deletes the old one; Desktop / Start menu shortcuts, the Explorer
  context menu, schedules (Task Scheduler), AI assistants (MCP) and start-with-Windows are updated. Schedules running under an account with
  a password: open Schedules & jobs › Edit › Save. Installs under Program Files keep settings in `%APPDATA%` – those are not moved.

### Storage cost {#cost}

Enter the **price per TB per month** (₫, USD…) and **copies kept** (1 primary + number of backups) → tFolderAudit turns storage into
**money per year (estimate)**: in the summary bar, the *Cost/year* column of Data groups, Duplicates (*costs ≈ …*), Recent growth and the
File server handover document – for management reports. Empty = no money shown. CLI: `--cost-set <price> [--copies N] [--currency ₫]`.

### Email & alerts {#mail}

![Email & alerts](mail)

- Mail server: pick a preset (Gmail, Microsoft 365, …) or **Microsoft 365 – send via Microsoft Graph** (experimental): no SMTP
  password; click Save → the Microsoft sign-in page opens, enter the code shown (needs your organization's app Client ID).
- **Gmail / Google Workspace**: the password box takes a 16-character **App password** (myaccount.google.com › Security › turn on
  2-Step Verification › App passwords), not your Google password; Yahoo / Zoho likewise; Microsoft 365 needs *Authenticated SMTP*
  enabled or sending via Graph. The note under the password box changes with the selected service.
- Thresholds: drive almost full (% or forecast), sudden growth, data group / folder over quota, ransomware indicators.
- **Noise control**: the same alert is sent only when it is **new**, gets **worse** or is due for a **reminder** (N days); cleared
  alerts are listed as "resolved" in the next email. **URGENT** alerts also go to a separate list. Get notified when a schedule
  fails or does not run on time.

### Scheduled jobs {#jobs}

![Scheduled jobs](jobs)

Every schedule in one place: **Storage scan**, **Permission audit**, **Storage + permissions**, **SHA-256 verification**,
**Copy & move**, **Organize by rules**.

- **New schedule ▾** → choose the type; the dialog: source / task, profile, **repeat** (every few hours · daily · days of the week ·
  day N or last day of month), output folder (one date-time subfolder per run, **keep N** most recent), email (never / always /
  only on new alerts), attach or list paths only, own recipients, **send each data group its own report**, **run as** (Windows:
  run whether signed in or not – the password is passed to Windows only).
- The list shows last run, result, next run (**overdue!** when late) and email. **Run now** (in the background), **Pause** /
  **Resume**, **Modify**, **Delete**, **Report folder**. Below: the **run history** – double-click opens that run's folder.
- Windows: runs through Task Scheduler (*tFolderAudit* folder) – the app does not need to be open; a run missed because the
  computer was off starts when it is back on; no overlapping runs (schedules wait for each other). Linux / NAS: the crontab line
  is shown when saving, or use the server edition (`--serve`).
- Command line: `--list-jobs`, `--job <ID | name>` (exactly what Task Scheduler / cron calls).

### Recipients by data group {#unitmail}

![Recipients by data group](unitmail)

The second tab in **Email & alerts**. One recipient list per **data group** (department…). When a scan schedule has *Send each data group its own report* on, each
manager receives only their group's report (with the group's quota alerts); IT still gets the summary. **Send a test email to the
selected row** checks the address.

## Activate Pro {#pro}

![Activate Pro](pro)

**PRO** features have a 30-day trial; after that a key is needed – the free features keep working. Open **ⓘ › Activate Pro**.

- **Short key** `TFA-XXXX-XXXX-XXXX-XXXX`: paste it and click **Activate** (needs Internet – the tinsoftware server counts computers).
- Computers without Internet: **Copy machine ID**, then on a phone or another computer open
  **tbox.tinsoftware.net/en/activate/tfolderaudit**, enter the short key + machine ID → get a **long key** `TFA1-…` (or a **.lic**
  file) for that computer only (uses one seat, like online activation). Paste it or **Open .lic file…**. **Remove key from this computer** frees its seat before moving to another computer.
- Perpetual (use forever, updates until the update date) or annual plans.
- **tKit Suite key** `TKS-XXXX-XXXX-XXXX-XXXX` (long key `TKS1-…`): one key unlocks Pro in **every tKit app** (tFolderAudit, tNetKit,
  tCleanKit, tVideoAuto… and future apps), annual, counted **per computer** – one computer using several apps is still one seat. Activate
  it in one app and the other tKit apps on the computer pick it up (*tKit Pro already on this computer*). Offline: get the long key with
  the **"for TKS keys" machine ID** shown in Activate Pro. Settings › License & updates shows **Applies to: …**.

## Keyboard shortcuts {#keys}

| Key | Action |
|---|---|
| F1 | User guide – section for the current tab |
| F5 / Shift+F5 | Rescan the whole root / rescan only the selected branch |
| Esc | Stop scanning |
| Enter | Open |
| Del / Shift+Del | Delete to Recycle Bin / delete permanently |
| Ctrl+C | Copy path |
| Ctrl+F · F3 | Find in tree · next match |
| Alt+← / Alt+→ / Alt+↑ | Back / forward / parent folder |
| Ctrl+E | Export full report |
| Ctrl+Shift+F | Quick search by name across drives |
| Ctrl+Shift+E | Export the current tab as shown |
| Ctrl+, | Settings |
| Menu / Shift+F10 | Context menu |

## Data & privacy {#data}

- The portable edition keeps settings, profiles, scan history and logs **next to the exe** (works from a USB drive); if the exe
  folder is not writable they go to `%APPDATA%\tinsoftware\tFolderAudit`. The location is shown in **ⓘ**.
- Scanning happens entirely on this computer – no file names, paths or reports are sent anywhere. Only the update check and
  online Pro activation contact a server (details in **ⓘ › Privacy**).
