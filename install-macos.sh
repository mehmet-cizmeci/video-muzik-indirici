#!/bin/bash
# =====================================================================================================
#  Video Müzik İndirici — macOS kurulum betiği
#  https://github.com/mehmet-cizmeci/video-muzik-indirici
#
#  Tek komutla kurulum (Terminal'e yapıştırın):
#    curl -fsSL https://raw.githubusercontent.com/mehmet-cizmeci/video-muzik-indirici/main/install-macos.sh | bash
#  veya depoyu indirdiyseniz:
#    bash install-macos.sh
#
#  Seçenekler:
#    --guncelle        Yalnızca uygulamayı ve Python paketlerini günceller (soru sormaz, şifre istemez).
#                      Uygulama içindeki "Şimdi güncelle" düğmesi bunu kullanır.
#    --kaldir          Uygulamayı kaldırır (ayarları silmeden önce sorar).
#    --surum vX.Y.Z    Belirli bir sürümü kurar (varsayılan: GitHub'daki son sürüm).
#    --dal ADI         Bir daldaki (ör. main) en yeni kodu kurar.
#    --kaynak KLASÖR   Bu bilgisayardaki bir kaynak klasöründen kurar (geliştirme / test).
#    --evet            Tüm sorulara "evet" der (gözetimsiz kurulum).
#    --yardim          Bu yardımı gösterir.
#
#  Gereksinimler Homebrew ile kurulur (yoksa kurulması önerilir): Python 3.12 ve ffmpeg.
#  Nereye kurar:
#    ~/Applications/Video Muzik Indirici.app                          Launchpad / Dock'ta görünen uygulama
#    ~/Library/Application Support/VideoMuzikIndirici/kurulum/        program ve Python sanal ortamı
# =====================================================================================================
set -euo pipefail

APP_NAME="Video Müzik İndirici"
BUNDLE_NAME="Video Muzik Indirici"
BUNDLE_ID="io.github.mehmet-cizmeci.video-muzik-indirici"
REPO="mehmet-cizmeci/video-muzik-indirici"
SUPPORT="$HOME/Library/Application Support/VideoMuzikIndirici"   # uygulamanın ayar klasörüyle aynı
BASE="$SUPPORT/kurulum"
APP_DIR="$BASE/uygulama"
VENV="$BASE/venv"
BUNDLE="$HOME/Applications/$BUNDLE_NAME.app"
LAUNCHER="$BUNDLE/Contents/MacOS/video-muzik-indirici"
PY_FORMULA="python@3.12"
PY_PACKAGES=("PySide6>=6.6,<7" "yt-dlp")
APP_FILES=(core.py ui_qt.py indirici.pyw indirici.png indirici.ico LICENSE install-macos.sh)

MODE="kur"; YES=0; TAG=""; BRANCH=""; SOURCE=""; BREW=""

# ----------------------------------------------------------------------------------------- çıktı
if [ -t 1 ]; then B=$'\033[1m'; G=$'\033[32m'; Y=$'\033[33m'; R=$'\033[31m'; C=$'\033[36m'; N=$'\033[0m'; else B= G= Y= R= C= N=; fi
adim()  { printf '%s==> %s%s\n' "$C$B" "$*" "$N"; }
bilgi() { printf '    %s\n' "$*"; }
tamam() { printf '%s  ✓ %s%s\n' "$G" "$*" "$N"; }
uyari() { printf '%s  ! %s%s\n' "$Y" "$*" "$N" >&2; }
hata()  { printf '%sHATA: %s%s\n' "$R$B" "$*" "$N" >&2; exit 1; }

sor() {   # sor "Soru?" -> 0 evet / 1 hayır. Betik boru ile çalışırken bile klavyeden okur.
    [ "$YES" = 1 ] && return 0
    local cevap=""
    if [ -r /dev/tty ]; then
        printf '%s [E/h] ' "$1" > /dev/tty
        read -r cevap < /dev/tty || cevap=""
    else
        return 0
    fi
    case "$cevap" in [hHnN]*) return 1 ;; *) return 0 ;; esac
}

yardim() {
    if [ -f "$0" ] && grep -q "macOS kurulum betiği" "$0" 2>/dev/null; then sed -n '2,28p' "$0" | sed 's/^#  \{0,1\}//'
    else echo "Yardım: https://github.com/$REPO/blob/main/docs/KURULUM-LINUX-MACOS.md"; fi
    exit 0
}

# ----------------------------------------------------------------------------------------- argümanlar
while [ $# -gt 0 ]; do
    case "$1" in
        --guncelle) MODE="guncelle" ;;
        --kaldir)   MODE="kaldir" ;;
        --evet|-y)  YES=1 ;;
        --surum)    TAG="${2:?--surum bir değer ister}"; shift ;;
        --dal)      BRANCH="${2:?--dal bir değer ister}"; shift ;;
        --kaynak)   SOURCE="${2:?--kaynak bir klasör ister}"; shift ;;
        --yardim|-h|--help) yardim ;;
        *) hata "Bilinmeyen seçenek: $1 (yardım için --yardim)" ;;
    esac
    shift
done

# ----------------------------------------------------------------------------------------- Homebrew
brew_bul() {
    if command -v brew >/dev/null 2>&1; then BREW="$(command -v brew)"
    elif [ -x /opt/homebrew/bin/brew ]; then BREW=/opt/homebrew/bin/brew
    elif [ -x /usr/local/bin/brew ]; then BREW=/usr/local/bin/brew
    else BREW=""; fi
    if [ -n "$BREW" ]; then eval "$("$BREW" shellenv)"; fi
}

homebrew_kur() {
    uyari "Homebrew bulunamadı. Python ve ffmpeg Homebrew ile kurulur (https://brew.sh)."
    sor "Homebrew şimdi kurulsun mu? (Mac giriş şifreniz istenecek)" || {
        bilgi "Homebrew'u https://brew.sh adresindeki komutla kurup bu betiği yeniden çalıştırın."
        exit 1
    }
    local kurucu
    kurucu="$(mktemp)"
    curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh -o "$kurucu" || hata "Homebrew kurucusu indirilemedi."
    if [ "$YES" = 1 ]; then NONINTERACTIVE=1 /bin/bash "$kurucu"; else /bin/bash "$kurucu" < /dev/tty; fi
    rm -f "$kurucu"
    brew_bul
    [ -n "$BREW" ] || hata "Homebrew kurulamadı."
}

python_yolu() {
    local p="$("$BREW" --prefix)/opt/$PY_FORMULA/bin/python3.12"
    [ -x "$p" ] && { echo "$p"; return 0; }
    return 1
}

ffmpeg_yolu() {  # PATH'te yoksa Homebrew'un kendi klasörüne bak (bağlanamamış olabilir)
    if command -v ffmpeg >/dev/null 2>&1; then command -v ffmpeg; return 0; fi
    if [ -n "$BREW" ] && [ -x "$("$BREW" --prefix)/opt/ffmpeg/bin/ffmpeg" ]; then
        echo "$("$BREW" --prefix)/opt/ffmpeg/bin/ffmpeg"; return 0
    fi
    return 1
}

gereksinimler() {
    adim "Gereksinimler denetleniyor (Homebrew, Python, ffmpeg)"
    brew_bul
    [ -n "$BREW" ] || homebrew_kur
    tamam "Homebrew: $BREW"
    local eksik=""
    python_yolu >/dev/null || eksik="$eksik $PY_FORMULA"
    ffmpeg_yolu >/dev/null || eksik="$eksik ffmpeg"
    if [ -n "$eksik" ]; then
        bilgi "Kurulacak:$eksik"
        sor "Bunlar Homebrew ile kurulsun mu? (ffmpeg ilk kurulumda birkaç dakika sürebilir)" || hata "Gereksinimler olmadan kurulum yapılamaz."
        # Sistemde başka yolla kurulmuş aynı adlı dosyalar varsa Homebrew paketi kurar ama /usr/local/bin'e
        # bağlayamaz ve hata koduyla çıkar. Paket yine de kullanılabilir: doğrudan Homebrew klasöründen çağrılır.
        # shellcheck disable=SC2086
        HOMEBREW_NO_AUTO_UPDATE=1 "$BREW" install $eksik || \
            uyari "Homebrew bazı dosyaları bağlayamadı (sistemde aynı adlı dosyalar var); kurulan paketler doğrudan kullanılacak."
    fi
    python_yolu >/dev/null || hata "$PY_FORMULA kurulamadı."
    ffmpeg_yolu >/dev/null || hata "ffmpeg kurulamadı."
    tamam "Python $("$(python_yolu)" -c 'import platform; print(platform.python_version())'), $("$(ffmpeg_yolu)" -version | head -n1 | cut -d' ' -f1-3)"
}

# ----------------------------------------------------------------------------------------- uygulama
indir() { curl -fsSL --retry 3 -o "$2" "$1"; }

kaynagi_hazirla() {  # uygulama dosyalarını $1 klasörüne koyar
    local hedef="$1" tmp
    if [ -n "$SOURCE" ]; then
        [ -f "$SOURCE/core.py" ] && [ -f "$SOURCE/ui_qt.py" ] || hata "--kaynak klasöründe core.py / ui_qt.py yok: $SOURCE"
        adim "Kaynak klasörden kopyalanıyor: $SOURCE"
        tmp="$SOURCE"
    else
        local url etiket
        if [ -n "$BRANCH" ]; then
            url="https://github.com/$REPO/archive/refs/heads/$BRANCH.tar.gz"; etiket="dal $BRANCH"
        else
            if [ -z "$TAG" ]; then
                adim "Son sürüm denetleniyor"
                local json
                json="$(mktemp)"; indir "https://api.github.com/repos/$REPO/releases/latest" "$json" || hata "GitHub'a ulaşılamadı."
                TAG="$(sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' "$json" | head -n1)"; rm -f "$json"
                [ -n "$TAG" ] || hata "Son sürüm bilgisi okunamadı."
            fi
            url="https://github.com/$REPO/archive/refs/tags/$TAG.tar.gz"; etiket="sürüm $TAG"
        fi
        adim "İndiriliyor: $etiket"
        tmp="$(mktemp -d)"
        indir "$url" "$tmp/kaynak.tar.gz" || hata "İndirilemedi: $url"
        tar -xzf "$tmp/kaynak.tar.gz" -C "$tmp"
        tmp="$(find "$tmp" -mindepth 1 -maxdepth 1 -type d | head -n1)"
        [ -f "$tmp/core.py" ] || hata "İndirilen arşivde uygulama dosyaları yok."
    fi
    mkdir -p "$hedef"
    local f
    for f in "${APP_FILES[@]}"; do
        if [ -e "$tmp/$f" ]; then cp "$tmp/$f" "$hedef/"; fi
    done
    if [ -d "$tmp/icons" ]; then cp -R "$tmp/icons" "$hedef/icons"; fi
    if [ ! -f "$hedef/install-macos.sh" ] && [ -f "$0" ]; then cp "$0" "$hedef/install-macos.sh" || true; fi
    if [ -z "$SOURCE" ]; then rm -rf "$(dirname "$tmp")"; fi
    [ -f "$hedef/icons/play.svg" ] || hata "Bu sürüm macOS'u desteklemiyor (ikon klasörü yok). Daha yeni bir sürüm seçin."
    tamam "Uygulama dosyaları hazır"
}

uygulamayi_kur() {
    mkdir -p "$BASE"
    local yeni="$BASE/uygulama.yeni"
    rm -rf "$yeni"
    kaynagi_hazirla "$yeni"
    # Çalışan betik eski dosyadan okumaya devam etsin diye klasör bütün olarak değiştirilir
    rm -rf "$BASE/uygulama.eski"
    if [ -d "$APP_DIR" ]; then mv "$APP_DIR" "$BASE/uygulama.eski"; fi
    mv "$yeni" "$APP_DIR"
    rm -rf "$BASE/uygulama.eski"
    chmod +x "$APP_DIR/install-macos.sh" 2>/dev/null || true
}

python_ortami() {
    adim "Python sanal ortamı hazırlanıyor (PySide6, yt-dlp)"
    if [ ! -x "$VENV/bin/python" ] || ! "$VENV/bin/python" -c 'import sys' 2>/dev/null; then
        local py
        py="$(python_yolu)" || hata "$PY_FORMULA bulunamadı."
        rm -rf "$VENV"
        "$py" -m venv "$VENV" || hata "Sanal ortam oluşturulamadı."
    fi
    "$VENV/bin/python" -m pip install --upgrade --disable-pip-version-check -q pip
    bilgi "Paketler indiriliyor; ilk kurulumda birkaç dakika sürebilir (~300 MB)…"
    "$VENV/bin/python" -m pip install --upgrade --disable-pip-version-check -q "${PY_PACKAGES[@]}"
    tamam "PySide6 $("$VENV/bin/python" -c 'import PySide6; print(PySide6.__version__)'), yt-dlp $("$VENV/bin/yt-dlp" --version)"
}

simge_olustur() {  # indirici.png -> AppIcon.icns (macOS'un kendi araçlarıyla)
    local png="$APP_DIR/indirici.png" set
    set="$(mktemp -d)/AppIcon.iconset"
    mkdir -p "$set"
    local s
    for s in 16 32 128 256 512; do
        sips -z "$s" "$s" "$png" --out "$set/icon_${s}x${s}.png" >/dev/null
        local d=$((s * 2))
        [ "$d" -le 512 ] && sips -z "$d" "$d" "$png" --out "$set/icon_${s}x${s}@2x.png" >/dev/null
    done
    iconutil -c icns "$set" -o "$1" 2>/dev/null || cp "$png" "${1%.icns}.png"
    rm -rf "$(dirname "$set")"
}

uygulama_paketi() {
    adim "Uygulama paketi oluşturuluyor: ~/Applications/$BUNDLE_NAME.app"
    local surum ekyol="/opt/homebrew/bin:/usr/local/bin"
    surum="$(sed -n 's/^APP_VERSION = "\(.*\)"/\1/p' "$APP_DIR/core.py" | head -n1)"
    [ -n "$BREW" ] || brew_bul
    if [ -n "$BREW" ]; then ekyol="$("$BREW" --prefix)/opt/ffmpeg/bin:$("$BREW" --prefix)/bin:$ekyol"; fi
    rm -rf "$BUNDLE"
    mkdir -p "$BUNDLE/Contents/MacOS" "$BUNDLE/Contents/Resources"
    cat > "$BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$BUNDLE_NAME</string>
    <key>CFBundleDisplayName</key><string>$APP_NAME</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleVersion</key><string>${surum:-1.0}</string>
    <key>CFBundleShortVersionString</key><string>${surum:-1.0}</string>
    <key>CFBundleExecutable</key><string>video-muzik-indirici</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>LSMinimumSystemVersion</key><string>11.0</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>LSApplicationCategoryType</key><string>public.app-category.video</string>
</dict>
</plist>
EOF
    cat > "$LAUNCHER" <<EOF
#!/bin/bash
# $APP_NAME başlatıcısı (install-macos.sh tarafından oluşturuldu)
export VMI_KURULUM_BETIGI="$APP_DIR/install-macos.sh"
export VMI_BASLATICI="$LAUNCHER"
# Finder'dan açılan uygulamaların PATH'i kısadır: sanal ortam ve Homebrew öne eklenir
export PATH="$VENV/bin:$ekyol:\$PATH"
exec "$VENV/bin/python" "$APP_DIR/indirici.pyw" "\$@"
EOF
    chmod +x "$LAUNCHER"
    simge_olustur "$BUNDLE/Contents/Resources/AppIcon.icns"
    touch "$BUNDLE"   # Finder ve Launchpad yeni simgeyi görsün
    tamam "Launchpad ve ~/Applications klasöründe: $APP_NAME"
}

kaldir() {
    adim "$APP_NAME kaldırılıyor"
    sor "Uygulama bu Mac'ten kaldırılsın mı?" || { bilgi "Vazgeçildi."; exit 0; }
    rm -rf "$BUNDLE" "$BASE"
    tamam "Uygulama kaldırıldı"
    if [ -d "$SUPPORT" ]; then
        if [ "$YES" = 0 ] && sor "Ayarlar, yarım kalan kuyruk ve indirilen araçlar da silinsin mi? (İndirdiğiniz videolar silinmez)"; then
            rm -rf "$SUPPORT"; tamam "Ayarlar silindi"
        else
            bilgi "Ayarlar korundu: $SUPPORT"
        fi
    fi
    bilgi "Homebrew ile kurulan Python ve ffmpeg yerinde bırakıldı (başka programlar da kullanabilir)."
}

main() {
    [ "$(uname -s)" = "Darwin" ] || hata "Bu betik macOS içindir. Linux için install-linux.sh kullanın."
    [ "$(id -u)" -ne 0 ] || hata "Betiği sudo ile değil, normal kullanıcınızla çalıştırın."
    case "$MODE" in
        kaldir)
            kaldir ;;
        guncelle)
            [ -x "$VENV/bin/python" ] || hata "Kurulu bir uygulama bulunamadı; önce normal kurulum yapın."
            uygulamayi_kur
            adim "Python paketleri güncelleniyor"
            "$VENV/bin/python" -m pip install --upgrade --disable-pip-version-check -q "${PY_PACKAGES[@]}"
            uygulama_paketi
            tamam "Güncelleme tamamlandı" ;;
        kur)
            printf '\n%s%s — macOS kurulumu%s\n\n' "$B" "$APP_NAME" "$N"
            gereksinimler
            uygulamayi_kur
            python_ortami
            uygulama_paketi
            printf '\n%sKurulum tamamlandı!%s\n' "$G$B" "$N"
            bilgi "Launchpad'den veya ~/Applications klasöründen \"$APP_NAME\" ile açın."
            bilgi "Güncelleme: uygulama yeni sürümü kendisi haber verir. Kaldırmak için:"
            bilgi "  bash \"$APP_DIR/install-macos.sh\" --kaldir"
            if [ "$YES" = 0 ] && sor "Uygulama şimdi açılsın mı?"; then open "$BUNDLE"; fi ;;
    esac
}

main "$@"
exit 0
