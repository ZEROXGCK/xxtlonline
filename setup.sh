#!/usr/bin/env bash
# =====================================================================
#  setup.sh — ติดตั้งอัตโนมัติ wselx (ร้านค้า) + xxtlonline (SSH WebSocket + แดชบอร์ด)
#             ถามแค่ "โดเมน" ข้อเดียว (Ubuntu 22.04/24.04, Debian ที่ใช้ apt + systemd)
#
#  วิธีใช้ (วางไฟล์นี้ไว้โฟลเดอร์เดียวกับ wselx-sell.zip และ xxtlonline_panel.zip):
#      sudo bash setup.sh                   # ถามโดเมน แล้วทำให้ทุกอย่าง
#      sudo bash setup.sh shop.example.com  # ถามแค่ชื่อผู้ใช้/รหัสแอดมิน (กด Enter ข้าม = admin + รหัสสุ่ม)
#      sudo bash setup.sh shop.example.com myuser 'MyPass123'   # ไม่ถามอะไรเลย
#  หรือสั่งบรรทัดเดียว (โหลด zip จาก GitHub ให้เอง):
#      curl -fsSL https://raw.githubusercontent.com/ZEROXGCK/xxtlonline/main/setup.sh | sudo bash
#
#  ใช้ xxtlonline_panel.zip ตามเดิม (ไม่แก้ zip ของคุณ — แค่แก้บั๊ก iptables ใน install.sh ที่แตกออกมาชั่วคราวให้อัตโนมัติ)
#  ถ้าไม่พบ zip ข้างสคริปต์ (เช่นสั่งผ่าน curl | bash) จะโหลด zip จาก GitHub ให้เอง
#  พอร์ต 22 = OpenSSH ของเครื่อง (ไม่ถูกย้าย/ไม่ถูกแย่ง)
#  ผลลัพธ์ (โดเมนเดียว): พอร์ต 80 = VPN (xxtlonline-ws ตามต้นฉบับ) / พอร์ต 443 = nginx สำหรับเว็บ:
#      https://โดเมน/         เว็บร้านค้า (wselx)
#      https://โดเมน/panel/   แดชบอร์ด xxtlonline
#      https://โดเมน/xui/     แผง 3x-ui (VLESS/VMess) — ติดตั้งให้ด้วย
#      พอร์ต 80               แอป VPN (NPV/NetMod/HTTP Custom: SSH + HTTP/WebSocket)
#      พอร์ต 443              เว็บเท่านั้น (ร้านค้า / แดชบอร์ด / 3x-ui) — ไม่ใช่ VPN
#      แอดมิน: ชื่อผู้ใช้เดียวกันทุกระบบ — รหัสผ่านร้านค้า+แดชบอร์ดชุดเดียวกัน ส่วน 3x-ui ใช้รหัสแยก (สุ่มให้)
#      ในหน้าแอดมินร้านค้า (เมนูเซิร์ฟเวอร์) มีปุ่ม "เชื่อมแดชบอร์ด" และ "เชื่อม 3x-ui" อัตโนมัติ
#
#  ตัวแปรที่ตั้งเองได้ (ไม่ตั้งก็ได้):
#      DOMAIN          โดเมน (แทนการพิมพ์ตอนถาม)
#      MODE            1 = ทั้งสอง (ติดตั้งแดชบอร์ดก่อน แล้วถามก่อนติดตั้งร้านค้าต่อ) | 2 = เฉพาะแดชบอร์ด VPN | 3 = เฉพาะร้านค้า
#                      (ไม่ตั้ง = สคริปต์ถามเอง)
#      YES=1           ตอบ "ใช่" ทุกคำถามอัตโนมัติ (ไม่หยุดถามระหว่างทาง)
#      ADMIN_USERNAME  ชื่อแอดมิน (ค่าเริ่มต้น admin)
#      ADMIN_PASSWORD  รหัสแอดมิน (ไม่ตั้ง = สุ่มให้ แสดงตอนจบ + เก็บใน /root/xxtl-wselx-info.txt)
#      EMAIL           อีเมลแจ้งเตือนใบรับรอง (ไม่ตั้ง = ไม่ใช้)
#      WSELX_ZIP / XXTL_ZIP   path ของ zip (ไม่ตั้ง = หาข้างสคริปต์ ถ้าไม่เจอโหลดจาก GitHub)
#      WSELX_URL / XXTL_URL   ลิงก์โหลด zip เอง (ไม่ตั้ง = ใช้ไฟล์ใน GitHub repo ด้านบน)
#      SKIP_DNS_CHECK=1       ข้ามการตรวจ DNS (ไม่แนะนำ)
#      SKIP_3XUI=1            ไม่ติดตั้ง 3x-ui
#      XUI_PASSWORD   รหัส 3x-ui (แยกจากรหัสแอดมินอื่น; ไม่ตั้ง = สุ่มให้)
#      XUI_ALLOW_IPS  จำกัดให้เข้า /xui/ ได้เฉพาะ IP เหล่านี้ คั่นด้วย , เช่น 1.2.3.4,5.6.7.0/24 (ไม่ตั้ง = ไม่จำกัด)
#      XUI_FORCE=1    ติดตั้งทับ/อัปเกรด 3x-ui เป็น XUI_VERSION (ปลดล็อก → ติดตั้ง → ล็อกใหม่ เก็บบัญชี/inbound เดิม + สำรอง /etc/x-ui)
#      XUI_TOKEN      API Token ของ 3x-ui (v3.0.2+) ให้ร้านค้าใช้แทนรหัสผ่านแอดมิน 3x-ui (สร้างที่ 3x-ui → Settings → API Token แล้วรัน setup.sh ซ้ำพร้อมตัวแปรนี้)
#      DASH_ALLOW_IPS จำกัดให้เข้าแดชบอร์ด (/panel/ และพอร์ตตรง) ได้เฉพาะ IP เหล่านี้ คั่นด้วย , (ไม่ตั้ง = ไม่จำกัด) — ถ้าร้านค้าเครื่องอื่นเรียก API ผ่านโดเมนต้องใส่ IP ร้านนั้นด้วย
#      DASH_HTTPS_PORT พอร์ตเข้าแดชบอร์ดตรง (https://โดเมน:พอร์ต) — ค่าเริ่มต้น 0 = ปิด (เข้าทาง /panel/ เท่านั้น); ต้องการเปิดเหมือนเดิมใส่ 8777
#      NODE_MAJOR     Node.js รุ่นหลักของร้านค้า (ค่าเริ่มต้น 22; Node 20 หมดอายุสนับสนุนแล้ว)
#  ถอนการติดตั้ง:  sudo bash setup.sh --uninstall        (เก็บข้อมูลไว้)
#                  sudo PURGE=1 bash setup.sh --uninstall (ลบทุกอย่างรวมฐานข้อมูล/บัญชี VPN/3x-ui)
# =====================================================================
set -Eeuo pipefail
# ถ้าสคริปต์หยุดกลางทาง ให้บอกว่าหยุดที่บรรทัดไหน/คำสั่งอะไร (ไม่หยุดเงียบ ๆ)
trap 'rc=$?; printf "\033[1;31m[x] สคริปต์หยุดที่บรรทัด %s (รหัส %s): %s\033[0m\n" "$LINENO" "$rc" "$BASH_COMMAND" >&2' ERR

HERE="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd || pwd)"
WSELX_SRC="${WSELX_SRC:-/opt/wselx-src}"
APP_DIR="${APP_DIR:-/opt/wselx}"
GH_REPO="${GH_REPO:-ZEROXGCK/xxtlonline}"
GH_BRANCH="${GH_BRANCH:-main}"
RAW_BASE="https://raw.githubusercontent.com/$GH_REPO/$GH_BRANCH"
WSELX_REMOTE_ZIP="${WSELX_URL:-${WSELX_REMOTE_ZIP:-wselx-sell.zip}}"
XXTL_REMOTE_ZIP="${XXTL_URL:-${XXTL_REMOTE_ZIP:-xxtlonline_panel.zip}}"
DASH_HTTPS_PORT="${DASH_HTTPS_PORT:-0}"   # 0 = ปิดพอร์ตตรง (ปลอดภัยกว่า — เข้าทาง https://โดเมน/panel/); ตั้ง 8777 ถ้าต้องการเปิดเหมือนรุ่นก่อน
DASH_ALLOW_IPS="${DASH_ALLOW_IPS:-}"
XUI_VERSION="${XUI_VERSION:-v3.12.0}"   # 3x-ui รุ่นล่าสุดที่ตรวจแล้ว (8 ธ.ค. 2026) — ติดตั้งแล้วล็อกไว้ ไม่ให้อัปเดต (เปลี่ยนรุ่น: XUI_FORCE=1 XUI_VERSION=vX.Y.Z bash setup.sh ...)
XUI_PORT=2053           # พอร์ตแผง 3x-ui (ฟัง 127.0.0.1 เท่านั้น เข้าผ่าน https://โดเมน/xui/)
XUI_BASE=xui
NODE_MAJOR="${NODE_MAJOR:-22}"
XUI_ALLOW_IPS="${XUI_ALLOW_IPS:-}"
XUI_TOKEN="${XUI_TOKEN:-}"
XUI_UPGRADE=0
XXTL_CONF=/etc/xxtlonline/xxtlonline.conf
INFO_FILE=/root/xxtl-wselx-info.txt
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

say()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[!] %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m[x] %s\033[0m\n' "$*" >&2; exit 1; }

case "${1:-}" in -h|--help) sed -n '2,46p' "$0" 2>/dev/null || true; exit 0 ;; esac
[ "$(id -u)" -eq 0 ] || die "ต้องรันด้วย root — ใช้: sudo bash setup.sh"
command -v apt-get >/dev/null && command -v systemctl >/dev/null || die "รองรับเฉพาะ Ubuntu/Debian (apt + systemd)"
export DEBIAN_FRONTEND=noninteractive
export NEEDRESTART_MODE=a NEEDRESTART_SUSPEND=1   # กัน Ubuntu 22.04+ ถามเรื่องรีสตาร์ทบริการระหว่าง apt

# ถามใช่/ไม่ใช่ (ไม่มี tty หรือ YES=1 = ตอบค่าเริ่มต้นอัตโนมัติ)
ask_yn() {   # ask_yn "คำถาม" [y|n]  → คืน 0 = ใช่, 1 = ไม่
  local q="$1" d="${2:-y}" a="" hint="[Y/n]"
  [ "$d" = n ] && hint="[y/N]"
  [ "${YES:-0}" = 1 ] && return 0
  if [ -r /dev/tty ]; then read -r -p "  $q $hint : " a </dev/tty || a=""; fi
  a="${a:-$d}"
  case "$a" in y|Y|yes|YES|ใช่|ครับ|ค่ะ|คะ|ได้) return 0 ;; *) return 1 ;; esac
}

# ---------- หาและแตกไฟล์ zip ----------
# find_src <ชื่อโฟลเดอร์> <ตัวแปร zip> <pattern> <ไฟล์ยืนยัน> <ชื่อ zip บน GitHub>  → พิมพ์ path ซอร์ส
find_src() {
  local name="$1" zipvar="$2" pattern="$3" marker="$4" remote="${5:-}" zip="" d
  zip="${!zipvar:-}"
  for d in "$HERE/$name" "$PWD/$name"; do
    [ -f "$d/$marker" ] && { echo "$d"; return 0; }
  done
  if [ -z "$zip" ]; then
    zip="$(ls -1t "$HERE"/$pattern "$PWD"/$pattern 2>/dev/null | head -n1 || true)"
  fi
  if [ -z "$zip" ] || [ ! -f "$zip" ]; then
    [ -n "$remote" ] || return 1
    command -v curl >/dev/null || { apt-get update -qq >/dev/null; apt-get install -y -qq curl ca-certificates >/dev/null; }
    local url="$remote"; case "$remote" in http://*|https://*) ;; *) url="$RAW_BASE/$remote" ;; esac
    zip="$WORK/$name.zip"
    echo "ไม่พบ zip ในเครื่อง — ดาวน์โหลด $url" >&2
    curl -fsSL "$url" -o "$zip" || { echo "โหลดไม่สำเร็จ (repo ต้องเป็น public และชื่อไฟล์ต้องตรง) — หรือวาง zip ไว้ข้างสคริปต์" >&2; return 1; }
  fi
  command -v unzip >/dev/null || { apt-get update -qq >/dev/null; apt-get install -y -qq unzip >/dev/null; }
  local out="$WORK/$name"; mkdir -p "$out"
  unzip -oq "$zip" -d "$out"
  if [ -f "$out/$name/$marker" ]; then echo "$out/$name"
  elif [ -f "$out/$marker" ]; then echo "$out"
  else return 1; fi
}


# แก้บั๊กใน install.sh ของ xxtlonline (ทำกับสำเนาชั่วคราวที่แตกออกมา ไม่แตะ zip ต้นฉบับ):
#  1) iptables -D/-F/-X XXT_ACCT ล้มเมื่อเครื่องใหม่ยังไม่มีกฎ → set -e ทำให้สคริปต์หยุดเงียบ ๆ หลัง [2/6]
#  2) เพิ่ม ERR trap ให้บอกบรรทัดที่พังแทนการหยุดเงียบ
patch_xxtl() {
  local d="$1" f
  command -v python3 >/dev/null || { apt-get update -qq >/dev/null; apt-get install -y -qq python3 >/dev/null; }
  for f in "$d/install.sh" "$d/uninstall.sh"; do
    [ -f "$f" ] || continue
    python3 -I - "$f" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding="utf-8").read(); o = s
s = re.sub(r'(iptables -w -[DFX] [A-Za-z_ -]*?XXT_ACCT 2>/dev/null)(?! \|\| true);', r'\1 || true;', s)
if p.endswith("install.sh") and "install.sh หยุดที่บรรทัด" not in s:
    s = s.replace("set -euo pipefail\n",
        "set -Eeuo pipefail\ntrap 'rc=$?; echo \"[x] install.sh หยุดที่บรรทัด $LINENO (รหัส $rc): $BASH_COMMAND\" >&2' ERR\n", 1)
if s != o:
    open(p, "w", encoding="utf-8").write(s)
PY
  done
}

# ปลดล็อกไฟล์ 3x-ui (ก่อนอัปเกรด/ถอนการติดตั้ง — chattr +i ทำให้เขียนทับ/ลบไม่ได้)
xui_unlock() { chattr -i /usr/local/x-ui/x-ui /usr/local/x-ui/x-ui.sh /usr/bin/x-ui 2>/dev/null || true; }
# ล็อกเวอร์ชัน 3x-ui: (1) ปิดคำสั่งอัปเดตใน x-ui.sh / คำสั่ง x-ui  (2) chattr +i กันไฟล์โปรแกรมถูกเขียนทับ
# ปลดล็อก (ถ้าต้องการอัปเดตเอง): chattr -i /usr/local/x-ui/x-ui /usr/local/x-ui/x-ui.sh /usr/bin/x-ui
xui_lock() {
  local f
  command -v python3 >/dev/null || return 0
  for f in /usr/local/x-ui/x-ui.sh /usr/bin/x-ui; do
    [ -f "$f" ] || continue
    chattr -i "$f" 2>/dev/null || true
    python3 -I - "$f" "$XUI_VERSION" <<'PY'
import sys, re
p, ver = sys.argv[1], sys.argv[2]
s = open(p, encoding="utf-8", errors="surrogateescape").read()
if "__locked()" not in s:
    def stub(m):
        n = m.group(1)
        return ('%s() {\n    echo "3x-ui ถูกล็อกไว้ที่ %s — ไม่อนุญาตให้อัปเดต (ปลดล็อก: chattr -i /usr/local/x-ui/x-ui /usr/local/x-ui/x-ui.sh /usr/bin/x-ui)"\n    return 1\n}\n%s__locked() {' % (n, ver, n))
    n = re.sub(r'^(update|update_menu|update_shell|update_dev|legacy_version)\(\) \{', stub, s, flags=re.M)
    if n != s:
        open(p, "w", encoding="utf-8", errors="surrogateescape").write(n)
PY
  done
  echo "$XUI_VERSION" > /usr/local/x-ui/.pinned-version
  chattr +i /usr/local/x-ui/x-ui /usr/local/x-ui/x-ui.sh /usr/bin/x-ui 2>/dev/null || true
}

# ---------- ถอนการติดตั้ง:  sudo bash setup.sh --uninstall   (PURGE=1 = ลบข้อมูลทั้งหมดด้วย) ----------
do_uninstall() {
  local PURGE="${PURGE:-0}" s f u c
  say "ถอนการติดตั้ง wselx + xxtlonline + 3x-ui"
  if [ "$PURGE" = 1 ]; then
    warn "PURGE=1 — จะลบข้อมูลทั้งหมด: ฐานข้อมูลร้านค้า, .env (DATA_KEY), บัญชี VPN, 3x-ui, ไฟล์สำรองรหัส — ย้อนกลับไม่ได้ (สำรองก่อน)"
    if [ "${YES:-0}" != 1 ] && [ -r /dev/tty ]; then
      read -r -p "  พิมพ์ DELETE เพื่อยืนยัน: " c </dev/tty || c=""
      [ "$c" = DELETE ] || { echo "ยกเลิก"; exit 0; }
    fi
  else
    ask_yn "ถอนบริการทั้งหมด (เก็บข้อมูล/ฐานข้อมูล/บัญชีไว้ — ใส่ PURGE=1 ถ้าต้องการลบ) ยืนยันไหม?" n || { echo "ยกเลิก"; exit 0; }
  fi

  # ข้อมูลที่ต้องลบก่อนเอาโปรแกรมออก (ต้องใช้ xxtlonline-tune / รายชื่อ user)
  if [ "$PURGE" = 1 ]; then
    [ ! -x /usr/local/bin/xxtlonline-tune ] || /usr/local/bin/xxtlonline-tune --remove || true
    if [ -d /etc/xxtlonline/exp ]; then
      for f in /etc/xxtlonline/exp/*; do
        [ -f "$f" ] || continue
        u="$(basename "$f")"; pkill -KILL -u "$u" 2>/dev/null || true; userdel -f "$u" 2>/dev/null && echo "ลบ user VPN $u" || true
      done
    fi
  fi

  # wselx
  systemctl disable --now wselx-updater.path wselx-updater.service wselx >/dev/null 2>&1 || true
  rm -f /etc/systemd/system/wselx.service /etc/systemd/system/wselx-updater.service /etc/systemd/system/wselx-updater.path \
        /etc/cron.d/wselx-backup /usr/local/bin/wselx-backup /usr/local/bin/wselx-menu
  if [ "$(readlink /usr/local/bin/menu 2>/dev/null)" = "/usr/local/bin/wselx-menu" ]; then rm -f /usr/local/bin/menu; fi
  rm -rf /var/lib/wselx-update /run/wselx-menu.run

  # 3x-ui (ต้องปลด chattr +i ก่อน ไม่งั้นลบไม่ได้)
  xui_unlock
  systemctl disable --now x-ui >/dev/null 2>&1 || true
  rm -f /etc/systemd/system/x-ui.service /usr/bin/x-ui
  rm -rf /usr/local/x-ui

  # xxtlonline
  for s in xxtlonline-acct xxtlonline-dash xxtlonline-ws xxtlonline-udpgw xxtlonline-dropbear; do
    systemctl disable --now "$s" >/dev/null 2>&1 || true
    rm -f "/etc/systemd/system/$s.service"
  done
  rm -f /usr/local/bin/xxtlonline /usr/local/bin/xxtlonline-ws /usr/local/bin/xxtlonline-acct /usr/local/bin/xxtlonline-https \
        /usr/local/bin/xxtlonline-tune /etc/cron.d/xxtlonline
  rm -rf /opt/xxtlonline-dash
  if command -v iptables >/dev/null 2>&1; then iptables -w -D OUTPUT -j XXT_ACCT 2>/dev/null || true; iptables -w -F XXT_ACCT 2>/dev/null || true; iptables -w -X XXT_ACCT 2>/dev/null || true; fi

  # nginx + ต่ออายุใบรับรอง
  rm -f /etc/nginx/conf.d/wselx-xxtl.conf /etc/nginx/conf.d/xxtl-dash-port.conf /etc/cron.d/xxtl-certbot-renew
  if systemctl is-active --quiet nginx 2>/dev/null; then nginx -t >/dev/null 2>&1 && systemctl reload nginx || true; fi
  # ถอน hook ที่สั่งหยุด/เปิด xxtlonline-ws ออกจาก certbot (ไม่งั้นต่ออายุจะล้มเพราะไม่มี service นี้แล้ว) และคืน certbot.timer
  for f in /etc/letsencrypt/renewal/*.conf; do
    [ -f "$f" ] || continue
    sed -i '/^pre_hook = systemctl stop xxtlonline-ws/d; /^post_hook = systemctl start xxtlonline-ws/d' "$f" || true
  done
  systemctl enable --now certbot.timer >/dev/null 2>&1 || true
  systemctl daemon-reload

  if [ "$PURGE" = 1 ]; then
    (cd / && runuser -u postgres -- psql -qc "DROP DATABASE IF EXISTS wselx" -c "DROP ROLE IF EXISTS wselx") 2>/dev/null || true
    userdel wselx 2>/dev/null || true
    rm -rf /opt/wselx /opt/wselx-src /etc/xxtlonline /etc/x-ui /var/backups/wselx "$INFO_FILE" /var/log/wselx-backup.log
    say "ถอนการติดตั้งและลบข้อมูลทั้งหมดแล้ว ✅"
    echo "  เหลือ (ลบเองถ้าต้องการ): ใบรับรอง → certbot delete --cert-name <โดเมน> | แพ็กเกจ → apt remove nginx certbot postgresql nodejs dropbear-bin"
  else
    say "ถอนบริการแล้ว ✅ (ข้อมูลยังอยู่)"
    echo "  เก็บไว้: /opt/wselx (.env + DATA_KEY), ฐานข้อมูล wselx, /etc/xxtlonline (บัญชี VPN), /etc/x-ui, $INFO_FILE"
    echo "  ลบข้อมูลทั้งหมด: sudo PURGE=1 bash setup.sh --uninstall"
  fi
  echo "  ufw ไม่ถูกแก้ไข — ปิดพอร์ตที่ไม่ใช้เอง: ufw delete allow 80/tcp ฯลฯ"
}
case "${1:-}" in --uninstall|uninstall) do_uninstall; exit 0 ;; esac
# ---------- 0) เลือกว่าจะติดตั้งอะไร ----------
MODE="${MODE:-}"
if [ -z "$MODE" ] && [ -r /dev/tty ]; then
  echo
  echo "  จะติดตั้งอะไร?"
  echo "    1) ทั้งสองอย่าง — ติดตั้งแดชบอร์ด VPN (panel) ก่อน แล้วถามอีกครั้งก่อนติดตั้งร้านค้าต่อ"
  echo "    2) เฉพาะแดชบอร์ด VPN (panel)"
  echo "    3) เฉพาะร้านค้า (wselx)"
  read -r -p "  เลือก 1 / 2 / 3 [1]: " MODE </dev/tty || true
fi
case "${MODE:-1}" in
  1|both|all|"") INSTALL_PANEL=1; INSTALL_SHOP=1 ;;
  2|panel)       INSTALL_PANEL=1; INSTALL_SHOP=0 ;;
  3|shop)        INSTALL_PANEL=0; INSTALL_SHOP=1 ;;
  *) die "MODE ไม่ถูกต้อง: '$MODE' (ใช้ 1, 2 หรือ 3)" ;;
esac
XXT_KEY=""; XUI_OK=0; XUI_PASS_ENV=""; CERT_OK=0; DASH_PORT_OK=0; FAIL=0; SHOP_DECLINED=0
# ---------- 1) ถามโดเมน (ข้อเดียว) ----------
DOMAIN="${DOMAIN:-}"
[ -n "$DOMAIN" ] || DOMAIN="${1:-}"
if [ -z "$DOMAIN" ]; then
  [ -r /dev/tty ] || die "ระบุโดเมน เช่น: sudo bash setup.sh shop.example.com"
  echo
  echo "  โดเมนนี้ใช้ทั้งร้านค้า (https://โดเมน) แดชบอร์ด (https://โดเมน/panel/) และเป็น Address ในแอป VPN"
  echo "  ต้องตั้ง A record ชี้มาที่ IP เครื่องนี้ก่อน (ถ้าใช้ Cloudflare ให้ปิดเมฆส้ม = DNS only)"
  read -r -p "  โดเมนของคุณ เช่น shop.example.com : " DOMAIN </dev/tty || true
fi
DOMAIN="$(echo "$DOMAIN" | tr 'A-Z' 'a-z' | sed 's|^https\?://||; s|/.*$||; s|[[:space:]]||g')"
[[ "$DOMAIN" =~ ^[a-z0-9]([a-z0-9.-]*[a-z0-9])?\.[a-z]{2,}$ ]] || die "รูปแบบโดเมนไม่ถูกต้อง: '$DOMAIN'"
EMAIL="${EMAIL:-}"

command -v curl >/dev/null || { apt-get update -qq; apt-get install -y -qq curl ca-certificates >/dev/null; }
IP="$(curl -s4 --max-time 6 https://api.ipify.org 2>/dev/null || hostname -I | awk '{print $1}')"
if [ "${SKIP_DNS_CHECK:-0}" != 1 ]; then
  DNS="$(getent ahostsv4 "$DOMAIN" | awk '{print $1; exit}' || true)"
  [ "$DNS" = "$IP" ] || die "DNS ของ $DOMAIN ชี้ไปที่ '${DNS:-ไม่พบ}' แต่เครื่องนี้คือ $IP — ตั้ง A record ให้ถูก (Cloudflare ให้ปิดเมฆส้ม) แล้วรันใหม่"
fi

# ---------- 2) บัญชีแอดมินชุดเดียว ----------
OLD_USER=""; OLD_PW=""
if [ -f "$INFO_FILE" ]; then
  OLD_USER="$(awk -F': *' '/ชื่อผู้ใช้/{print $2; exit}' "$INFO_FILE" 2>/dev/null || true)"
  OLD_PW="$(awk -F': *' '/รหัสผ่าน/{print $2; exit}' "$INFO_FILE" 2>/dev/null || true)"
  case "$OLD_PW" in "("*|"") OLD_PW="" ;; esac
  [[ "$OLD_USER" =~ ^[A-Za-z0-9_.-]{3,30}$ ]] || OLD_USER=""
fi
ADMIN_USERNAME="${ADMIN_USERNAME:-${2:-}}"
ADMIN_PASSWORD="${ADMIN_PASSWORD:-${3:-}}"
[ -n "$ADMIN_USERNAME" ] || ADMIN_USERNAME="$OLD_USER"
if [ -z "$ADMIN_USERNAME" ] && [ -r /dev/tty ]; then
  read -r -p "  ชื่อผู้ใช้แอดมิน (ใช้ร่วมทุกระบบ) [admin]: " ADMIN_USERNAME </dev/tty || true
fi
ADMIN_USERNAME="${ADMIN_USERNAME:-admin}"
[[ "$ADMIN_USERNAME" =~ ^[A-Za-z0-9_.-]{3,30}$ ]] || die "ADMIN_USERNAME ไม่ถูกต้อง (3-30 ตัว a-z 0-9 _ . -)"
FRESH_SHOP=0; if [ "$INSTALL_SHOP" = 1 ] && [ ! -f "$APP_DIR/.env" ]; then FRESH_SHOP=1; fi
FRESH_DASH=0; if [ "$INSTALL_PANEL" = 1 ] && [ ! -f /etc/xxtlonline/dashboard.json ]; then FRESH_DASH=1; fi
FRESH_XUI=0;  if [ "$INSTALL_PANEL" = 1 ] && [ "${SKIP_3XUI:-0}" != 1 ] && [ ! -x /usr/local/x-ui/x-ui ]; then FRESH_XUI=1; fi
XUI_PASSWORD="${XUI_PASSWORD:-}"
XUI_OLD_PW="$(awk -F': *' '/3x-ui Password/{print $2; exit}' "$INFO_FILE" 2>/dev/null || true)"
case "$XUI_OLD_PW" in "("*) XUI_OLD_PW="" ;; esac
if [ "$FRESH_XUI" = 1 ]; then
  [ -n "$XUI_PASSWORD" ] || XUI_PASSWORD="$(openssl rand -hex 10)"
  [[ "$XUI_PASSWORD" =~ ^[A-Za-z0-9\!@%^*_+=.,-]{8,}$ ]] || die "XUI_PASSWORD ไม่ถูกต้อง (อย่างน้อย 8 ตัว ใช้ a-z A-Z 0-9 !@%^*_+=.,-)"
fi
PW_NOTE="(ใช้รหัสเดิมของการติดตั้งก่อนหน้า)"
if [ "$FRESH_SHOP" = 1 ] || [ "$FRESH_DASH" = 1 ] || [ "$FRESH_XUI" = 1 ]; then
  if [ -z "$ADMIN_PASSWORD" ] && [ -n "$OLD_PW" ]; then
    ADMIN_PASSWORD="$OLD_PW"; echo "   ใช้รหัสแอดมินชุดเดิมจากการติดตั้งก่อนหน้า (ร้านค้า/แดชบอร์ดใช้รหัสเดียวกัน)"
  fi
  if [ -z "$ADMIN_PASSWORD" ] && [ -r /dev/tty ]; then
    while :; do
      read -rs -p "  รหัสผ่านแอดมิน อย่างน้อย 8 ตัว (กด Enter = สุ่มให้): " P1 </dev/tty || true; echo
      [ -z "$P1" ] && break
      if [ "${#P1}" -lt 8 ]; then warn "สั้นกว่า 8 ตัว ลองใหม่"; continue; fi
      if [[ "$P1" =~ [^A-Za-z0-9\!@%^*_+=.,-] ]]; then warn "ใช้ได้เฉพาะ a-z A-Z 0-9 และ !@%^*_+=.,- (ไม่ใช้เว้นวรรค ' \" \\ \$ \`)"; continue; fi
      read -rs -p "  ยืนยันรหัสผ่านอีกครั้ง: " P2 </dev/tty || true; echo
      [ "$P1" = "$P2" ] && { ADMIN_PASSWORD="$P1"; break; } || warn "สองครั้งไม่ตรงกัน ลองใหม่"
    done
  fi
  [[ -z "$ADMIN_PASSWORD" || "$ADMIN_PASSWORD" =~ ^[A-Za-z0-9\!@%^*_+=.,-]+$ ]] || die "ADMIN_PASSWORD มีอักขระที่ไม่รองรับ (ใช้ a-z A-Z 0-9 !@%^*_+=.,-)"
  ADMIN_PASSWORD="${ADMIN_PASSWORD:-$(openssl rand -hex 10)}"
  [ "${#ADMIN_PASSWORD}" -ge 8 ] || die "ADMIN_PASSWORD ต้องยาวอย่างน้อย 8 ตัว"
  PW_NOTE="$ADMIN_PASSWORD"
  if { [ "$INSTALL_SHOP" = 1 ] && [ "$FRESH_SHOP" = 0 ]; } || { [ "$INSTALL_PANEL" = 1 ] && [ "$FRESH_DASH" = 0 ]; }; then
    warn "บางระบบติดตั้งไว้แล้ว — รหัสใหม่นี้ใช้กับระบบที่ติดตั้งใหม่รอบนี้เท่านั้น (ระบบเดิมใช้รหัสเดิม)"
  fi
else
  ADMIN_PASSWORD=""   # ติดตั้งซ้ำ = อัปเดต ไม่แตะรหัสเดิม
fi

# ---------- 2.5) กันพอร์ต 22 (SSH ของเครื่อง) ไม่ให้ถูกบล็อก ----------
if command -v ufw >/dev/null && ufw status 2>/dev/null | grep -q "Status: active"; then ufw allow 22/tcp >/dev/null 2>&1 || true; fi

if [ -z "$ADMIN_PASSWORD" ] && [ -n "$OLD_PW" ]; then PW_NOTE="$OLD_PW"; fi
XUI_PW_NOTE="${XUI_PASSWORD:-$XUI_OLD_PW}"; [ -n "$XUI_PW_NOTE" ] || XUI_PW_NOTE="(ตามที่ตั้งไว้เดิม)"
say "เริ่มติดตั้งสำหรับ $DOMAIN (IP $IP)"

# ---------- 3) ซอร์สโค้ด (หาไฟล์ที่ต้องใช้ก่อน จะได้ไม่ติดตั้งครึ่งทางแล้วค่อยพบว่าไม่มีไฟล์) ----------
XXTL_DIR=""; WSELX_DIR=""
if [ "$INSTALL_PANEL" = 1 ]; then
  XXTL_DIR="$(find_src xxtlonline XXTL_ZIP 'xxtlonline*.zip' install.sh "$XXTL_REMOTE_ZIP")" \
    || die "หา/โหลด xxtlonline ไม่สำเร็จ — วาง xxtlonline_panel.zip ไว้ข้างสคริปต์ หรือตั้ง XXTL_ZIP=/path/file.zip"
  # ถ้าเป็นโฟลเดอร์ที่วางไว้เอง ให้ทำสำเนาก่อนแก้ จะได้ไม่แตะของเดิม
  case "$XXTL_DIR" in "$WORK"/*) ;; *) rm -rf "$WORK/xxtl-copy"; cp -a "$XXTL_DIR" "$WORK/xxtl-copy"; XXTL_DIR="$WORK/xxtl-copy" ;; esac
  patch_xxtl "$XXTL_DIR"
  echo "xxtlonline: $XXTL_DIR"
fi
if [ "$INSTALL_SHOP" = 1 ]; then
  WSELX_DIR="$(find_src wselx WSELX_ZIP 'wselx*.zip' server.js "$WSELX_REMOTE_ZIP")" \
    || die "หา/โหลด wselx ไม่สำเร็จ — วาง wselx-sell.zip ไว้ข้างสคริปต์ หรือตั้ง WSELX_ZIP=/path/file.zip"
  echo "wselx     : $WSELX_DIR"
fi

install_panel() {
if [ "$INSTALL_SHOP" = 1 ] || [ -f "$APP_DIR/.env" ]; then ROOT_DIRECTIVE='proxy_pass http://127.0.0.1:3000;'; else ROOT_DIRECTIVE='return 302 /panel/;'; fi

# ---------- 4) xxtlonline (ติดตั้งด้วย install.sh ของ zip) ----------
# พอร์ต 80 ต้องว่างสำหรับ xxtlonline-ws — ถ้า nginx/apache2 ที่ติดมากับเครื่องจับอยู่ ให้ปิดก่อน
if ! systemctl is-active --quiet xxtlonline-ws 2>/dev/null && ss -ltn 'sport = :80' 2>/dev/null | grep -q LISTEN; then
  for svc in nginx apache2; do
    if systemctl is-active --quiet "$svc" 2>/dev/null; then warn "พอร์ต 80 ถูก $svc ใช้อยู่ — หยุดและปิดชั่วคราวให้ VPN ใช้พอร์ต 80 (nginx จะถูกตั้งใหม่ให้ฟังพอร์ต 443 ภายหลัง)"; systemctl stop "$svc"; systemctl disable "$svc" >/dev/null 2>&1 || true; fi
  done
  ss -ltn 'sport = :80' | grep -q LISTEN && die "พอร์ต 80 ยังถูกโปรแกรมอื่นใช้อยู่ (ดู: ss -ltnp | grep :80) — ปิดโปรแกรมนั้นแล้วรันใหม่"
fi
say "ติดตั้ง xxtlonline"
XXTLONLINE_DASH_USER="$ADMIN_USERNAME" XXTLONLINE_DASH_PASSWORD="$ADMIN_PASSWORD" \
  bash "$XXTL_DIR/install.sh" --yes \
  || die "ติดตั้ง xxtlonline ไม่สำเร็จ (ดูข้อความด้านบน) — แก้แล้วรัน setup.sh ซ้ำได้"
echo; echo "xxtlonline ติดตั้งเสร็จ — ต่อด้วยตั้งค่าเว็บ/HTTPS/ร้านค้า (ยังไม่จบ อย่าเพิ่งปิดหน้าจอ)"
systemctl is-active --quiet xxtlonline-dash || die "แดชบอร์ด xxtlonline ไม่ทำงาน (ดู: journalctl -u xxtlonline-dash -n 30)"
systemctl is-active --quiet xxtlonline-ws   || die "xxtlonline-ws ไม่ทำงาน (ดู: journalctl -u xxtlonline-ws -n 30)"

# ให้แดชบอร์ดรู้จักโดเมนและทำงานใต้ /panel (ไฟล์ตั้งค่านอก zip — วิธีเดียวกับ xxtlonline-https)
printf 'XXTLONLINE_DASH_DOMAIN=%s\nXXTLONLINE_DASH_BASE=/panel\n' "$DOMAIN" > /etc/xxtlonline/dashboard.env
chmod 600 /etc/xxtlonline/dashboard.env
systemctl restart xxtlonline-dash

# ---------- 5) nginx (พอร์ต 443 เท่านั้น — พอร์ต 80 เป็นของ xxtlonline-ws) ----------
say "เตรียม nginx + certbot"
apt-get update -qq
# กัน nginx ที่เพิ่งติดตั้งเปิดขึ้นมาแย่งพอร์ต 80 จาก VPN
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod +x /usr/sbin/policy-rc.d
apt-get install -y -qq nginx certbot git openssl unzip ca-certificates >/dev/null
rm -f /usr/sbin/policy-rc.d
systemctl stop nginx 2>/dev/null || true
rm -f /etc/nginx/sites-enabled/default /etc/nginx/sites-enabled/wselx /etc/nginx/conf.d/default.conf /etc/nginx/conf.d/xxtlonline-dash.conf
mkdir -p /etc/xxtlonline/ssl /etc/letsencrypt/renewal-hooks/deploy
rm -f /etc/letsencrypt/renewal-hooks/deploy/xxtlonline-ws.sh   # hook ของสคริปต์เวอร์ชันเก่า (สั่ง HUP ตัด VPN) ไม่ใช้แล้ว

# ---------- 6) 3x-ui (โหลด release ตรง ไม่ผ่านสคริปต์ติดตั้งแบบถามตอบ) ----------
XUI_OK=0; XUI_PASS_ENV=""
if [ "${SKIP_3XUI:-0}" = 1 ]; then
  echo "ข้าม 3x-ui (SKIP_3XUI=1)"
elif [ -x /usr/local/x-ui/x-ui ] && [ "${XUI_FORCE:-0}" != 1 ]; then
  echo "พบ 3x-ui เดิม — ไม่แตะค่าเดิม"; XUI_OK=1
  [ "$(cat /usr/local/x-ui/.pinned-version 2>/dev/null)" = "$XUI_VERSION" ] || warn "3x-ui เดิมไม่ได้ล็อกที่ $XUI_VERSION — ถ้าต้องการอัปเกรดและล็อก รัน: XUI_FORCE=1 bash setup.sh <โดเมน> (เก็บบัญชี/inbound เดิม)"
else
  say "ติดตั้ง 3x-ui $XUI_VERSION (ล็อกเวอร์ชัน ไม่ให้อัปเดต)"
  if [ -x /usr/local/x-ui/x-ui ]; then   # มาถึงตรงนี้ทั้งที่มีอยู่แล้ว = XUI_FORCE=1 (อัปเกรดทับ)
    XUI_UPGRADE=1
    warn "XUI_FORCE=1 — ติดตั้งทับ 3x-ui เป็น $XUI_VERSION (เก็บบัญชี/inbound เดิม สำรองไว้ที่ /etc/x-ui.bak-*)"
    cp -a /etc/x-ui "/etc/x-ui.bak-$(date +%F-%H%M%S)" 2>/dev/null || true
    xui_unlock; systemctl stop x-ui 2>/dev/null || true
  fi
  case "$(uname -m)" in x86_64|amd64) XA=amd64 ;; aarch64|arm64) XA=arm64 ;; *) XA="" ;; esac
  if [ -z "$XA" ]; then warn "สถาปัตยกรรม $(uname -m) ไม่รองรับในสคริปต์ — ข้าม 3x-ui"
  elif curl -fsSL --retry 3 --max-time 180 -o "$WORK/xui.tgz" "https://github.com/MHSanaei/3x-ui/releases/download/$XUI_VERSION/x-ui-linux-$XA.tar.gz" \
       && tar -xzf "$WORK/xui.tgz" -C /usr/local && [ -f /usr/local/x-ui/x-ui ]; then
    cd /usr/local/x-ui
    chmod +x x-ui x-ui.sh bin/xray-linux-* bin/mtg-linux-* 2>/dev/null || true
    cp -f x-ui.sh /usr/bin/x-ui; chmod +x /usr/bin/x-ui
    cp -f x-ui.service.debian /etc/systemd/system/x-ui.service 2>/dev/null || cp -f x-ui.service /etc/systemd/system/x-ui.service
    cd /
    [ "$XUI_UPGRADE" = 1 ] || /usr/local/x-ui/x-ui setting -username "$ADMIN_USERNAME" -password "$XUI_PASSWORD" -port "$XUI_PORT" -webBasePath "$XUI_BASE" >/dev/null 2>&1 \
      || warn "ตั้งค่า 3x-ui อัตโนมัติไม่สำเร็จ — ตั้งเองด้วยคำสั่ง x-ui"
    [ "$XUI_UPGRADE" = 1 ] || /usr/local/x-ui/x-ui setting -listenIP 127.0.0.1 >/dev/null 2>&1 \
      || warn "3x-ui รุ่นนี้ไม่รองรับ -listenIP — แผงอาจเปิดที่พอร์ต $XUI_PORT ตรง ๆ (ufw บล็อกไว้ให้ ถ้าเปิดใช้งาน)"
    /usr/local/x-ui/x-ui migrate >/dev/null 2>&1 || true
    systemctl daemon-reload; systemctl enable x-ui >/dev/null 2>&1; systemctl restart x-ui
    sleep 2
    if systemctl is-active --quiet x-ui; then XUI_OK=1; [ "$XUI_UPGRADE" = 1 ] || XUI_PASS_ENV="$XUI_PASSWORD"; xui_lock; else journalctl -u x-ui -n 15 --no-pager || true; warn "3x-ui ไม่ขึ้น — ดู log ด้านบน"; fi
  else
    warn "โหลด 3x-ui ไม่สำเร็จ (ต้องเข้า github.com ได้) — ข้ามไปก่อน รันสคริปต์ซ้ำเมื่อพร้อม"
  fi
fi

# ---------- 7) ใบรับรอง HTTPS (standalone: หยุด xxtlonline-ws ชั่วคราวตอนขอ/ต่ออายุ เพราะพอร์ต 80 เป็นของ VPN) ----------
say "ขอใบรับรอง HTTPS (หยุด VPN ชั่วคราวไม่กี่วินาที)"
CB_MAIL=(--register-unsafely-without-email); [ -n "$EMAIL" ] && CB_MAIL=(-m "$EMAIL")
CB_EXTRA=()
LE_DIR="/etc/letsencrypt/live/$DOMAIN"
RENEW_CONF="/etc/letsencrypt/renewal/$DOMAIN.conf"
CERT_OK=0
if [ -f "$RENEW_CONF" ] && [ -s "$LE_DIR/fullchain.pem" ] && grep -q 'pre_hook = systemctl stop xxtlonline-ws' "$RENEW_CONF"; then
  CERT_OK=1
else
  # เคยออกด้วยวิธีอื่น → ออกใหม่ให้ต่ออายุอัตโนมัติโดยหยุด/เปิด VPN เอง
  [ -f "$RENEW_CONF" ] && CB_EXTRA=(--cert-name "$DOMAIN" --force-renewal)
  if certbot certonly --standalone -d "$DOMAIN" --non-interactive --agree-tos "${CB_MAIL[@]}" "${CB_EXTRA[@]}" \
       --pre-hook "systemctl stop xxtlonline-ws" \
       --post-hook "systemctl start xxtlonline-ws" \
       --deploy-hook "systemctl try-reload-or-restart nginx"; then
    CERT_OK=1
  fi
  systemctl start xxtlonline-ws 2>/dev/null || true
fi
if [ "$CERT_OK" = 1 ]; then
  SSL_CRT="$LE_DIR/fullchain.pem"; SSL_KEY="$LE_DIR/privkey.pem"
else
  warn "ขอใบรับรอง HTTPS ไม่สำเร็จ — ใช้ self-signed ชั่วคราว (เบราว์เซอร์จะเตือน)"
  warn "ตรวจ DNS/พอร์ต 80 เปิดจากภายนอก แล้วรันสคริปต์นี้ซ้ำ (ไม่กระทบข้อมูลเดิม)"
  [ -s /etc/xxtlonline/ssl/cert.pem ] || openssl req -x509 -nodes -newkey rsa:2048 -days 365 \
    -keyout /etc/xxtlonline/ssl/key.pem -out /etc/xxtlonline/ssl/cert.pem -subj "/CN=$DOMAIN" >/dev/null 2>&1
  chmod 600 /etc/xxtlonline/ssl/key.pem
  SSL_CRT=/etc/xxtlonline/ssl/cert.pem; SSL_KEY=/etc/xxtlonline/ssl/key.pem
fi

# ต่ออายุใบรับรองเวลาคงที่ตี 4 แทน certbot.timer (ที่รันเวลาสุ่มทั้งวัน) — ตอนต่ออายุจริง (เหลือ <30 วัน) VPN จะหลุดไม่กี่วินาที
if [ "$CERT_OK" = 1 ]; then
  systemctl disable --now certbot.timer >/dev/null 2>&1 || true
  printf '%s\n' "0 4 * * * root $(command -v certbot) renew --quiet" > /etc/cron.d/xxtl-certbot-renew
  chmod 644 /etc/cron.d/xxtl-certbot-renew
  echo "ตั้งต่ออายุใบรับรองอัตโนมัติ: ทุกวัน 04:00 (ตรวจ: sudo certbot renew --dry-run — VPN จะหลุดสั้น ๆ ระหว่างทดสอบ)"
fi
# ---------- 8) ตั้งค่า nginx ----------
XUI_ACL=""
if [ -n "$XUI_ALLOW_IPS" ]; then
  IFS=',' read -ra _ips <<<"$XUI_ALLOW_IPS"
  for _ip in "${_ips[@]}"; do
    _ip="${_ip//[[:space:]]/}"
    [[ "$_ip" =~ ^[0-9A-Fa-f:.]+(/[0-9]{1,3})?$ ]] || die "XUI_ALLOW_IPS มีค่าไม่ถูกต้อง: '$_ip'"
    XUI_ACL+="        allow ${_ip};"$'\n'
  done
  XUI_ACL+="        deny all;"$'\n'
  echo "จำกัด /xui/ ให้เข้าได้เฉพาะ: $XUI_ALLOW_IPS"
fi
DASH_ACL=""
if [ -n "$DASH_ALLOW_IPS" ]; then
  IFS=',' read -ra _dips <<<"$DASH_ALLOW_IPS"
  for _ip in "${_dips[@]}"; do
    _ip="${_ip//[[:space:]]/}"
    [[ "$_ip" =~ ^[0-9A-Fa-f:.]+(/[0-9]{1,3})?$ ]] || die "DASH_ALLOW_IPS มีค่าไม่ถูกต้อง: '$_ip'"
    DASH_ACL+="        allow ${_ip};"$'\n'
  done
  DASH_ACL+="        allow 127.0.0.1;"$'\n'"        deny all;"$'\n'
  echo "จำกัดแดชบอร์ดให้เข้าได้เฉพาะ: $DASH_ALLOW_IPS"
fi
cat > /etc/nginx/conf.d/wselx-xxtl.conf <<NGX
# สร้างโดย setup.sh — ฟังพอร์ต 443 เท่านั้น (พอร์ต 80 เป็นของ xxtlonline-ws)
server {
    listen 443 ssl;
    listen [::]:443 ssl;
    server_name ${DOMAIN};
    ssl_certificate     ${SSL_CRT};
    ssl_certificate_key ${SSL_KEY};
    ssl_protocols       TLSv1.2 TLSv1.3;
    client_max_body_size 15m;

    # แดชบอร์ด xxtlonline อยู่ที่ /panel/
    location = /panel { return 301 /panel/; }
    location /panel/ {
${DASH_ACL}
        client_max_body_size 8k;
        proxy_pass http://127.0.0.1:8088/;
        proxy_http_version 1.1;
        proxy_set_header Host              \$host;
        proxy_set_header X-Real-IP         \$remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_read_timeout 30s;
        add_header Strict-Transport-Security "max-age=31536000" always;
    }

    # แผง 3x-ui (webBasePath = /${XUI_BASE}/)
    location = /${XUI_BASE} { return 301 /${XUI_BASE}/; }
    location /${XUI_BASE}/ {
${XUI_ACL}
        client_max_body_size 8m;
        proxy_pass http://127.0.0.1:${XUI_PORT};
        proxy_http_version 1.1;
        proxy_set_header Host              \$host;
        proxy_set_header X-Real-IP         \$remote_addr;
        proxy_set_header X-Forwarded-For   \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
        proxy_read_timeout 60s;
    }

    # หน้าแรก: ร้านค้า wselx (ถ้ายังไม่ได้ติดตั้งร้านค้า จะเด้งไปแดชบอร์ด)
    location / {
        ${ROOT_DIRECTIVE}
        proxy_set_header Host              \$host;
        proxy_set_header X-Real-IP         \$remote_addr;
        proxy_set_header X-Forwarded-For   \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto https;
    }
}
NGX

# แดชบอร์ดที่ https://โดเมน:$DASH_HTTPS_PORT (ใช้เมื่อได้ใบรับรองจริงเท่านั้น)
DASH_PORT_OK=0
rm -f /etc/nginx/conf.d/xxtl-dash-port.conf
if [ "$CERT_OK" = 1 ] && [ "$DASH_HTTPS_PORT" != 0 ]; then
  cat > /etc/nginx/conf.d/xxtl-dash-port.conf <<NGX
server {
    listen ${DASH_HTTPS_PORT} ssl;
    listen [::]:${DASH_HTTPS_PORT} ssl;
    server_name ${DOMAIN};
    ssl_certificate     ${SSL_CRT};
    ssl_certificate_key ${SSL_KEY};
    ssl_protocols       TLSv1.2 TLSv1.3;
    add_header Strict-Transport-Security "max-age=31536000" always;
    client_max_body_size 8k;
${DASH_ACL}
    location / {
        proxy_pass http://127.0.0.1:8088;
        proxy_http_version 1.1;
        proxy_set_header Host              \$host;
        proxy_set_header X-Real-IP         \$remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_cookie_path /panel /;
        proxy_read_timeout 30s;
    }
}
NGX
  DASH_PORT_OK=1
fi
nginx -t || die "ค่า nginx ไม่ถูกต้อง (ดูข้อความด้านบน)"
systemctl enable nginx >/dev/null 2>&1 || true
systemctl restart nginx || die "nginx ไม่ขึ้น (ตรวจพอร์ต 443/${DASH_HTTPS_PORT} ว่าไม่ถูกใช้: ss -ltnp)"

if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 80/tcp >/dev/null || true; ufw allow 443/tcp >/dev/null || true
  [ "$DASH_PORT_OK" != 1 ] || ufw allow "$DASH_HTTPS_PORT"/tcp >/dev/null || true
  [ "$DASH_PORT_OK" = 1 ] || ufw delete allow 8777/tcp >/dev/null 2>&1 || true   # ปิดพอร์ตตรงรุ่นเก่า (ถ้าเคยเปิดไว้)
fi
}

ensure_node() {   # Node 20 หมดอายุสนับสนุนแล้ว (30 เม.ย. 2026) → ใช้ NODE_MAJOR (ค่าเริ่มต้น 22) ถ้าเครื่องมีรุ่นต่ำกว่า
  local cur=0
  if command -v node >/dev/null; then cur="$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)"; fi
  if [ "$cur" -lt "$NODE_MAJOR" ]; then
    say "ติดตั้ง Node.js $NODE_MAJOR (เครื่องมี: $([ "$cur" = 0 ] && echo ไม่มี || echo "v$cur"))"
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash -
    apt-get install -y -qq nodejs >/dev/null
  fi
  node -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>20||(a===20&&b>=6)?0:1)' \
    || die "Node.js ต้องเป็น 20.6 ขึ้นไป (ตอนนี้ $(node -v 2>/dev/null || echo ไม่มี))"
}
install_shop() {
  PANEL_THERE=0; [ -f /etc/xxtlonline/dashboard.json ] && PANEL_THERE=1
  XXT_KEY=""
  if [ "$PANEL_THERE" = 1 ]; then
if [ -f "$APP_DIR/.env" ] && grep -q '^XXT_LINK_KEY=.\+' "$APP_DIR/.env"; then
  XXT_KEY="$(grep '^XXT_LINK_KEY=' "$APP_DIR/.env" | cut -d= -f2-)"
else
  XXT_KEY="$(python3 /opt/xxtlonline-dash/app.py --create-key "wselx-shop" 127.0.0.1 2>/dev/null | tail -n1 || true)"
  [[ "$XXT_KEY" == xxtl_* ]] || { XXT_KEY=""; warn "สร้าง API Key อัตโนมัติไม่สำเร็จ — สร้างเองที่แดชบอร์ด → เมนู API"; }
fi

  fi
  if [ "$XUI_OK" = 0 ] && [ -x /usr/local/x-ui/x-ui ]; then XUI_OK=1; fi
  [ -n "$XUI_PASS_ENV" ] || XUI_PASS_ENV="$XUI_OLD_PW"   # ติดตั้งร้านค้าทีหลัง 3x-ui: ใช้รหัส 3x-ui เดิมจากไฟล์ info
# ---------- 7) wselx (ร้านค้า) ----------
ensure_node
say "ติดตั้ง wselx"
command -v git >/dev/null || { apt-get update -qq; apt-get install -y -qq git >/dev/null; }
mkdir -p "$WSELX_SRC"
[ -d "$WSELX_SRC/.git" ] || git -C "$WSELX_SRC" init -q -b main
find "$WSELX_SRC" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -a "$WSELX_DIR"/. "$WSELX_SRC"/
# menu.sh ใน zip ตั้งรุ่น 3x-ui เริ่มต้นไว้เก่า (v2.9.4) — ปรับให้ตรงกับรุ่นที่ล็อกไว้ ไม่งั้นเมนูข้อ 18 จะชวนติดตั้งทับถอยรุ่น
[ ! -f "$WSELX_SRC/menu.sh" ] || sed -i "s/XUI_VERSION:-v[0-9][0-9.]*}/XUI_VERSION:-${XUI_VERSION}}/" "$WSELX_SRC/menu.sh"
# กันบั๊ก BIGINT → string (ปุ่มสั่งซื้อกดไม่ได้) ถ้า zip รุ่นเก่ายังไม่มีแพตช์
if ! grep -q "setTypeParser" "$WSELX_SRC/server.js"; then
  sed -i "0,/^const { Pool } = require('pg');/s//const { Pool, types: pgTypes } = require('pg');\npgTypes.setTypeParser(20, v => parseInt(v, 10));/" "$WSELX_SRC/server.js"
fi
git -C "$WSELX_SRC" add -A
git -C "$WSELX_SRC" -c user.name=setup -c user.email=setup@localhost commit -qm "wselx $(date +%F-%H%M)" 2>/dev/null || true

NONINTERACTIVE=1 SKIP_NGINX="$PANEL_THERE" DOMAIN="$DOMAIN" EMAIL="$EMAIL" \
ADMIN_USERNAME="$ADMIN_USERNAME" ADMIN_PASSWORD="$([ "$FRESH_SHOP" = 1 ] && echo "$ADMIN_PASSWORD" || true)" \
XXT_LINK_KEY="$XXT_KEY" XXT_PANEL_URL="$([ "$PANEL_THERE" = 1 ] && echo "http://127.0.0.1:8088")" \
XUI_PANEL_URL="$([ "$XUI_OK" = 1 ] && echo "http://127.0.0.1:$XUI_PORT/$XUI_BASE")" XUI_USER="$([ -n "$XUI_PASS_ENV" ] && echo "$ADMIN_USERNAME")" XUI_PASS="$XUI_PASS_ENV" XUI_TOKEN="$XUI_TOKEN" \
REPO_URL="$WSELX_SRC" BRANCH=main APP_DIR="$APP_DIR" \
  bash "$WSELX_SRC/install.sh"

  # ติดตั้งร้านค้าทีหลังแดชบอร์ด: เปลี่ยนหน้าแรกจากเด้งไป /panel/ เป็นเปิดร้านค้า
  if [ -f /etc/nginx/conf.d/wselx-xxtl.conf ] && grep -q 'return 302 /panel/;' /etc/nginx/conf.d/wselx-xxtl.conf; then
    sed -i 's#return 302 /panel/;#proxy_pass http://127.0.0.1:3000;#' /etc/nginx/conf.d/wselx-xxtl.conf
    nginx -t >/dev/null 2>&1 && systemctl reload nginx || true
  fi

}

detect_state() {
  HAVE_PANEL=0; [ -f /etc/xxtlonline/dashboard.json ] && HAVE_PANEL=1
  HAVE_SHOP=0;  [ -f "$APP_DIR/.env" ] && HAVE_SHOP=1
  if [ -x /usr/local/x-ui/x-ui ] && systemctl is-active --quiet x-ui 2>/dev/null; then XUI_OK=1; fi
  [ -f /etc/nginx/conf.d/xxtl-dash-port.conf ] && DASH_PORT_OK=1
  if [ "$CERT_OK" != 1 ] && [ -s "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then CERT_OK=1; fi
  return 0
}

write_info() {
  detect_state
  ( umask 077; {
    [ "$HAVE_SHOP" = 1 ]  && echo "ร้านค้า        : https://$DOMAIN/"
    if [ "$HAVE_PANEL" = 1 ]; then
      echo "แดชบอร์ด VPN  : $([ "$DASH_PORT_OK" = 1 ] && echo "https://$DOMAIN:$DASH_HTTPS_PORT  หรือ ")https://$DOMAIN/panel/"
      [ "$XUI_OK" = 1 ] && echo "3x-ui         : https://$DOMAIN/$XUI_BASE/   (สร้าง inbound แล้วใช้พอร์ตอื่นที่ไม่ใช่ 22/80/443 และเปิดด้วย ufw allow <พอร์ต>/tcp)"
    fi
    echo "แอดมิน (ร้านค้า + แดชบอร์ด)"
    echo "  ชื่อผู้ใช้   : $ADMIN_USERNAME"
    echo "  รหัสผ่าน    : $PW_NOTE"
    [ "$XUI_OK" != 1 ] || { echo "3x-ui (บัญชีแยก — ใช้ร่วมกับร้านค้า/แดชบอร์ดไม่ได้)"; echo "  3x-ui Username: $ADMIN_USERNAME"; echo "  3x-ui Password: $XUI_PW_NOTE"; }
    if [ "$HAVE_PANEL" = 1 ]; then
      echo "แอป VPN (NPV / NetMod / HTTP Custom: SSH + HTTP/WebSocket)"
      echo "  Address     : $DOMAIN"
      echo "  SSH + HTTP  : พอร์ต 80"
      echo "  HTTP Proxy  : พอร์ต 80 (ช่อง Proxy = ของค่าย, Address/Port ยังเป็นเครื่องนี้)"
      echo "  (พอร์ต 443 ใช้กับเว็บเท่านั้น ไม่ใช่ VPN)"
      echo "  Response    : 200 Connection established"
      echo "  Payload     : GET / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf][crlf]"
    fi
    echo "พอร์ต 22 ว่างไว้ให้ SSH ของเครื่อง (ssh root@$IP) ตามเดิม — สคริปต์นี้ไม่แตะ"
  } > "$INFO_FILE" )
  chmod 600 "$INFO_FILE"
}

# กล่องสรุปลิงก์ + user + รหัส
show_box() {
  detect_state
  echo
  printf '\033[1;32m'
  echo "  ╔══════════════════════════════════════════════════════════"
  [ "$HAVE_SHOP" != 1 ]  || echo "  ║  🛒 หน้าร้านค้า      : https://$DOMAIN/"
  [ "$HAVE_SHOP" != 1 ]  || echo "  ║  🔐 แอดมินร้านค้า    : https://$DOMAIN/   (ล็อกอินด้วยบัญชีแอดมิน)"
  if [ "$HAVE_PANEL" = 1 ]; then
    [ "$DASH_PORT_OK" != 1 ] || echo "  ║  📡 แดชบอร์ด VPN    : https://$DOMAIN:$DASH_HTTPS_PORT"
    echo "  ║  📡 แดชบอร์ด (สำรอง) : https://$DOMAIN/panel/"
    [ "$XUI_OK" != 1 ] || echo "  ║  🧩 แผง 3x-ui        : https://$DOMAIN/$XUI_BASE/"
  fi
  echo "  ║  👤 Username : $ADMIN_USERNAME"
  echo "  ║  🔑 Password : $PW_NOTE"
  [ "$XUI_OK" != 1 ] || echo "  ║  🧩 3x-ui (รหัสแยก) : $ADMIN_USERNAME / $XUI_PW_NOTE"
  echo "  ║  🔌 SSH เครื่อง : ssh root@$IP  (พอร์ต 22 ปกติ)"
  echo "  ╚══════════════════════════════════════════════════════════"
  printf '\033[0m'
  [ "$CERT_OK" = 1 ] || warn "ยังไม่มี HTTPS จริง — เปิดลิงก์ด้านบนแล้วเบราว์เซอร์จะเตือนใบรับรอง (กดดำเนินการต่อได้) แล้วรันสคริปต์ซ้ำเมื่อ DNS พร้อม"
  return 0
}

finish() {
  write_info
  say "ตรวจระบบ"
  sleep 2
  local svcs=() s st
  [ "$HAVE_PANEL" != 1 ] || svcs+=(nginx xxtlonline-dropbear xxtlonline-ws xxtlonline-dash)
  if [ "$HAVE_SHOP" = 1 ]; then svcs+=(wselx); [ "$HAVE_PANEL" = 1 ] || svcs+=(nginx); fi
  [ "$XUI_OK" != 1 ] || svcs+=(x-ui)
  for s in "${svcs[@]}"; do
    st="$(systemctl is-active "$s" || true)"; printf '   %-22s %s\n' "$s" "$st"; [ "$st" = active ] || FAIL=1
  done
  code() { curl -sk -o /dev/null -w '%{http_code}' --max-time 10 --resolve "$DOMAIN:$2:127.0.0.1" "$1" || echo 000; }
  [ "$HAVE_SHOP" != 1 ]  || echo "   ร้านค้า  https://$DOMAIN/        → HTTP $(code "https://$DOMAIN/" 443)"
  if [ "$HAVE_PANEL" = 1 ]; then
    echo "   แดชบอร์ด https://$DOMAIN/panel/  → HTTP $(code "https://$DOMAIN/panel/" 443)"
    [ "$XUI_OK" != 1 ] || echo "   3x-ui    https://$DOMAIN/$XUI_BASE/   → HTTP $(code "https://$DOMAIN/$XUI_BASE/" 443)"
    local vpn
    vpn="$(python3 - <<'PY' 2>/dev/null || echo ล้มเหลว
import socket
s = socket.create_connection(("127.0.0.1", 80), 5)
s.sendall(b"GET / HTTP/1.1\r\nHost: probe\r\nUpgrade: websocket\r\n\r\n")
r = s.recv(200)
print("ผ่าน" if r.startswith(b"HTTP/1.1 ") else "ล้มเหลว")
PY
)"
    echo "   VPN WebSocket พอร์ต 80          → $vpn"
  fi

  show_box
  if [ "$FAIL" = 0 ]; then say "ติดตั้งเสร็จแล้ว ✅"; else warn "มีบริการที่ไม่ทำงาน ดู: journalctl -u wselx -u xxtlonline-ws -n 40"; fi
  sed 's/^/  /' "$INFO_FILE"
  if [ "$SHOP_DECLINED" = 1 ]; then
    echo; echo "  ยังไม่ได้ติดตั้งร้านค้า — ติดตั้งทีหลังได้: sudo bash setup.sh $DOMAIN  แล้วเลือก 3"
  fi
  if [ "$HAVE_SHOP" = 1 ]; then
    cat <<EOT

  ขั้นต่อไป: เข้า https://$DOMAIN/ ล็อกอินแอดมิน → เมนูเซิร์ฟเวอร์ → กดปุ่ม "เชื่อมแดชบอร์ด" / "เชื่อม 3x-ui"
EOT
  fi
  cat <<EOT
  (ข้อมูลข้างต้นเก็บไว้ที่ $INFO_FILE — ลบทิ้งหลังจดแล้ว)
  อัปเดตเวอร์ชัน: ใส่ zip ใหม่แล้วรัน  sudo bash setup.sh $DOMAIN  ซ้ำ (ไม่แตะรหัส/ฐานข้อมูลเดิม)
EOT
  [ "$FAIL" = 0 ] || exit 1
}

# ---------- ลำดับการติดตั้ง: ทีละอัน แล้วถามก่อนอันถัดไป ----------
if [ "$INSTALL_PANEL" = 1 ]; then
  say "[ติดตั้งอันที่ 1] แดชบอร์ด VPN (panel + 3x-ui)"
  install_panel
  write_info
  say "แดชบอร์ด VPN ติดตั้งเสร็จแล้ว ✅"
  show_box
fi
if [ "$INSTALL_SHOP" = 1 ]; then
  GO_SHOP=1
  if [ "$INSTALL_PANEL" = 1 ]; then
    echo
    ask_yn "ต่อไปคือร้านค้า (wselx) — ติดตั้งต่อเลยไหม?" y || GO_SHOP=0
  fi
  if [ "$GO_SHOP" = 1 ]; then
    say "[ติดตั้ง$([ "$INSTALL_PANEL" = 1 ] && echo "อันที่ 2" || echo "ร้านค้า")] ร้านค้า (wselx)"
    install_shop
  else
    SHOP_DECLINED=1
    # ยังไม่มีร้านค้า → หน้าแรกเด้งไปแดชบอร์ดแทน (กัน 502)
    if [ -f /etc/nginx/conf.d/wselx-xxtl.conf ]; then
      sed -i 's#proxy_pass http://127.0.0.1:3000;#return 302 /panel/;#' /etc/nginx/conf.d/wselx-xxtl.conf
      nginx -t >/dev/null 2>&1 && systemctl reload nginx || true
    fi
  fi
fi
finish
