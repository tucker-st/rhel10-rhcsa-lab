# NEXT_STEPS

You now have:
- kickstart/infra.ks
- kickstart/student.ks
- scripts/build-lab-isos.sh (author-side)

Next increments:

1) Build the two remastered installer ISOs from an official Rocky 10 aarch64 ISO.
2) Validate in UTM that each ISO performs an unattended install.
3) Publish the two installer ISOs as GitHub Release assets.
4) Extend labctl with LAB_PROFILE=exam so students can:
   - clone repo
   - run labctl
   - labctl downloads the installer ISOs + installs VMs unattended
   - freezes templates for quick resets

We intentionally keep infra "opaque" to students; all student work happens on the student VM.
