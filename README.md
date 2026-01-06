# RHCSA Local Lab on macOS (Apple Silicon) using UTM + Rocky Linux 10

This repository documents a local RHCSA-style lab environment built on macOS arm64 (Apple Silicon) using UTM (App Store / paid) and Rocky Linux 10 installed from ISO.

This lab intentionally uses:
- no cloud-init
- no VM creation automation
- no qcow2 manipulation
- no AppleScript hardware definitions

Instead, it follows a template-first model that is stable, reproducible, and compatible with macOS sandboxing and external drives.

---

## Design Principles

- RHCSA-authentic (manual users, networking, storage)
- Minimal student friction
- External-drive friendly
- Apple Silicon compatible
- Templates built once, reused many times
- Scripts only clone/start/stop VMs

---

## Repository Scope

This Git repository does NOT contain virtual machines.

It contains only:
- documentation
- optional kickstart files
- local helper scripts

VM artifacts are never committed.

---

## Repository Layout

.
├── README.md
├── docs/
│   ├── instructor.md
│   └── student.md
├── kickstart/
└── scripts/

---

## Files Ignored by Git

The repo .gitignore must include:

# macOS
.DS_Store
._*
.AppleDouble
.LSOverride

# UTM / VM artifacts
*.utm
*.qcow2
*.iso
*.img
*.raw
*.vmdk

# Local working dirs
instances/
templates/
vms/

---

## External Drive Layout

All VM artifacts live outside the repo on an external drive.

Example:

/Volumes/<EXT_DRIVE>/UTM-Labs/
├── ISOs/
│   └── Rocky-10-aarch64-dvd.iso
├── templates/
│   ├── RHCSA-Infra-TEMPLATE.utm
│   └── RHCSA-Student-TEMPLATE.utm
└── instances/
    ├── RHCSA-Infra.utm
    └── RHCSA-Student.utm

UTM must be granted access by opening these .utm files once via File → Open.

---

## Build the Infra Template (One-Time, GUI)

Requirements:
- macOS (Apple Silicon)
- UTM App Store (paid)
- Rocky Linux 10 aarch64 DVD ISO

Steps:
1. Open UTM
2. Create → Virtualize → Linux
3. Boot ISO: Rocky-10-aarch64-dvd.iso
4. Hardware:
   - Display enabled
   - Network Shared Network
   - Single system disk
5. Install Rocky Linux:
   - Minimal install
   - Hostname: infra
   - Create user: infra (wheel)
   - Enable networking

Validate after install:
whoami
sudo -i
ip a
dnf repolist
reboot

---

## Freeze Infra Template

1. Shut down the VM
2. Duplicate in UTM
3. Rename to RHCSA-Infra-TEMPLATE
4. Move to /Volumes/<EXT_DRIVE>/UTM-Labs/templates/
5. Open once in UTM via File → Open

Do not boot templates again.

---

## Build the Student Template

Differences:
- Hostname: student
- User: student (not in wheel)
- No network configuration
- Two additional blank disks

Freeze as RHCSA-Student-TEMPLATE.

---

## Lab Runtime Model

Templates are never modified.

For each lab run:
1. Clone templates to instances/
2. Start cloned VMs
3. Students perform tasks
4. Delete instances after use

A future labctl script will automate this.

---

## Why No cloud-init

- ISO installs are bare-metal style
- cloud-init adds no RHCSA value
- cloud-init is fragile on macOS + UTM
- Manual configuration aligns with exam objectives

---

## Documentation

docs/instructor.md – instructor workflow and grading
docs/student.md – student tasks aligned to RHCSA objectives

---

## Summary

Templates first. Scripts later. No cloud-init.

This is the fastest and most stable way to deliver an RHCSA lab on macOS.
