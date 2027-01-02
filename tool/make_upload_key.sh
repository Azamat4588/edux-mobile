#!/usr/bin/env bash
# Google Play imzo kaliti (upload key) — bir marta, o'z kompyuteringizda ishga tushiring:
#   bash tool/make_upload_key.sh
# Parolni o'zingiz kiritasiz (ekranda ko'rinmaydi). Kalit fayli shu papkada qoladi va repoga qo'shilmaydi.
# `gh` (GitHub CLI) o'rnatilgan va kirgan bo'lsa, to'rtta secret edux-mobile repoga o'zi qo'yiladi.
set -euo pipefail

REPO="${REPO:-Azamat4588/edux-mobile}"
ALIAS="edux"
OUT_DIR="${OUT_DIR:-$HOME/edux-play-key}"
JKS="$OUT_DIR/edux-upload.jks"

command -v keytool >/dev/null || { echo "keytool topilmadi. Java (JDK 17+) yoki Android Studio o'rnating: https://adoptium.net"; exit 1; }
mkdir -p "$OUT_DIR"
chmod 700 "$OUT_DIR"
if [ -e "$JKS" ]; then
  echo "$JKS allaqachon bor. Yangi kalit kerak bo'lsa, avval eskisini boshqa joyga ko'chiring."
  exit 1
fi

read -r -s -p "Kalit paroli (kamida 8 belgi): " PASS; echo
read -r -s -p "Parolni qayta kiriting: " PASS2; echo
[ "$PASS" = "$PASS2" ] || { echo "Parollar mos emas."; exit 1; }
[ ${#PASS} -ge 8 ] || { echo "Parol juda qisqa."; exit 1; }

keytool -genkeypair -v -keystore "$JKS" -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias "$ALIAS" \
  -storepass "$PASS" -keypass "$PASS" -dname "CN=EduX, O=EduX, C=UZ"
chmod 600 "$JKS"
echo
echo "Kalit yaratildi: $JKS"
keytool -list -v -keystore "$JKS" -storepass "$PASS" -alias "$ALIAS" | grep -E "SHA1:|SHA256:" || true

if command -v gh >/dev/null && gh auth status >/dev/null 2>&1; then
  base64 < "$JKS" | tr -d '\n' | gh secret set ANDROID_KEYSTORE_BASE64 -R "$REPO"
  printf '%s' "$PASS" | gh secret set ANDROID_KEYSTORE_PASSWORD -R "$REPO"
  printf '%s' "$ALIAS" | gh secret set ANDROID_KEY_ALIAS -R "$REPO"
  printf '%s' "$PASS" | gh secret set ANDROID_KEY_PASSWORD -R "$REPO"
  echo "GitHub secrets qo'yildi ($REPO). Keyingi Build imzolangan .aab chiqaradi."
else
  base64 < "$JKS" | tr -d '\n' > "$OUT_DIR/edux-upload.jks.b64"
  chmod 600 "$OUT_DIR/edux-upload.jks.b64"
  echo "gh topilmadi yoki kirilmagan. Secrets'ni qo'lda qo'ying (GitHub → $REPO → Settings → Secrets and variables → Actions):"
  echo "  ANDROID_KEYSTORE_BASE64  = $OUT_DIR/edux-upload.jks.b64 fayl matni"
  echo "  ANDROID_KEYSTORE_PASSWORD = siz kiritgan parol"
  echo "  ANDROID_KEY_ALIAS        = $ALIAS"
  echo "  ANDROID_KEY_PASSWORD     = siz kiritgan parol"
fi
unset PASS PASS2
echo
echo "Muhim: $JKS va parolni ikki joyda saqlang (masalan, parol menejeri va flesh). Yo'qolsa, Play Console'da upload key'ni almashtirishni so'rash kerak bo'ladi."
