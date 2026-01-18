#version=RHEL10
# RHCSA Lab - INFRA node (Rocky 10) Kickstart
# Purpose: "just works" services node (students should NOT log into this host)
#
# Network plan (Class B private):
#   infra:   172.16.10.10/16
#   student: configured by student during exercises (e.g. 172.16.10.20/16)
#
# IMPORTANT:
# - Replace CHANGE_ME passwords before building distributable artifacts.
# - This KS is designed for Rocky/RHEL-family Anaconda.
#
install
cdrom
text
reboot

lang en_US.UTF-8
keyboard us
timezone UTC --utc

# Static IP so student can always point to infra services
network --device=link --bootproto=static --ip=172.16.10.10 --netmask=255.255.0.0 --hostname=infra --onboot=on

# Instructor-controlled credentials (NOT student-facing). Change before release.
rootpw --plaintext CHANGE_ME_ROOT
user --name=infra --groups=wheel --plaintext --password=CHANGE_ME_INFRA

# Security posture consistent with RHCSA environments
selinux --enforcing
firewall --enabled --service=ssh

# Disk layout: simple, predictable
zerombr
clearpart --all --initlabel
autopart --type=lvm

services --enabled="sshd,firewalld"

%packages
@^minimal-environment
# Infra services
podman
httpd
vsftpd
firewalld
# Helpful admin tooling (not student-facing)
bash-completion
policycoreutils-python-utils
%end

%post --log=/root/ks-post.log
set -euxo pipefail

# ---- Firewalld baseline ----
systemctl enable --now firewalld

# ---- HTTP: serve Rocky ISO contents from the (still-attached) CD/DVD ----
# Assumption: the installer ISO remains attached as /dev/sr0 after install (typical UTM behavior).
mkdir -p /srv/rocky-iso
cat >/etc/systemd/system/srv-rocky\x2diso.mount <<'EOF'
[Unit]
Description=Mount Rocky ISO at /srv/rocky-iso
After=local-fs.target

[Mount]
What=/dev/sr0
Where=/srv/rocky-iso
Type=iso9660
Options=ro,nofail

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now srv-rocky\x2diso.mount || true

mkdir -p /var/www/html
ln -sfn /srv/rocky-iso /var/www/html/rocky || true

systemctl enable --now httpd

# HTTP reachable for student repo usage
firewall-cmd --permanent --add-service=http
firewall-cmd --reload

# ---- FTP: optional (training convenience) ----
# Serve the same ISO tree read-only via FTP
sed -i 's/^#\?anonymous_enable=.*/anonymous_enable=YES/' /etc/vsftpd/vsftpd.conf
grep -q '^anon_root=' /etc/vsftpd/vsftpd.conf &&   sed -i 's|^anon_root=.*|anon_root=/srv/rocky-iso|' /etc/vsftpd/vsftpd.conf ||   echo 'anon_root=/srv/rocky-iso' >> /etc/vsftpd/vsftpd.conf
systemctl enable --now vsftpd

firewall-cmd --permanent --add-service=ftp
firewall-cmd --reload

# ---- Container Registry: registry:2 on port 5000 (auto-start on boot) ----
mkdir -p /var/lib/registry
chmod 755 /var/lib/registry

podman pull registry:2

# Create container and systemd unit (system-level)
podman create \
  --name registry \
  -p 5000:5000 \
  -v /var/lib/registry:/var/lib/registry:z \
  --restart=always \
  registry:2

podman generate systemd --new --name registry > /etc/systemd/system/registry.service
systemctl daemon-reload
systemctl enable --now registry.service

firewall-cmd --permanent --add-port=5000/tcp
firewall-cmd --reload

# ---- Make it obvious this is NOT a student node ----
cat >/etc/motd <<'EOF'
RHCSA LAB - INFRA NODE
This system provides lab services (HTTP/FTP repo + container registry).
Students should NOT log into this host unless instructed by an instructor.
EOF

# Simple readiness marker (for instructors/automation)
echo "INFRA_OK $(date -u +%F_%T)" > /var/lib/rhcsa-infra.ready

%end
