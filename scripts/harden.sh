#!/bin/bash
# ---------------------------------------------------------------------------
# harden.sh
# Baseline CIS-style hardening for Ubuntu 24.04 LTS golden image.
# Runs as root (invoked via sudo from Packer's shell provisioner).
# Adjust/extend to match your org's actual CIS/DISA STIG baseline.
# ---------------------------------------------------------------------------
set -euo pipefail

echo ">>> Updating packages"
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get -y -o Dpkg::Options::="--force-confold" upgrade
apt-get install -y unattended-upgrades ufw fail2ban auditd aide libpam-pwquality curl

echo ">>> Configuring unattended security upgrades"
cat >/etc/apt/apt.conf.d/20auto-upgrades <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
EOF

echo ">>> Hardening SSH daemon"
SSHD=/etc/ssh/sshd_config
sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' "$SSHD"
sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' "$SSHD"
sed -i 's/^#\?X11Forwarding.*/X11Forwarding no/' "$SSHD"
sed -i 's/^#\?MaxAuthTries.*/MaxAuthTries 4/' "$SSHD"
grep -q '^ClientAliveInterval' "$SSHD" || echo "ClientAliveInterval 300" >> "$SSHD"
grep -q '^ClientAliveCountMax' "$SSHD" || echo "ClientAliveCountMax 2" >> "$SSHD"
grep -q '^Protocol' "$SSHD" || echo "Protocol 2" >> "$SSHD"

echo ">>> Enabling host firewall (UFW) - allow SSH only by default"
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw --force enable

echo ">>> Enabling fail2ban"
systemctl enable fail2ban

echo ">>> Enabling auditd"
systemctl enable auditd

echo ">>> Kernel / network hardening (sysctl)"
cat >/etc/sysctl.d/99-hardening.conf <<'EOF'
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.all.log_martians = 1
net.ipv4.icmp_echo_ignore_broadcasts = 1
net.ipv4.tcp_syncookies = 1
net.ipv6.conf.all.accept_redirects = 0
kernel.randomize_va_space = 2
fs.suid_dumpable = 0
EOF
sysctl --system

echo ">>> Password quality policy"
sed -i 's/^#\?minlen.*/minlen = 14/' /etc/security/pwquality.conf 2>/dev/null || echo "minlen = 14" >> /etc/security/pwquality.conf

echo ">>> Setting login.defs password aging"
sed -i 's/^PASS_MAX_DAYS.*/PASS_MAX_DAYS   90/' /etc/login.defs
sed -i 's/^PASS_MIN_DAYS.*/PASS_MIN_DAYS   1/'  /etc/login.defs
sed -i 's/^PASS_WARN_AGE.*/PASS_WARN_AGE   14/' /etc/login.defs

echo ">>> Disabling unused filesystems (CIS-style)"
cat >/etc/modprobe.d/cis-blacklist.conf <<'EOF'
install cramfs /bin/true
install freevxfs /bin/true
install jffs2 /bin/true
install hfs /bin/true
install hfsplus /bin/true
install udf /bin/true
EOF

echo ">>> Removing unnecessary packages (adjust as needed)"
apt-get purge -y telnet rsh-client talk ntpdate 2>/dev/null || true
apt-get autoremove -y

echo ">>> Setting the MOTD / legal banner"
cat >/etc/issue.net <<'EOF'
Unauthorized access to this system is prohibited. All activity is logged and monitored.
EOF
echo "Banner /etc/issue.net" >> /etc/ssh/sshd_config

echo ">>> Hardening complete"
