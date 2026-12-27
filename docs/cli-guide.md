# Command-line guide – tFolderAudit

The command-line edition does almost everything the GUI does: scan disk usage, export reports, audit permissions and
security, find duplicate files, send email, and run the folder tools. Use it to **run on a schedule** (Task Scheduler,
cron), on **headless servers / NAS**, or from **scripts** (PowerShell, batch, bash).

Quick list of every option: `tFolderAudit-cli.exe --help`. This guide explains the options by task, with examples.

## 1. Getting started

### Which file to run

| System | Command | Notes |
|---|---|---|
| Windows | `tFolderAudit-cli.exe` | next to `tFolderAudit.exe` in the portable package – **use this in scripts**: waits until done and returns an exit code |
| Windows | `tFolderAudit.exe --scan …` | also works, but it is a GUI program, so scripts cannot wait for it or read its exit code |
| Linux / NAS (SPK package) | `tfolderaudit` | |
| Docker | `docker run --rm … tfolderaudit <options>` | see section 15 |

On Windows, **run as administrator** when scanning company-wide drives / shares: the app enables the *Backup privilege*
to read folders that deny access – still **read-only**, permissions are never changed.

### General rules

- Paths with spaces must be in **double quotes**: `--scan "D:\My Projects"`.
- Network shares use UNC paths: `"\\fs01\Data"` (no drive mapping needed).
- **File name patterns** in `--html`, `--pdf`, `--csv`…: `{name}` scanned folder name · `{date}` date (yyyy-mm-dd) · `{time}` time ·
  `{host}` computer name. E.g. `--pdf "D:\Reports\{name}_{date}.pdf"` → `Data_2026-12-08.pdf`. Missing target folders are created.
- **Language** of reports & messages: `--lang en` · `--lang vi` (or the `TFA_LANG` environment variable).
- **Report profiles** created in the GUI (*Report profile* button) work on the command line: `--profile "<name>"`.
  List them: `--list-profiles`. Options given on the command line **override** the profile.
- Settings (profiles, source sets, email, connections…) are shared with the GUI: the portable edition (writable exe folder,
  not under Program Files) keeps them next to the exe; installed editions use `%APPDATA%\tinsoftware\tFolderAudit` (Windows),
  `~/.config/tFolderAudit` (Linux). Override with the environment variable `TFA_CONFIG=<folder>`.

### Exit codes (for scripts)

| Code | Meaning |
|---|---|
| 0 | done |
| 1 | error (unreadable folder, email failed, some files failed to copy…) |
| 2 | wrong options / missing configuration / feature locked |
| 3 | compare / manifest check: **differences found** · backup series (`--dup-mode series`): **series need attention** · `--type-real`: **renamed / disguised / mismatched files** |
| 10 | `--check-update`: a new version is available |

PowerShell: `& .\tFolderAudit-cli.exe --scan … ; if ($LASTEXITCODE -ne 0) { … }` · batch: `if errorlevel 1 …` · bash: `$?`.

## 2. Scan disk usage & export reports

Basic command: `--scan <folder>` + at least one output (`--html`, `--pdf`, `--csv`, `--tree-txt`, `--find`…).

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\Reports\{name}_{date}.pdf"
tFolderAudit-cli.exe --scan D:\ --html D:\Reports\drive-D.html --csv D:\Reports\drive-D.csv
tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Management summary" --pdf "D:\Reports\{name}_{date}.pdf"
```

| Option | Effect |
|---|---|
| `--html <file>` · `--pdf <file>` | formatted report according to the profile |
| `--csv <file>` | the whole folder tree (opens in Excel); with data groups also `<name>_units.csv` |
| `--tree-txt <file>` | text tree diagram (like `tree /A`); `--tree-files` include files · `--tree-depth <n>` · `--tree-size` · `--tree-by-size` · `--tree-unicode` |
| `--threads <n>` | scan threads (default: network drives 12, local drives 4) |
| `--exclude "<pattern;…>"` | skip folders, e.g. `"node_modules;.git;$RECYCLE.BIN"` (Synology NAS: `"#recycle;@eaDir;#snapshot"`) |
| `--compare last\|<.tfs file>\|none` | compare with a previous scan (default `last`) |
| `--no-history` | do not save this scan to history |
| `--no-trend` | omit the *Storage trend & disk-full forecast* section |
| `--owners` | add the *Usage by owner* section (reads each file's owner – slow) |
| `--with-perm` | add the *Usage & permissions* section (read-only) · `--perm-depth <n>` · `--perm-profile <name>` |
| `--manifest` | also export a SHA-256 manifest (`<name>_sha256.csv` + `<name>.sha256`) – reads every file, slow · PRO |

### Data groups (departments, projects…)

`--units` groups folders so the report is broken down by department. Paths are relative to the scanned folder, separated by `;`:

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf D:\Reports\data.pdf ^
  --units "Accounting = Accounting dept | Back office; Sales\* ; Projects\2026\*"
```

- `*` = every subfolder is a group; `= Display name`; `| Division` = combine groups into a division.
- A group inside another group: by default its size is **subtracted** from the parent (each byte counted once);
  `--units-gross` = do not subtract · `--units-net` = subtract.
- `--scope units` = report only on the data groups · `--scope all` = the whole folder.

### Splitting reports

| Option | Effect |
|---|---|
| `--split unit` | one report per data group (`{unit}` in the file name), plus a summary report |
| `--split group` | one report per division |
| `--split none` | no splitting |
| `--no-summary` | when splitting: omit the summary report |
| `--one-file` | when splitting: a single file – overview first, each group on the following pages (`--separate-files` = several files) |

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "By department" --split unit --pdf "D:\Reports\{unit}_{date}.pdf"
```

### Layout & report details

- Fonts, paper: `--font "Exo 2"` (`--font-body` / `--font-head` separately) · `--font-size 10` · `--paper A4|A3|A5|Letter` ·
  `--landscape` · `--margin 15` · `--color #2563EB`.
- Text fields: `--title`, `--subtitle`, `--doc-no "RPT-{year}-01/IT"`, `--report-date`, `--date-style 0|1|2`, `--to`,
  `--classif "Internal"`, `--org`, `--author`, `--footer`. Placeholders: `{name} {date} {day} {month} {quarter} {year} {host}`.
- `--hide-tech` hides technical details (computer, account, scan time) · `--clean` clean report (no app name / logo – PRO).

## 3. Find files by criteria

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --find "ext=pst,ost; size>=1GB" --find-csv D:\Reports\pst.csv
tFolderAudit-cli.exe --scan D:\Data --find "age>=365; path=Archive" --find-csv D:\Reports\old.csv
```

Criteria separated by `;` (all must match): `name=` `notname=` (masks `*` `?`) · `ext=` (several extensions with `,`) · `path=` ·
`size>=` `size<` (`500KB`, `1GB`) · `age>=` `age<=` (days since last modified) · `after=` `before=` (`yyyy-mm-dd`) ·
`attr=` `noattr=` (`R H S A C E O L`). Without `--find-csv` only a summary is printed.

### By type – video, images, music… and real-type detection (PRO)

```bat
rem every video + image (by extension, free)
tFolderAudit-cli.exe --scan D:\Data --type video,image --type-csv D:\Reports\video-images.csv
rem detect real type: only write files with issues (wrong / no extension, disguised, content mismatch)
tFolderAudit-cli.exe --scan "\\fs01\Data" --type-real --type-issues --type-csv D:\Reports\real-type.csv
```

`--type` = `video image audio doc sheet slide pdf ebook archive disk backup email db exe script code font design other` (several groups
separated by `,`; empty = all) · `--type-real` (PRO) reads the first 64 KB of each file · `--type-issues` writes only files with issues ·
issues found → exit code **3**. `--find` accepts `type=video,image` (by extension).

## 4. Duplicate files

**Report only** – the command line never deletes / moves files (handle them in the GUI, Find files › Duplicates tab).

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --dup-html D:\Reports\dups.html --dup-csv D:\Reports\dups.csv --dup-min 1MB
```

`--dup-min <size>` (default 500KB) · `--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other` ·
`--dup-keep oldest|newest|shortest|<preferred folder>` (suggested copy to keep) · `--no-dup-cache`.

### Modes – same name, similar names, backup series (PRO)

```bat
rem same file name in different folders (ignoring case and Vietnamese accents)
tFolderAudit-cli.exe --scan D:\Data --dup-mode name --dup-html D:\Reports\same-name.html
rem similar names: "Report Q3 (1).docx", "report_q3 - Copy.docx", "Report Q3 final.docx"…
tFolderAudit-cli.exe --scan D:\Data --dup-mode similar --dup-sim 80 --dup-csv D:\Reports\similar.csv
rem backup series: keep a GFS set per series, report copies outside the policy + backup health
tFolderAudit-cli.exe --scan E:\Backup --dup-mode series --dup-policy 7d,4w,12m,2y --dup-html D:\Reports\backups.html --mail alert
```

| `--dup-mode` | Finds | Reads content |
|---|---|---|
| `content` (default) | byte-identical files | yes (xxHash64) |
| `name` | same file name in **different folders**; flags same / different size | no |
| `similar` | similar names after removing accents, case, separators, copy suffixes (`Copy`, `(1)`, `final`, `_v2`…) – same extension | no |
| `series` | same base name, different **timestamp** (`2026-12-01`, `20261201`, `01-12-2026_2300`…) or **version number** (`_v2`, `(3)`, `.001`, `.bak`) | no |

- `--dup-sim <50–100>` (default 85) – name similarity for `similar`.
- `--dup-policy` – retention policy for `series`: `keep:N` (N newest) · `age:<days>,<minimum>` · GFS `7d,4w,12m,2y`
  (newest copy per day / week / month / year). Copies **outside the policy** can be cleaned up; the space they use is reported.
- **Backup health** (`series`): newest copy too old for the usual interval (the backup job may have stopped), missing backups,
  unusually small copies (< 50% of usual – may be corrupt) → exit code **3**; with `--mail` a *Backup health* alert is sent.
- `--dup-across-dirs` – merge same-named series across folders (default: one series per folder).
- `--dup-sort waste|name|size|date|count|path` – group order in reports.
- Name-based modes have no minimum size by default (`--dup-min` still applies if given). Groups marked *Not a duplicate* in the
  GUI (`dup-ignore.txt`) are skipped on the command line too.
- Scheduled runs: **Settings › Schedules & tasks › New schedule › Check backup series**.

## 5. Security & compliance (read-only)

```bat
tFolderAudit-cli.exe --scan "\\fs01\Data" --sec-html D:\Reports\security.html --sec-csv D:\Reports\security.csv
tFolderAudit-cli.exe --scan D:\Data --sec-html D:\Reports\security.html --sec-deep
tFolderAudit-cli.exe --scan "\\fs01\Data" --open-csv D:\Reports\open-files.csv
```

Checks: ransomware indicators, EFS-encrypted files, CLSID folders, hidden files, over-long paths, invalid names; volumes
(BitLocker, Shadow Copies, quotas) and SMB shares. `--sec-deep` also reads alternate data streams (ADS), EFS users,
`desktop.ini`, owners – slower. `--no-volume` skips the volume & share part. `--open-csv` lists open files (who has them,
read / write) – it **never** closes files.

### Disk health (S.M.A.R.T.)

```bat
tFolderAudit-cli.exe --disk-health
tFolderAudit-cli.exe --disk-health --json
tFolderAudit-cli.exe --disk-health --html D:\Reports\disks.html --csv D:\Reports\disks.csv --mail alert
```

Reads S.M.A.R.T. of every physical disk (HDD, SATA SSD, NVMe, USB disks via SAT bridges) – **read-only**, no self-test. Windows: run as
administrator. Linux / NAS / Docker: needs `smartctl` (smartmontools) and root (Docker: `--privileged` or `--device /dev/sda`).
Prints **Good / Needs attention / Danger**, life left, temperature, power-on hours, data written / TBW, the findings and a
**plain-language verdict**. `--json` for scripts / monitoring. Exit codes: `0` all disks good · `3` a disk needs attention / is in danger ·
`1` no disk could be read. PRO: `--html` / `--csv` reports, trend & forecast (history in `<config folder>/disk-health/`), `--alerts` /
`--mail [always|alert]` alerts (danger = URGENT, needs attention, new errors, ≥ 90 % of the warranty limit written or forecast within
90 days). Your own warranty limit: `disk-health.ini`, section `[tbw]`, `serial=TB`. Scheduled: **Schedules › New › Disk health**.

### Recycle Bin

```bat
tFolderAudit-cli.exe --recycle-bin
tFolderAudit-cli.exe --recycle-bin --all-users --json
tFolderAudit-cli.exe --empty-recycle-bin --older-than 30
tFolderAudit-cli.exe --empty-recycle-bin --older-than 30 --all-users --yes --mail alert
tFolderAudit-cli.exe --recycle-bin --path "\\fs01\Data" --alerts --max-gb 50 --max-pct 10
```

`--recycle-bin` prints size, item count and oldest item of each drive's Recycle Bin (`--json` for scripts). `--empty-recycle-bin`
**deletes permanently** – without `--yes` it is only a dry run (prints what would be deleted); `--drive D:` for one drive only. PRO:
`--all-users` (every account – run as administrator), `--others` (list other users' item names), `--path` (server `\\srv\share` → the
server's local Recycle Bin via `\\srv\X$`; NAS `#recycle` / `@Recycle` / `.recycle`), `--older-than <days>`, `--alerts` (exit code 3
when a drive's Recycle Bin is ≥ `--max-gb` or ≥ `--max-pct` % of the drive), `--mail`. Every emptying is logged in `recycle-log.csv`.
Scheduled: **Schedules › Empty Recycle Bin**.

### Quick search by name

```bat
tFolderAudit-cli.exe --quick-find "contract ext:pdf"
tFolderAudit-cli.exe --quick-find "*.bak size:>1gb" --drive D: --limit 500 --json
tFolderAudit-cli.exe --quick-find "path:Accounting folder: 2026"
```

Finds files / folders by name on whole drives without a scan. Windows + NTFS + run as administrator: reads the MFT via the USN journal
(seconds for a million files); otherwise walks the folders. Default: all fixed drives; `--drive` for one drive or folder. Syntax: words
(all must match, case- and accent-insensitive) · `"exact phrase"` · `*.bak` · `ext:pdf,docx` · `path:<text>` · `folder:` / `file:` ·
`size:>1gb` / `size:<10kb` · `modified:>2026-01-01` · `!word` (exclude). Exit code `0` results found · `1` none.

### Recover hidden files (USB shortcut virus)

```bat
tFolderAudit-cli.exe --usb-check E:\
tFolderAudit-cli.exe --usb-fix E:\ --quarantine
tFolderAudit-cli.exe --usb-fix E:\ --quarantine --yes
tFolderAudit-cli.exe --usb-undo "%APPDATA%\tFolderAudit\usb-fix\unhide-20261215-101500.csv"
```

`--usb-check` (read-only, `--json`): folders / files set Hidden + System, fake shortcuts (named like a hidden folder or running cmd /
wscript / rundll32 / powershell / scripts), `autorun.inf`, scripts at the drive root – exit code `3` when found. `--usb-fix` removes the
Hidden / System / Read-only attributes, `--quarantine` also moves fake shortcuts / autorun / scripts into the quarantine folder (never
deleted); without `--yes` it is only a dry run. Each fix prints a log file – `--usb-undo <log>` reverts it. Not an antivirus: scan the
drive with Windows Security afterwards.

### Back up, restore & repair permissions

```bat
tFolderAudit-cli.exe --perm-backup "D:\Data" --out "E:\Backup\data-acl.tfaacl"
tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl"
tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl" --root "F:\Data" --owner --yes
tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op inherit
tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op orphans --tree --yes
```

`--perm-backup` saves owner + permissions (ACL) of the whole tree (`--files` files too, `--sacl` auditing – admin) into `.tfaacl` plus an
`.icacls` file that the built-in `icacls "<parent>" /restore <file>.icacls` can restore without tFolderAudit (Linux: POSIX ACL via
`getfacl` / `setfacl`). `--perm-restore` lists the items that differ from the backup (exit code `3`); `--yes` restores only those
(`--root` into another folder, `--owner` owners too). `--perm-fix --op inherit | reset | orphans | takeown` (Windows): re-enable
inheritance · reset children to inherit only (like `icacls /reset /t`) · remove unknown accounts · take ownership for Administrators;
without `--yes` it is a dry run; with `--yes` the current permissions are **backed up first** (undo command printed). PRO: `--tree`,
`--op reset`. Scheduled: **Schedules › Permission backup** (PRO). Every change is logged in `perm-fix-log.csv`.

### Access check & temporary access

```bat
tFolderAudit-cli.exe --access-check "\\fs01\Data\Accounting" --user CONGTY\lan.nguyen
tFolderAudit-cli.exe --grant "\\fs01\Data\Audit 2026" --user CONGTY\auditor --level read --days 7 --reason "2026 audit" --yes
tFolderAudit-cli.exe --temp-access-list
tFolderAudit-cli.exe --temp-access-revoke 261215101530123
```

`--access-check` prints the effective access (share + NTFS + all groups + Deny + inheritance), what blocks it and the matching entries
(`--json`; exit code `3` = no access). `--grant … --level read|modify` adds one permission entry (logged); without `--yes` it is a dry run;
with `--days N` it becomes **temporary access** (PRO) – revoked automatically by the *Revoke temporary access* schedule
(`--temp-access-due`, every hour), email reminder one day before.

### Access review

```bat
tFolderAudit-cli.exe --access-review "\\fs01\Data" --days 14 --send
tFolderAudit-cli.exe --access-review-list
tFolderAudit-cli.exe --access-review-import RaSoatQuyen_KeToan.csv
tFolderAudit-cli.exe --access-review-apply --yes
tFolderAudit-cli.exe --access-review-minutes --out minutes.html
```

`--access-review <folder>` starts a campaign: each subfolder (or `--units "A;B\*"`) is a group; lists the accounts / groups with access.
`--send` (PRO) mails each group to its recipients with a CSV to fill **KEEP (GIỮ) / REVOKE (THU HỒI)**; `--if-due 3` only starts a new
campaign when the latest is older than 3 months (used by the *Access review* schedule). `--access-review-apply` (PRO) revokes the REVOKE
rows – backing up permissions first; without `--yes` it is a dry run (exit code 2). `--access-review-minutes` writes HTML minutes. No
campaign id = the latest one.

### Ransomware canaries

```bat
tFolderAudit-cli.exe --canary-place "\\fs01\Data\Accounting"
tFolderAudit-cli.exe --canary-check
tFolderAudit-cli.exe --canary-watch 59
tFolderAudit-cli.exe --canary-list --json
tFolderAudit-cli.exe --canary-rearm
```

`--canary-place` places 2 canary files (sorting first / last); `--canary-check` checks once – exit code `3` = a canary was modified /
deleted / renamed (logged to `canary-log.csv`); `--canary-watch <minutes>` (PRO) watches continuously, checks every 30 seconds, sends
the urgent email and (if enabled) disconnects the suspect's SMB sessions – the *Ransomware canaries* schedule runs it hourly.
`--canary-rearm` re-arms after an incident; `--canary-remove <folder|all>`.

### Recent growth (who filled the drive?)

```bat
tFolderAudit-cli.exe --recent-growth D:\ --hours 24
tFolderAudit-cli.exe --recent-growth "\\fs01\Data" --hours 168 --alert-gb 100 --html growth.html --mail alert
```

New / grown files in the last N hours grouped by owner and folder + largest files. Windows NTFS + admin: USN journal (seconds); otherwise
walks by modified time. `--alert-gb N`: exit code `3` when one owner added ≥ N GB. PRO: `--html`, `--mail`, scheduled job *Recent growth*.

### File server handover document, migration, storage cost

```bat
tFolderAudit-cli.exe --handover D:\Data --html handover.html
tFolderAudit-cli.exe --migrate-check --src D:\Data --dst "\\new-fs\E$\Data"
tFolderAudit-cli.exe --migrate-verify --src D:\Data --dst "\\new-fs\E$\Data"
tFolderAudit-cli.exe --cost-set 250000 --copies 3 --currency ₫
```

`--handover` writes the file server handover document (drives, shares & share permissions, quotas, main folders, schedules, temporary access,
handover notes). `--migrate-check` / `--migrate-verify` run the pre-check / verify steps of the migration assistant (exit code `3` =
blockers / differences). `--cost-set` stores the price per TB per month used for the estimated cost in reports (0 = off).

## 6. Permission matrix (read-only)

```bat
tFolderAudit-cli.exe --perm "\\fs01\Data" --depth 3 --html D:\Reports\permissions.html --xlsx D:\Reports\permissions.xlsx
tFolderAudit-cli.exe --perm "\\fs01\Data" --perm-profile "Quarterly review" --html "D:\Reports\permissions_{date}.html"
```

| Option | Effect |
|---|---|
| `--depth <n>` | number of levels (root = 1, default 3) · `--depth-at "Accounting=4;Projects\2026=5"` per-branch depth |
| `--skip-dirs` · `--skip-users` | exclude folders (whole branch) / accounts from the audit |
| `--hide-dirs` · `--hide-users` | hide from the table (still audited) · `--hide-cols name;dept;note` |
| `--usermap <file.csv>` | `account;full name;department` – display names |
| `--codes icacls\|custom\|"R1=R/RX:Read only;RW=M/F:Read write"` | permission codes in the table |
| `--show-admins` | also show SYSTEM, Administrators, CREATOR OWNER… |
| `--no-ldap` | do not query Active Directory |
| `--with-size` | show the size under each folder name |
| `--user-sort account\|name` · `--folder-sort az\|za` | sorting |
| `--omit legend;includes;groups;changes;risks;details;data` | omit report parts |
| `--compare last\|<.tps file>\|none` · `--no-history` | compare with the previous audit |

## 7. Multi-source scan (PRO)

Combines several drives / folders / shares into **one tree** – one branch per source. By default exports a summary report
plus one report per source.

```bat
rem a source set saved in the GUI (Sources ▾ › Source sets…)
tFolderAudit-cli.exe --sources "File servers" --pdf "D:\Reports\{unit}_{date}.pdf"

rem or list the sources directly, separated by |
tFolderAudit-cli.exe --scan "\\fs01\Data|\\fs02\Projects|E:\Archive" --set-name "File servers" --html D:\Reports\all.html
```

`--split none` = summary report only. Sources that cannot be opened are skipped with a warning; the rest are still scanned.
Trends & scan comparison use the set name (`--set-name`).

**Importing a source list** (e.g. tNetKit › *Export shares for tFolderAudit*, or typed by hand): one path per line, or a CSV
whose first column is used (`;` `,` tab); header lines, `#` lines and duplicates are skipped. Saving a set needs no PRO –
scanning several sources does.

```bat
tFolderAudit-cli.exe --import-sources D:\shares.csv --name "LAN shares"
tFolderAudit-cli.exe --list-sources
tFolderAudit-cli.exe --sources "LAN shares" --html D:\Reports\shares.html --with-perm
```

The GUI opens them directly: `tFolderAudit.exe --source-file D:\shares.csv --name "LAN shares"` (save then scan) or
`tFolderAudit.exe --source-set "LAN shares"`; add `--page perm|files|tree|types|ages|units|dup|security|volume` to open that
tab when the scan ends (e.g. `tFolderAudit.exe "\\NAS01\Public" --page files`).

## 8. Email & threshold alerts (PRO)

Configure the SMTP server, recipients and thresholds once in the GUI: **Settings › Email & alerts** (server edition: the Settings page).

```bat
rem test the email settings
tFolderAudit-cli.exe --mail-test --mail-to it@company.com

rem scan and always send the report (PDF attached)
tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\Reports\{name}_{date}.pdf" --mail always

rem send only when there is an alert (disk almost full, sudden growth, quota exceeded, ransomware)
tFolderAudit-cli.exe --sources "File servers" --pdf "D:\Reports\{unit}_{date}.pdf" --mail alert --mail-to "it@company.com;boss@company.com"

rem only check the thresholds and print the result
tFolderAudit-cli.exe --scan "\\fs01\Data" --alerts
```

`--mail always|alert|never` · `--mail-to "<address;…>"` overrides the saved recipients. Alerts appear at the top of the
email, followed by a summary of changes since the previous scan (top 5 growing folders); reports are attached (above the size
limit only the path is included). Ransomware indicators are flagged **URGENT** in the subject and also sent to the *Also send
URGENT alerts to* list.

- **No repeated alerts**: `--mail alert` only sends when an alert is **new**, **worse** or due for a **reminder** (Settings › Email
  & alerts › Noise control); cleared alerts are listed as "resolved". The key is per scanned folder – override with
  `--mail-scope <key>`.
- `--mail-attach link` lists report paths instead of attaching · `--mail-attach none` does not mention files.
- `--mail-units`: split the report by data group and send each group to its own recipients (Settings › Report recipients);
  the general recipients still get the summary.
- Permission audits (`--perm`) and SHA-256 verification (`--verify`) also accept `--alerts` / `--mail`: high / medium risks,
  permissions changed since last time · files modified / missing / new compared with the catalog.

Environment variables override the settings (handy for Docker): `TFA_SMTP_HOST`, `TFA_SMTP_PORT`,
`TFA_SMTP_SECURITY` (0 none · 1 STARTTLS · 2 SSL), `TFA_SMTP_USER`, `TFA_SMTP_PASSWORD`, `TFA_SMTP_FROM`, `TFA_SMTP_TO`.

**Send via Microsoft 365 (Microsoft Graph – EXPERIMENTAL, needs `--experimental`):** no SMTP server / password – sign in
once with a device code (`Mail.Send` permission); mail is sent from that account's mailbox. Requires the Client ID of an
app registered in Microsoft Entra ID (delegated `Mail.Send`, *Allow public client flows* on). Graph messages are limited
to 4 MB, so attachments are capped at 2 MB.

```bat
tFolderAudit-cli.exe --experimental --mail-login --client-id <Client ID> --tenant company.onmicrosoft.com
tFolderAudit-cli.exe --experimental --mail-test --mail-to it@company.com
rem back to SMTP
tFolderAudit-cli.exe --mail-via smtp
```

## 9. Remote sources – FTP / SFTP / OneDrive / SharePoint (EXPERIMENTAL)

**Locked** by default. Enable for one run with `--experimental`, or permanently in **Settings › Experimental features**
(or the environment variable `TFA_EXPERIMENTAL=1`). Only folder & file listings are read (name, size, modified date) –
file contents are never downloaded and nothing is changed on the server. OneDrive / SharePoint are PRO.

```bat
rem create a connection (password via an environment variable so it does not appear on the command line)
set TFA_REMOTE_PASSWORD=secret
tFolderAudit-cli.exe --remote-save NAS01 --kind ftps --host nas01.company.local --user report --root /data --insecure
set TFA_REMOTE_PASSWORD=

tFolderAudit-cli.exe --remote-list
tFolderAudit-cli.exe --experimental --remote-test NAS01
tFolderAudit-cli.exe --experimental --scan "ftp://NAS01/Accounting" --html D:\Reports\nas01.html
tFolderAudit-cli.exe --experimental --scan "sftp://report@10.0.0.5/srv/data" --csv D:\Reports\srv.csv
```

- Path: `<kind>://<connection name or host>/<folder>` – kinds: `ftp`, `ftps`, `sftp`, `onedrive`, `sharepoint`.
  A host given directly (no saved connection) has no password: anonymous FTP, SFTP uses this computer's SSH keys.
- `--remote-save <name> --kind …` creates / edits: `--host`, `--port`, `--user`, `--password` (prefer `TFA_REMOTE_PASSWORD`),
  `--root`, `--insecure` (FTPS self-signed certificate), `--hostkey <SHA256>` (SFTP), `--site`, `--library`, `--tenant`,
  `--client-id` (OneDrive / SharePoint). Delete: `--remote-delete <name>`.
- OneDrive / SharePoint sign in with a **device code** in the GUI (*Sign in to Microsoft…* button in the connection dialog);
  requires the Client ID of an app registered in Microsoft Entra ID (a shared tinsoftware app will come later).
- SFTP on Windows uses `curl\curl.exe` bundled in the portable package (libssh2 SSH library) – extract the whole `curl`
  folder next to `tFolderAudit.exe`. Set the server key fingerprint `--hostkey SHA256:…` (get it with
  `ssh-keyscan <host> | ssh-keygen -lf -` on a trusted machine); left blank, the server key is not verified.
- Works in source sets: `--scan "\\fs01\Data|ftp://NAS01/data" --set-name "Everything" --experimental`.

## 10. Tools that change data – always do a dry run first

The commands below **change data**. Always run them with `--dry-run` first (plans only; add `--plan-csv <file>` to see
the list) before running for real. Every real run writes a **CSV log** and can be undone.

### Bulk folder creation

```bat
tFolderAudit-cli.exe --mkdirs "Departments" --root "\\fs01\Data" --data D:\departments.csv --dry-run
tFolderAudit-cli.exe --mkdirs "Departments" --root "\\fs01\Data" --data D:\departments.csv
```

Only creates new folders – never deletes, renames or touches files / permissions. `--no-accent` strips diacritics · `--no-header`.

### Bulk copy & move

```bat
tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --dry-run --plan-csv D:\plan.csv
tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --acl --verify
tFolderAudit-cli.exe --copy "D:\Scan" --dest "\\fs01\Data\Scan" --move --filter "ext=pdf; age>=1"
tFolderAudit-cli.exe --copy-job "Nightly backup"
tFolderAudit-cli.exe --undo-copy "<.csv log printed on the Log: line>"
```

`--move` move · `--mirror` one-way sync (PRO – extra files at the target are moved away only with `--confirm-extras`;
`--extras quarantine|recycle|keep`) · `--conflict skip|newer|diff|always|rename` · `--filter "<criteria as in --find>"` ·
`--exclude` · `--acl` keep NTFS permissions · `--verify` SHA-256 verification (PRO) · `--no-backup` · `--subdir` ·
`--engine auto|builtin|robocopy`.

### Organize files by rules

```bat
tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype --dry-run
tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype
tFolderAudit-cli.exe --organize "Tidy scan folder" --plan-csv D:\plan.csv --dry-run
tFolderAudit-cli.exe --undo-organize "<.csv log printed on the Log: line>"
```

Built-in presets: `bytype` (by type) · `photos` (photos & videos by year/month) · `archive` (old files → Archive) ·
`cleanup` (old temp files → Recycle Bin); `--recurse` includes subfolders. `--organize-watch <rule set>` watches a folder and
organizes new files automatically (PRO, runs until Ctrl+C).

### Compare folders (read-only)

```bat
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --cmp-html D:\Reports\compare.html
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --content --cmp-csv D:\Reports\diff.csv
tFolderAudit-cli.exe --verify "E:\Archive\manifest_sha256.csv"
```

`--content` compare contents (PRO) · `--acl` compare NTFS permissions (PRO) · `--list-same` · `--against <.csv/.sha256 manifest>` =
check against a manifest · `--verify <manifest> [--root <folder>] [--quick]` (PRO). Exit code **3** = differences found.
Always prints a **verdict** `COMPLETE` / `INCOMPLETE` (is A fully saved in B). `--anywhere` (PRO): find content matches anywhere in B.

**Delete from A files already in B** (PRO – only files verified byte for byte, both sides re-read right before deleting, B is never touched):

```bat
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Archive\Data" --anywhere --delete-verified --dry-run
tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Archive\Data" --anywhere --delete-verified quarantine --yes
tFolderAudit-cli.exe --undo-quarantine "D:\tFolderAudit-CachLy\20261227-090000"
```

`--delete-verified quarantine|recycle|delete` (default `quarantine`) · runs only with a **COMPLETE** verdict – add `--partial` to
process just the verified files · `--dry-run` preview · `--yes` run for real · `--quarantine-dir <folder>` · refused when A and B
are nested. `--undo-quarantine <log | quarantine folder>` moves files back (also for duplicate quarantine). Exit code **3** = files skipped.

## 11. Scheduling

### Schedules & tasks (recommended)

Create schedules in the GUI: **Settings › Schedules & tasks › New schedule** – storage scan, permission audit, storage +
permissions, SHA-256 verification, copy, organize. Schedules are stored in `jobs.ini` (config folder); Task Scheduler only calls:

```bat
tFolderAudit-cli.exe --list-jobs
tFolderAudit-cli.exe --job <schedule ID | name>
```

Each run: folder `<output folder>\<yyyy-mm-dd_hhnnss>\` (reports + `run.log`), history `job-log\<ID>.csv`, the N most recent runs
kept; no overlapping runs (another running schedule is waited for up to 90 minutes); failed schedules / schedules that did not run
on time → email (Settings › Email & alerts). The Windows task is created from XML: **runs when missed** (computer was off), no
overlapping instances, 12-hour limit; choose *Another account* to run whether signed in or not (the password is passed to
Windows only, never saved).

### Windows – Task Scheduler (by hand)

To create a task yourself with `schtasks` (from an elevated command prompt):

```bat
schtasks /Create /TN "tFolderAudit\Scan Data" /SC WEEKLY /D MON /ST 07:00 /RL HIGHEST /F ^
  /TR "\"C:\Tools\tFolderAudit\tFolderAudit-cli.exe\" --scan \"\\fs01\Data\" --pdf \"D:\Reports\{name}_{date}.pdf\" --mail alert"
```

The account running the task must be able to read the network shares (usually a service account, with *Run whether user
is logged on or not*).

### Linux / NAS – cron

```bash
# every Monday at 7:00
0 7 * * 1 /usr/local/bin/tfolderaudit --scan /volume1/data --pdf "/volume1/reports/{name}_{date}.pdf" --mail alert
```

### Server edition with a web interface (NAS / Docker / Windows Server)

```bat
tFolderAudit-cli.exe --serve --port 8080 --data "D:\Shares" --reports "E:\Reports"
```

Schedule jobs, pick folders and configure email in the browser. Environment variables: `TFA_PORT`, `TFA_DATA` (several areas
separated by `;`), `TFA_REPORTS`, `TFA_CONFIG`, `TFA_PASSWORD` (initial admin password). Details: `docs/gd6-nas.md`.

## 12. Activating Pro

**PRO** features (email & alerts, multi-source scan, SHA-256 manifest, OneDrive / SharePoint, scheduled / mirror /
verified copy, folder watching, compare by content / permissions / anywhere in B, delete from A files already in B) come with a **30-day trial** from the first run. After
that an activation key is required; the free features keep working. When a PRO feature is locked the command returns exit code **2**.

```bat
rem status + machine ID (exit code 0 = Pro available, 2 = locked)
tFolderAudit-cli.exe --license

rem activate online with a short key (needs Internet – the server counts computers)
tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR

rem computer without Internet: show the machine ID, get a long key for this computer at
rem tbox.tinsoftware.net/en/activate/tfolderaudit (from a phone / another computer – short key + machine ID), then activate
tFolderAudit-cli.exe --machine-id
tFolderAudit-cli.exe --activate "D:\tFolderAudit.lic"

rem remove the key from this computer (online key: frees 1 seat for another computer)
tFolderAudit-cli.exe --deactivate
```

- **Perpetual** key: works forever; includes new versions until the *updates-until* date – builds released after that date
  lock PRO (older builds keep working).
- **Annual** key: PRO features lock when it expires, until renewed.
- Docker / NAS: set `TFA_LICENSE` = the long key or the path to a `.lic` file (mounted into the container), or enter it in
  the web interface › Settings › Activate Pro.
- Online activation sends to the tinsoftware server: the short key, a **machine ID** (a hash – reveals nothing about the
  hardware), the computer name and the version number – nothing about scanned data.

## 13. Updates

```bat
tFolderAudit-cli.exe --check-update
tFolderAudit-cli.exe --update
```

`--check-update` returns exit code **10** when a new version is available · `--update` (Windows) downloads, verifies the
SHA-256 and replaces the files next to the exe · `--force` reinstall · `--source 1|2|3` ask only one source.

## 14. AI assistants – MCP server (PRO)

Let AI assistants (Claude Desktop / Claude Code, VS Code Copilot agent mode, Cursor…) call tFolderAudit through **MCP (Model Context
Protocol)** and answer with real data: "why is drive D full?", "who can write to the Accounting folder?", "how much can we clean up?",
"are the SQL backups regular?". The assistant starts the program itself – nobody types commands.

**Quickest – add automatically** (recommended): app › **Settings › AI assistant (MCP)** › *Add to every AI assistant on this computer*
(or *Add / fix* per row), or the command line:

```bat
tFolderAudit-cli.exe --mcp-clients
tFolderAudit-cli.exe --mcp-install all
tFolderAudit-cli.exe --mcp-install claude-desktop --mcp-roots "D:\Data;\\fs01\share"
tFolderAudit-cli.exe --mcp-uninstall cursor
```

Supported: `claude-desktop` (also the Microsoft Store edition – it reads the file in `%LOCALAPPDATA%\Packages\Claude_…\LocalCache\Roaming\Claude\`,
not `%APPDATA%\Claude\`; tFolderAudit writes every copy it finds) · `claude-code` (via `claude mcp add --scope user`) · `cursor` ·
`windsurf` · `antigravity` (`~/.gemini/config/mcp_config.json`) · `gemini-cli` · `vscode` (user-level `mcp.json`) · `cline` ·
`codex` (`~/.codex/config.toml`) · `lmstudio`. Every write backs up `<file>.bak-tfa-<time>`, keeps all other entries and repairs files
broken by a pasted second `{ }` block or by `mcpServers` pasted inside `"preferences"`. Then quit the assistant completely and reopen it.

**On this computer (stdio) – step by step**

Needs: tFolderAudit unpacked (e.g. `D:\tFolderAudit\`), a PRO license or the trial. Copy the snippet with your real path from the app
› **Settings › AI assistant (MCP)** (Copy buttons) or `tFolderAudit-cli.exe --mcp-config`.

*Claude Desktop* (the Claude desktop app – also works on the Free plan):

1. Open Claude Desktop › **Settings › Developer › Edit Config** – it opens the exact `claude_desktop_config.json` Claude uses
   (do not hunt for the file in AppData – there may be several copies).
2. **Empty file / just `{}`**: replace everything with
   ```json
   {
     "mcpServers": {
       "tfolderaudit": {
         "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe",
         "args": ["--mcp"]
       }
     }
   }
   ```
3. **File already has content** (usually `"preferences": { … }`): do **NOT** paste a second `{ … }` block at the end – a JSON file has
   **one** outer `{ }`. Add `"mcpServers"` **inside** that outer pair, **before the last `}`**, with a **comma** after the previous entry:
   ```json
   {
     "preferences": {
       …unchanged…
     },
     "mcpServers": {
       "tfolderaudit": {
         "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe",
         "args": ["--mcp"]
       }
     }
   }
   ```
   Already have `"mcpServers"` (other servers)? Only add the `"tfolderaudit": { … }` block inside it (comma-separated). Paths in JSON
   use `\\` (double backslash).
4. Save, **quit** Claude completely (right-click the tray icon › Quit) and open it again.
5. Check: **Settings › Developer** shows `tfolderaudit` · *running*. *Couldn't load app settings … Unexpected non-whitespace character
   after JSON* = the file has two `{ }` blocks (redo step 3); *Expected ',' or '}'* = a missing / extra comma. Server error:
   **Open Logs Folder** › `mcp-server-tfolderaudit.log`; test `"D:\tFolderAudit\tFolderAudit-cli.exe" --mcp` in cmd – it prints one
   JSON line and waits (Ctrl+C to quit).

*Claude Code* (command line – separate configuration, NOT shared with Claude Desktop):

```bat
claude mcp add --scope user tfolderaudit -- "D:\tFolderAudit\tFolderAudit-cli.exe" --mcp
claude mcp list
```

`claude mcp list` showing `tfolderaudit … ✓ Connected` means it works (`--scope user` = every folder; without it = current project only).
In a Claude Code session type `/mcp` to see the tools. Remove: `claude mcp remove tfolderaudit`.

*VS Code (Copilot – Agent mode) / Cursor*: create `.vscode/mcp.json` (Cursor: `.cursor/mcp.json`) from the snippet on the Settings page.

`--mcp-roots "D:\Data;\\fs01\share"` (add to `args`) allows only these folders · `--mcp-allow-write` enables the write tools (below).

**Connected – how to use it** – just ask in the chat and **name the folder / drive**; the assistant calls tFolderAudit by itself (the
first time Claude asks to run the tool – choose *Allow* / *Always allow*). For a new folder it first runs `scan` (large folders take a
few minutes); later questions reuse that result in the session. Examples:

- *"Use tfolderaudit to scan D:\Data – which folders take the most space, which files are the largest?"*
- *"Any duplicate files in \\fs01\Accounting, how many GB can be freed? Make a safe clean-up plan."*
- *"Videos and archives older than 1 year in D:\Data – list the 20 largest."*
- *"Who can write / delete in D:\Data\Accounting? Any permission risks?"*
- *"How fast is drive D growing, when will it be full?"* · *"Run a security check on D:\Data (ransomware signs)."*
- *"How healthy are the disks of this machine, which one should be replaced?"* (`disk_health` – run Claude as administrator)
- *"Export a storage report of D:\Data as HTML."* · Ready prompts: in the chat click **+** › pick a tfolderaudit prompt
  (`storage_audit`, `cleanup_plan`, `permission_review`, `backup_health`, `security_check`).

**Server / NAS (HTTP)** – `--serve`: web page **Settings › AI assistant (MCP)** › *Enable & create token* (the token is shown once and
stored as a hash), or the `TFA_MCP_TOKEN` environment variable (Docker). Endpoint `http://<server>:8080/mcp` (POST,
`Authorization: Bearer <token>`), scope = the `--data` areas. From the Internet: put it behind an HTTPS reverse proxy.

```bash
claude mcp add --transport http tfolderaudit http://nas:8080/mcp --header "Authorization: Bearer tfa_…"
```

| Tool | What it does (**read-only** by default) |
|---|---|
| `scan` | scan a folder (cached per session – other tools reuse it), total size, 10 largest folders |
| `top_folders` · `largest_files` | largest folders / files (per sub-folder, several levels) |
| `find_files` | criteria like `--find` (`type=video; size>=1GB; age>=365`…), paged |
| `files_by_type` | by file-type group; `real_type` = real-type detection (renamed, disguised, mismatched) |
| `duplicates` | same content / name / similar names / backup series (retention policy, health) |
| `permissions` · `permission_risks` | permission matrix (NTFS / POSIX, AD) · exceptions & risks with advice |
| `security_scan` | ransomware indicators, EFS, long paths, invalid names… |
| `recycle_bin` · `empty_recycle_bin` | Recycle Bin per drive / user · empty it (write tool – 2 steps, cannot be undone) |
| `access_check` · `grant_access` | Effective access of an account on a folder and what blocks it · grant read / modify (write tool – 2 steps; days > 0 = temporary, PRO) |
| `temp_access_list` | Temporary access entries (folder, account, expiry, state) |
| `access_review` | Access review campaigns: who has access per data group, KEEP / REVOKE decisions, whether revoked |
| `ransomware_canaries` | Ransomware canaries: state of the canary files, check now (read-only) |
| `recent_growth` | New / grown files in the last N hours by owner & folder (who filled the drive) |
| `quick_find` | Quick search by name on whole drives (NTFS: MFT / USN index kept in memory, updates itself) |
| `usb_check` · `usb_fix` | USB shortcut virus: find hidden files / fake shortcuts · unhide + quarantine (write tool – 2 steps, reversible) |
| `perm_backup` · `perm_fix` | Back up folder permissions (ACL) · repair permissions (write tool – 2 steps, backs up first, PRO) |
| `disk_health` | disk health (S.M.A.R.T.) of the machine: status, verdict, life left, TBW, trend & forecast |
| `compare_previous` · `growth_trend` | change since the last scan · growth rate, disk-full forecast |
| `export_report` | standard HTML / PDF / CSV report (`mcp-reports` in the config folder) |

Plus **resources** (`tfa://session`, CLI guide, find syntax) and **prompts**: `storage_audit`, `permission_review`, `cleanup_plan`,
`backup_health`, `security_check`.

**Write tools** (only with `--mcp-allow-write` / the server setting): `quarantine_duplicates` (move extra copies to a quarantine folder),
`fix_extensions` (rename to the real type's extension), `undo_quarantine`, `undo_fix_extensions`. Always **two steps**: the first call
returns a plan and a **confirmation code** (the assistant must ask the user), the second call with the code does it; everything is
reversible and logged. There is no permanent-delete tool.

- Every call is logged in `mcp-log.csv` (config folder). Results returned to the assistant (folder / file / account names, sizes) **are
  sent to that AI provider** – consider this for sensitive data and limit the scope with `--mcp-roots`.
- Results are paged (`limit` ≤ 500, `offset`). Test with `npx @modelcontextprotocol/inspector tFolderAudit-cli.exe --mcp`.
- PRO feature: when not activated / trial ended, tools return an activation message.

### tinsoftware app link (tKit Link)

tinsoftware desktop apps (tFolderAudit, tNetKit, tVideoAuto) register themselves when opened (`HKCU\Software\tinsoftware\Apps\<app>`;
Linux / macOS `~/.config/tinsoftware/apps.ini`) so they can find each other – e.g. tNetKit sends a list of shared folders to
`tFolderAudit.exe --source-file <csv> --name <name>`.

- `tFolderAudit-cli --capabilities` – prints one line of JSON: version, the arguments tFolderAudit accepts (`page`, `source-file`,
  `source-set`, `import-sources`, `list-sources`, `mcp`), exe path.
- `tFolderAudit-cli --find-app tnk` (`tfa` / `tnk` / `tva`) – where that app is, its version and where it was found (`manual` ·
  `registry` · `sibling` · `installed` · `known`); not found → exit code 1 plus the folder auto-install would use.

**tKit tinsoftware browser extension** (Native Messaging – the browser starts `tFolderAudit-cli` itself, no network port is opened):

```bat
tFolderAudit-cli.exe --browser-status
tFolderAudit-cli.exe --browser-install
tFolderAudit-cli.exe --browser-install chrome,edge
tFolderAudit-cli.exe --browser-uninstall
```

- `--browser-install [list]` registers `net.tinsoftware.tfa` with every browser on this computer (or exactly `chrome`, `edge`,
  `chromium`, `brave`, `coccoc`, `firefox`) – current user only (HKCU / home folder), no admin rights; exit code 1 when no browser is
  found. `--browser-uninstall [list]` removes it (no list = every connected browser).
- Commands the extension calls: `tfa.open` (a `C:\…` / `\\server\share\…` / `file:///…` path + page `tree|perm|files|types|ages|dup|security|volume|disk`
  → opens `tFolderAudit.exe "<folder>" --page <page>`; a missing folder → `not_found` error) · `tfa.downloads` (your Downloads
  folder, page `files`) · `tkit.open` (pages that open without scanning: `access`, `growth`, `tempaccess`, `migrate`, `canary`,
  `review`, `openfiles`, `permfix`, `copy`) · `tkit.status` (last scan). The native host only opens the app – it never scans or reads files.

## 15. Docker

```bash
# one-off scan, reports written to ./reports
docker run --rm -v /srv/company:/data:ro -v ./reports:/reports -v ./config:/config tfolderaudit \
  --scan /data --html /reports/data.html --csv /reports/data.csv

# email the report (SMTP configured via environment variables)
docker run --rm -v /srv/company:/data:ro -v ./reports:/reports \
  -e TFA_SMTP_HOST=smtp.office365.com -e TFA_SMTP_PORT=587 -e TFA_SMTP_SECURITY=1 \
  -e TFA_SMTP_USER=reports@company.com -e TFA_SMTP_PASSWORD=... -e TFA_SMTP_TO=it@company.com \
  tfolderaudit --scan /data --pdf /reports/data.pdf --mail always
```

Mount data folders read-only (`:ro`) when you only take inventory.

## 16. Environment variables

| Variable | Effect |
|---|---|
| `TFA_LANG` | `en` / `vi` |
| `TFA_CONFIG` | fixed settings folder |
| `TFA_PORT`, `TFA_DATA`, `TFA_REPORTS`, `TFA_PASSWORD` | server edition |
| `TFA_MCP_TOKEN` | MCP token of the server edition (AI assistants – section 14) |
| `TFA_SMTP_HOST` … `TFA_SMTP_TO` | override email settings (section 8) |
| `TFA_EXPERIMENTAL=1` | enable experimental features (remote sources) |
| `TFA_REMOTE_PASSWORD` | password for `--remote-save` |
| `TFA_LICENSE` | Pro activation key (long key or path to a `.lic` file) – handy for Docker / NAS |

## 17. Recipes

| Task | Command |
|---|---|
| Weekly usage report for management, by email | `--scan "\\fs01\Data" --profile "Management summary" --pdf "D:\Reports\{name}_{date}.pdf" --mail always` |
| One report per department | `--scan "\\fs01\Data" --units "*" --split unit --pdf "D:\Reports\{unit}_{date}.pdf"` |
| Find large Outlook (.pst) files | `--scan "\\fs01\Users" --find "ext=pst; size>=2GB" --find-csv D:\Reports\pst.csv` |
| Files nobody changed for 3+ years | `--scan "\\fs01\Data" --find "age>=1095" --find-csv D:\Reports\old.csv` |
| Hourly ransomware alert | hourly task: `--scan "\\fs01\Data" --alerts --mail alert --no-history` |
| Quarterly permission review | `--perm "\\fs01\Data" --perm-profile "Quarterly review" --xlsx "D:\Reports\permissions_{date}.xlsx"` |
| Check that a backup is intact | `--verify "E:\Backup\manifest_sha256.csv"` (code 3 = differences) |
| Folder diagram for documentation | `--scan "\\fs01\Data" --tree-txt D:\tree.txt --tree-depth 3 --tree-unicode` |
