#!/usr/bin/env bash
# =====================================================================================================
#  Video Müzik İndirici — Linux kurulum betiği
#  https://github.com/mehmet-cizmeci/video-muzik-indirici
#
#  Tek komutla kurulum:
#    curl -fsSL https://raw.githubusercontent.com/mehmet-cizmeci/video-muzik-indirici/main/install-linux.sh | bash
#  veya depoyu indirdiyseniz:
#    bash install-linux.sh
#
#  Seçenekler:
#    --guncelle        Yalnızca uygulamayı ve Python paketlerini günceller (sudo istemez, soru sormaz).
#                      Uygulama içindeki "Şimdi güncelle" düğmesi bunu kullanır.
#    --kaldir          Uygulamayı kaldırır (ayarları silmeden önce sorar).
#    --surum vX.Y.Z    Belirli bir sürümü kurar (varsayılan: GitHub'daki son sürüm).
#    --dal ADI         Bir daldaki (ör. main) en yeni kodu kurar.
#    --kaynak KLASÖR   Bu bilgisayardaki bir kaynak klasöründen kurar (geliştirme / test).
#    --evet            Tüm sorulara "evet" der (gözetimsiz kurulum).
#    --yardim          Bu yardımı gösterir.
#
#  Nereye kurar (yönetici izni gerektirmez; sistem paketleri hariç):
#    ~/.local/share/video-muzik-indirici/{uygulama,venv}   program ve Python sanal ortamı
#    ~/.local/bin/video-muzik-indirici                     terminal komutu
#    ~/.local/share/applications/video-muzik-indirici.desktop   uygulama menüsü kaydı
# =====================================================================================================
set -euo pipefail

APP_ID="video-muzik-indirici"
APP_NAME="Video Müzik İndirici"
REPO="mehmet-cizmeci/video-muzik-indirici"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
BASE="$DATA_HOME/$APP_ID"
APP_DIR="$BASE/uygulama"
VENV="$BASE/venv"
BIN_DIR="$HOME/.local/bin"
LAUNCHER="$BIN_DIR/$APP_ID"
DESKTOP_FILE="$DATA_HOME/applications/$APP_ID.desktop"
ICON_FILE="$DATA_HOME/icons/hicolor/512x512/apps/$APP_ID.png"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/VideoMuzikIndirici"
TOOLS_DIR="$DATA_HOME/VideoMuzikIndirici"
PY_PACKAGES=("PySide6>=6.6,<7" "yt-dlp")
APP_FILES=(core.py ui_qt.py indirici.pyw indirici.png indirici.ico LICENSE install-linux.sh)

MODE="kur"; YES=0; TAG=""; BRANCH=""; SOURCE=""

# ----------------------------------------------------------------------------------------- çıktı
if [ -t 1 ]; then B=$'\e[1m'; G=$'\e[32m'; Y=$'\e[33m'; R=$'\e[31m'; C=$'\e[36m'; N=$'\e[0m'; else B= G= Y= R= C= N=; fi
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
    if [ -f "$0" ] && grep -q "Linux kurulum betiği" "$0" 2>/dev/null; then sed -n '2,27p' "$0" | sed 's/^#  \{0,1\}//'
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

# ----------------------------------------------------------------------------------------- yardımcılar
indir() {  # indir URL HEDEF
    if command -v curl >/dev/null 2>&1; then curl -fsSL --retry 3 -o "$2" "$1"
    elif command -v wget >/dev/null 2>&1; then wget -q -O "$2" "$1"
    else hata "curl veya wget gerekli."; fi
}

python_bul() {  # 3.9 veya üstü bir python3
    local p
    for p in python3 python3.13 python3.12 python3.11 python3.10 python3.9; do
        if command -v "$p" >/dev/null 2>&1 && "$p" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 9) else 1)' 2>/dev/null; then
            command -v "$p"; return 0
        fi
    done
    return 1
}

eksik_kutuphane() {  # Qt'nin pencere açmak için istediği sistem kitaplıkları
    local lib eksik="" ldc liste
    ldc="$(command -v ldconfig 2>/dev/null || true)"
    [ -z "$ldc" ] && [ -x /sbin/ldconfig ] && ldc=/sbin/ldconfig
    [ -z "$ldc" ] && { echo ""; return; }      # denetlenemiyorsa eksik sayma
    liste="$("$ldc" -p 2>/dev/null || true)"
    [ -z "$liste" ] && { echo ""; return; }
    for lib in libxcb-cursor.so.0 libxkbcommon-x11.so.0 libEGL.so.1 libGL.so.1 libfontconfig.so.1 libdbus-1.so.3; do
        grep -q "$lib" <<< "$liste" || eksik="$eksik $lib"
    done
    echo "$eksik"
}

venv_calisiyor() {  # Debian/Ubuntu'da python3-venv yoksa "python3 -m venv" başarısız olur: gerçekten dene
    local t
    t="$(mktemp -d)"
    if "$1" -m venv "$t/v" >/dev/null 2>&1; then rm -rf "$t"; return 0; fi
    rm -rf "$t"; return 1
}

sistem_paketleri() {
    adim "Sistem gereksinimleri denetleniyor"
    local py ffmpeg_var=1 venv_var=1 eksik_lib
    py="$(python_bul || true)"
    command -v ffmpeg >/dev/null 2>&1 || ffmpeg_var=0
    if [ -n "$py" ]; then venv_calisiyor "$py" || venv_var=0; else venv_var=0; fi
    eksik_lib="$(eksik_kutuphane)"

    if [ -n "$py" ] && [ "$venv_var" = 1 ] && [ "$ffmpeg_var" = 1 ] && [ -z "$eksik_lib" ]; then
        tamam "Python ($("$py" -c 'import platform; print(platform.python_version())')), venv, ffmpeg ve Qt kitaplıkları hazır"
        return
    fi
    [ -z "$py" ] && bilgi "Eksik: Python 3.9+"
    [ -n "$py" ] && [ "$venv_var" = 0 ] && bilgi "Eksik: Python venv modülü"
    [ "$ffmpeg_var" = 0 ] && bilgi "Eksik: ffmpeg"
    [ -n "$eksik_lib" ] && bilgi "Eksik kitaplıklar:$eksik_lib"

    local pm="" paketler=""
    if   command -v apt-get >/dev/null 2>&1; then pm="apt"
        paketler="python3 python3-venv python3-pip ffmpeg libxcb-cursor0 libxkbcommon-x11-0 libegl1 libgl1 libfontconfig1 libdbus-1-3 libxcb-icccm4 libxcb-keysyms1 libxcb-image0 libxcb-render-util0 libxcb-shape0 libxcb-randr0 libxcb-xinerama0"
    elif command -v dnf >/dev/null 2>&1; then pm="dnf"
        paketler="python3 python3-pip xcb-util-cursor libxkbcommon-x11 mesa-libEGL mesa-libGL fontconfig dbus-libs xcb-util-wm xcb-util-keysyms xcb-util-image xcb-util-renderutil"
    elif command -v pacman >/dev/null 2>&1; then pm="pacman"
        paketler="python ffmpeg xcb-util-cursor libxkbcommon-x11 libglvnd fontconfig dbus xcb-util-wm xcb-util-keysyms xcb-util-image xcb-util-renderutil"
    elif command -v zypper >/dev/null 2>&1; then pm="zypper"
        paketler="python3 python3-pip libxcb-cursor0 libxkbcommon-x11-0 libEGL1 libGL1 fontconfig libdbus-1-3"
    else
        uyari "Paket yöneticisi tanınmadı. Python 3.9+, python3-venv ve ffmpeg'i kendiniz kurun, sonra betiği yeniden çalıştırın."
        [ -n "$py" ] && [ "$venv_var" = 1 ] && return
        exit 1
    fi

    bilgi "Kurulacak paketler ($pm): $paketler"
    sor "Bu sistem paketleri kurulsun mu? (yönetici şifreniz istenebilir)" || {
        [ -n "$py" ] && [ "$venv_var" = 1 ] && { uyari "Sistem paketleri atlandı; eksikler sorun çıkarabilir."; return; }
        hata "Python ve venv olmadan kurulum yapılamaz."
    }
    local SUDO=""
    [ "$(id -u)" -ne 0 ] && SUDO="sudo"
    case "$pm" in
        apt)    $SUDO apt-get update -qq && $SUDO apt-get install -y -qq $paketler ;;
        dnf)    $SUDO dnf install -y $paketler
                # Fedora'da tam ffmpeg RPM Fusion'dadır; ffmpeg-free de yeterlidir
                command -v ffmpeg >/dev/null 2>&1 || $SUDO dnf install -y ffmpeg-free || $SUDO dnf install -y ffmpeg || true ;;
        pacman) $SUDO pacman -S --needed --noconfirm $paketler ;;
        zypper) $SUDO zypper --non-interactive install $paketler
                command -v ffmpeg >/dev/null 2>&1 || $SUDO zypper --non-interactive install ffmpeg-7 || $SUDO zypper --non-interactive install ffmpeg || true ;;
    esac
    if ! command -v ffmpeg >/dev/null 2>&1; then
        uyari "ffmpeg paket yöneticisinden kurulamadı. Uygulama ilk açılışta ffmpeg'i kendisi indirecek."
    fi
    tamam "Sistem paketleri hazır"
}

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
        [ -e "$tmp/$f" ] && cp "$tmp/$f" "$hedef/"
    done
    [ -d "$tmp/icons" ] && cp -R "$tmp/icons" "$hedef/icons"
    [ -f "$hedef/install-linux.sh" ] || cp "$0" "$hedef/install-linux.sh" 2>/dev/null || true
    [ -z "$SOURCE" ] && rm -rf "$(dirname "$tmp")"
    [ -f "$hedef/icons/play.svg" ] || hata "Bu sürüm Linux'u desteklemiyor (ikon klasörü yok). Daha yeni bir sürüm seçin."
    tamam "Uygulama dosyaları hazır"
}

uygulamayi_kur() {
    mkdir -p "$BASE"
    local yeni="$BASE/uygulama.yeni"
    rm -rf "$yeni"
    kaynagi_hazirla "$yeni"
    # Çalışan betik eski dosyadan okumaya devam etsin diye klasör bütün olarak değiştirilir
    rm -rf "$BASE/uygulama.eski"
    [ -d "$APP_DIR" ] && mv "$APP_DIR" "$BASE/uygulama.eski"
    mv "$yeni" "$APP_DIR"
    rm -rf "$BASE/uygulama.eski"
    chmod +x "$APP_DIR/install-linux.sh" 2>/dev/null || true
}

python_ortami() {
    adim "Python sanal ortamı hazırlanıyor (PySide6, yt-dlp)"
    local py
    if [ ! -x "$VENV/bin/python" ] || ! "$VENV/bin/python" -c 'import sys' 2>/dev/null; then
        py="$(python_bul)" || hata "Python 3.9+ bulunamadı."
        rm -rf "$VENV"
        "$py" -m venv "$VENV" || hata "Sanal ortam oluşturulamadı (python3-venv kurulu mu?)."
    fi
    "$VENV/bin/python" -m pip install --upgrade --disable-pip-version-check -q pip
    bilgi "Paketler indiriliyor; ilk kurulumda birkaç dakika sürebilir (~250 MB)…"
    "$VENV/bin/python" -m pip install --upgrade --disable-pip-version-check -q "${PY_PACKAGES[@]}"
    tamam "PySide6 $("$VENV/bin/python" -c 'import PySide6; print(PySide6.__version__)'), yt-dlp $("$VENV/bin/yt-dlp" --version)"
}

kisayollar() {
    adim "Başlatıcı ve uygulama menüsü kaydı oluşturuluyor"
    mkdir -p "$BIN_DIR" "$(dirname "$DESKTOP_FILE")" "$(dirname "$ICON_FILE")"
    cat > "$LAUNCHER" <<EOF
#!/usr/bin/env bash
# $APP_NAME başlatıcısı (install-linux.sh tarafından oluşturuldu)
export VMI_KURULUM_BETIGI="$APP_DIR/install-linux.sh"
export VMI_BASLATICI="$LAUNCHER"
export PATH="$VENV/bin:\$PATH"
exec "$VENV/bin/python" "$APP_DIR/indirici.pyw" "\$@"
EOF
    chmod +x "$LAUNCHER"
    cp "$APP_DIR/indirici.png" "$ICON_FILE"
    cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=$APP_NAME
GenericName=Video ve Müzik İndirici
Comment=YouTube ve 1000+ siteden video ve müzik indirin
Exec="$LAUNCHER" %U
Icon=$APP_ID
Terminal=false
Categories=AudioVideo;Network;Utility;
Keywords=youtube;video;müzik;mp3;mp4;indir;yt-dlp;
StartupWMClass=$APP_ID
EOF
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$(dirname "$DESKTOP_FILE")" 2>/dev/null || true
    command -v gtk-update-icon-cache >/dev/null 2>&1 && gtk-update-icon-cache -q -t "$DATA_HOME/icons/hicolor" 2>/dev/null || true
    tamam "Uygulama menüsüne eklendi: $APP_NAME"
    case ":$PATH:" in
        *":$BIN_DIR:"*) ;;
        *) uyari "$BIN_DIR PATH'inizde değil. Terminalden 'video-muzik-indirici' yazarak açmak için ~/.bashrc dosyanıza şunu ekleyin:"
           bilgi "export PATH=\"\$HOME/.local/bin:\$PATH\"" ;;
    esac
}

kaldir() {
    adim "$APP_NAME kaldırılıyor"
    sor "Uygulama bu bilgisayardan kaldırılsın mı?" || { bilgi "Vazgeçildi."; exit 0; }
    rm -rf "$BASE" "$LAUNCHER" "$DESKTOP_FILE" "$ICON_FILE"
    command -v update-desktop-database >/dev/null 2>&1 && update-desktop-database -q "$(dirname "$DESKTOP_FILE")" 2>/dev/null || true
    tamam "Uygulama kaldırıldı"
    if [ -d "$CONFIG_DIR" ] || [ -d "$TOOLS_DIR" ]; then
        if [ "$YES" = 0 ] && sor "Ayarlar, yarım kalan kuyruk ve indirilen araçlar da silinsin mi? (İndirdiğiniz videolar silinmez)"; then
            rm -rf "$CONFIG_DIR" "$TOOLS_DIR"; tamam "Ayarlar silindi"
        else
            bilgi "Ayarlar korundu: $CONFIG_DIR"
        fi
    fi
}

main() {
    [ "$(uname -s)" = "Linux" ] || hata "Bu betik Linux içindir. macOS için install-macos.sh kullanın."
    if [ "$(id -u)" -eq 0 ] && [ "$MODE" != "kaldir" ]; then
        uyari "Betiği root olarak çalıştırıyorsunuz; uygulama root kullanıcısına kurulur. Normal kullanıcınızla çalıştırmanız önerilir."
        sor "Yine de devam edilsin mi?" || exit 1
    fi
    case "$MODE" in
        kaldir)
            kaldir ;;
        guncelle)
            [ -x "$VENV/bin/python" ] || hata "Kurulu bir uygulama bulunamadı; önce normal kurulum yapın."
            uygulamayi_kur
            adim "Python paketleri güncelleniyor"
            "$VENV/bin/python" -m pip install --upgrade --disable-pip-version-check -q "${PY_PACKAGES[@]}"
            kisayollar
            tamam "Güncelleme tamamlandı" ;;
        kur)
            printf '\n%s%s — Linux kurulumu%s\n\n' "$B" "$APP_NAME" "$N"
            sistem_paketleri
            uygulamayi_kur
            python_ortami
            kisayollar
            printf '\n%sKurulum tamamlandı!%s\n' "$G$B" "$N"
            bilgi "Uygulama menüsünden \"$APP_NAME\" ile veya terminalde 'video-muzik-indirici' komutuyla açın."
            bilgi "Güncelleme: uygulama yeni sürümü kendisi haber verir. Kaldırmak için: bash \"$APP_DIR/install-linux.sh\" --kaldir"
            if [ "$YES" = 0 ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; } && sor "Uygulama şimdi açılsın mı?"; then
                nohup "$LAUNCHER" >/dev/null 2>&1 &
            fi ;;
    esac
}

main "$@"
exit 0
