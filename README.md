# RHCSA Practice Lab (macOS Apple Silicon) — Exam Mode

Goal: a learner can clone this repo, run `labctl`, and get:
- **INFRA VM**: "just works" services node (students should not touch it)
- **STUDENT VM**: exam-like starting state (forces root password reset, user creation, networking, etc.)

This project uses:
- macOS arm64 (Apple Silicon)
- **UTM (App Store / paid)**
- **Rocky Linux 10 aarch64 ISO**
- Kickstart-driven installs for exam realism
- Podman (not Docker). Infra provides a **container registry on port 5000**.

---

## What students do (target experience)

1) Install UTM (App Store)
2) Clone this repo
3) Run:

```bash
export UTM_LABS_DIR="/Volumes/<EXT_DRIVE>/UTM-Labs"
./scripts/labctl up
```

Result:
- `RHCSA-Infra` is up and provides services
- `RHCSA-Student` is up in exam mode

Students work **only** on `RHCSA-Student`.

---

## Reality check (UTM App Store constraints)

The App Store version of UTM is sandboxed. The most reliable student experience is:

- **You distribute prebuilt “installer ISOs”** (remastered Rocky ISO + embedded Kickstart),
  hosted as GitHub Releases assets.
- `labctl` downloads those ISOs (or user can provide paths) and installs the VMs unattended.

This avoids requiring students to edit boot parameters (`inst.ks=...`).

This repo includes **author-side build tooling** to produce those installer ISOs.

---

## VM behaviors

### INFRA VM
- Static IP: `172.16.10.10/16`
- Services:
  - HTTP repo: `http://172.16.10.10/rocky`  (served from mounted installer ISO)
  - FTP repo:  `ftp://172.16.10.10/`         (optional)
  - Container registry: `172.16.10.10:5000` (podman `registry:2`, auto-start)

Students do not log into this VM unless something is broken.

### STUDENT VM
- Minimal install
- Root password is **locked/unknown**
- No users exist
- No persistent network configuration
- Two extra blank disks should be attached by the VM definition (UTM) for storage tasks

---

## Author workflow (build the installer ISOs)

You will build two remastered Rocky installer ISOs:
- `rhcsa-infra-installer.iso` (includes `kickstart/infra.ks`)
- `rhcsa-student-installer.iso` (includes `kickstart/student.ks`)

### 1) Put the official Rocky ISO somewhere
Example:
```
/Volumes/<EXT_DRIVE>/UTM-Labs/ISOs/Rocky-10-aarch64-dvd.iso
```

### 2) Build the lab installer ISOs (author machine)
This uses **Podman** so macOS doesn’t need extra ISO tooling installed locally.

```bash
cd scripts
./build-lab-isos.sh \
  --base-iso "/Volumes/<EXT_DRIVE>/UTM-Labs/ISOs/Rocky-10-aarch64-dvd.iso" \
  --out-dir  "/Volumes/<EXT_DRIVE>/UTM-Labs/ISOs"
```

Outputs:
- `/Volumes/<EXT_DRIVE>/UTM-Labs/ISOs/rhcsa-infra-installer.iso`
- `/Volumes/<EXT_DRIVE>/UTM-Labs/ISOs/rhcsa-student-installer.iso`

### 3) Host those ISOs as GitHub Release assets
Students then get the “one command” experience.

---

## Kickstart files

- `kickstart/infra.ks`
  - installs podman/httpd/vsftpd/firewalld
  - mounts the installer ISO at `/srv/rocky-iso` and serves it via HTTP
  - runs `registry:2` on port 5000 and enables systemd auto-start
- `kickstart/student.ks`
  - minimal install
  - `rootpw --lock`
  - no users
  - removes persistent NetworkManager connections

---

## Next step

Once your release assets exist, we’ll extend `labctl` with:
- LAB_PROFILE=exam
- automatic ISO download (Rocky only)
- unattended install from the remastered installer ISOs
- freeze templates for fast reset cycles
