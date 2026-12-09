# Installing tFolderAudit on a NAS

The tFolderAudit server edition runs directly on your NAS. It:

- scans shared folders on a schedule;
- keeps the reports on the NAS;
- shows them in the browser (web interface with sign-in).

tFolderAudit **only reads** your data: it never renames, deletes or changes permissions.

| NAS | Install method | Files |
|---|---|---|
| Synology (DSM 7, x86_64) | Native package – Package Center | `tFolderAudit-x86_64-<version>.spk` |
| Synology (with Container Manager) | Container Manager | `tfolderaudit-docker-x86_64.tar.gz` – x86_64 models only |
| QNAP (QTS / QuTS hero, x86_64) | Container Station | `tfolderaudit-docker-x86_64.tar.gz` + `deploy/qnap/docker-compose.yml` |
| TrueNAS SCALE 24.10 or later | Apps › Install via YAML | `tfolderaudit-docker-x86_64.tar.gz` + `deploy/truenas/docker-compose.yaml` |
| Unraid 6.12 / 7.x | Docker › template | `tfolderaudit-docker-x86_64.tar.gz` + `deploy/unraid/tfolderaudit.xml` |
| Any Linux machine with Docker | `docker compose` | same as QNAP / TrueNAS |

General requirements:

- The NAS needs an **Intel / AMD (x86_64)** CPU. ARM models are not supported yet.
- Only one scan job runs at a time (queue), so the NAS is not overloaded.
- TrueNAS CORE (FreeBSD) is not supported. Install the Windows edition on a PC in the network and scan the shares over SMB.

After installing, the steps are the same on every NAS – see **After installing** at the end.

## Synology – SPK package (recommended)

1. **Package Center › Manual Install** → choose the `.spk` file.
   - DSM warns about an "unknown publisher". Choose **Yes** to continue.
2. DSM 7 runs the package under its own account named **tFolderAudit**. Give this account read access:
   - open **Control Panel › Shared Folder** → select a folder to audit → **Edit › Permissions**;
   - choose **System internal user** → tick **Read only** for `tFolderAudit`;
   - repeat for every folder you want to audit.
3. Open `http://<NAS>:8090/`, or click the tFolderAudit icon in the main menu.

Settings and reports are stored in `/var/packages/tFolderAudit/var`.

## QNAP – Container Station

1. Install **Container Station** from the App Center (if it is not installed yet).
2. Load the image:
   - open **Container Station › Images › Import**;
   - choose `tfolderaudit-docker-x86_64.tar.gz`.
3. Create folders for the reports, e.g. `Container/tfolderaudit/reports` and `Container/tfolderaudit/config`.
4. Open **Applications › Create**, name it `tfolderaudit`, then paste `deploy/qnap/docker-compose.yml`. Edit:
   - the folder to audit: `/share/CACHEDEV1_DATA/<share>:/data/<name>:ro`. Add one line per folder.
     - Use the **real path** `/share/CACHEDEV1_DATA/…`, not the `/share/<name>` shortcut.
     - A second volume is `CACHEDEV2_DATA`. Check the exact path in File Station › Properties.
   - `TFA_PASSWORD`: the initial admin password.
5. Click **Create**, then open `http://<NAS>:8091/`.
   - Port 8091 is used because QTS already uses port 8080 for the NAS admin page.

## TrueNAS SCALE – Apps

1. Create a dataset for the reports, e.g. `tank/apps/tfolderaudit`, with two folders `reports` and `config`.
2. Copy `tfolderaudit-docker-x86_64.tar.gz` to the NAS (over SMB), then load the image:
   - open **System › Shell**;
   - run `sudo docker load -i /mnt/tank/<folder>/tfolderaudit-docker-x86_64.tar.gz`.
3. Open **Apps › Discover Apps › ⋮ › Install via YAML**, name it `tfolderaudit`, then paste `deploy/truenas/docker-compose.yaml`. Edit:
   - the dataset to audit: `/mnt/<pool>/<dataset>:/data/<name>:ro`;
   - the `reports` / `config` paths;
   - `TFA_PASSWORD`.
4. Click **Save**, then open `http://<NAS>:8080/`.

TrueNAS NFSv4 ACLs are read in full on the **Permissions** tab, including allow / deny and inheritance.

## Unraid – Docker

1. Load the image:
   - copy `tfolderaudit-docker-x86_64.tar.gz` to a share;
   - open the **Terminal** (`>_` icon) and run `docker load -i /mnt/user/<folder>/tfolderaudit-docker-x86_64.tar.gz`.
2. Copy the template `deploy/unraid/tfolderaudit.xml` to `/boot/config/plugins/dockerMan/templates-user/my-tFolderAudit.xml`.
   - Easiest way: open the `flash` share from a PC and go to `config/plugins/dockerMan/templates-user/`.
3. Open **Docker › Add Container › Template** → choose **tFolderAudit**. Check:
   - **Data (read-only)**: defaults to `/mnt/user` (all shares), mounted read-only. You can narrow it, e.g. `/mnt/user/Company`;
   - **Initial admin password**.
4. Click **Apply**. Then click the container icon › **WebUI**, or open `http://<NAS>:8080/`.

## After installing (every NAS)

1. **Sign in** with the initial password. Change it in **Settings**, then remove `TFA_PASSWORD` from the container settings.
2. Go to **Jobs › Add** and choose:
   - the folder (you can only browse inside the mounted data area);
   - the report types: storage, permissions, security, duplicate files…;
   - the schedule: hourly / daily / weekly / monthly;
   - how many runs to keep.

   Click **Run now** to try it.
3. View and download the HTML / PDF / CSV reports under **Reports**. Email delivery can be turned on in **Settings**.
4. **Pro**: paste the activation key in **Settings**. With Docker you can also set `TFA_LICENSE` = the long key `TFA1-…` or the path of a `.lic` file (e.g. `/config/license.lic`).
5. Access from outside the local network: put tFolderAudit behind the NAS **HTTPS reverse proxy**. Do not open the port directly to the Internet.

### Updating

- **SPK package**: Package Center › Manual Install with the new `.spk`. Settings and reports are kept.
- **Docker** (QNAP / TrueNAS / Unraid):
  1. load the new image with `docker load`, or Import;
  2. recreate the container: QNAP **Recreate** · TrueNAS **Update / Redeploy** · Unraid **Force update** or **Apply**.

  Settings and reports live in `/config` and `/reports`, so they are kept.

### Notes

- Mount the data **read-only** (`:ro`). tFolderAudit only writes to the reports and config folders.
- **User names on the Permissions tab**: the sample files already mount the NAS `/etc/passwd` and `/etc/group`. That way reports show names instead of numbers (uid / gid).
- **Not available on a NAS**: Active Directory, Auditing (SACL), BitLocker, Shadow Copy, FSRM, open files. These are Windows Server features. Reports note clearly which parts are not available.
- NAS system folders worth excluding when scanning: Synology `#recycle;@eaDir;#snapshot` · QNAP `@Recycle;.@__thumb;@Recently-Snapshot` · TrueNAS `.zfs` · Unraid `appdata;system` (when scanning all of `/mnt/user`).
