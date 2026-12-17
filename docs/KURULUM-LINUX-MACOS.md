# 🐧🍎 Linux ve macOS Kurulumu

[← Ana sayfa](../README.md) · [Kullanım Kılavuzu](KULLANIM-KILAVUZU.md) · [Sık Sorulan Sorular](SSS.md)

Video Müzik İndirici Windows'ta tek bir `.exe` olarak gelir. Linux ve macOS'ta ise **kurulum betiği** ile kurulur: betik gereken her şeyi (Python, ffmpeg, arayüz kitaplıkları) hazırlar, uygulamayı GitHub'daki son sürümden indirir ve uygulama menüsüne / Launchpad'e ekler. Uygulamanın görünüşü ve özellikleri Windows'takiyle aynıdır.

## İçindekiler

- [Linux](#linux)
- [macOS](#macos)
- [Güncelleme](#güncelleme)
- [Kaldırma](#kaldırma)
- [Betik seçenekleri](#betik-seçenekleri)
- [Dosyalar nereye kurulur?](#dosyalar-nereye-kurulur)
- [Sorun giderme](#sorun-giderme)

---

## Linux

**Desteklenen dağıtımlar:** Ubuntu / Debian / Linux Mint / Pop!_OS (apt), Fedora / RHEL (dnf), Arch / Manjaro (pacman), openSUSE (zypper). Diğerlerinde Python 3.9+, `python3-venv` ve ffmpeg kuruluysa betik yine çalışır.
**Masaüstü:** GNOME, KDE Plasma, Xfce, Cinnamon vb. (X11 ve Wayland).

### Tek komutla kurulum

Terminali açın (çoğu dağıtımda **Ctrl+Alt+T**) ve şunu yapıştırın:

```bash
curl -fsSL https://raw.githubusercontent.com/mehmet-cizmeci/video-muzik-indirici/main/install-linux.sh | bash
```

> `curl` yoksa: `wget -qO- https://raw.githubusercontent.com/mehmet-cizmeci/video-muzik-indirici/main/install-linux.sh | bash`

### Betik ne yapar?

1. **Sistem gereksinimlerini denetler:** Python 3.9+, Python sanal ortam (venv) modülü, ffmpeg ve Qt'nin pencere açmak için kullandığı kitaplıklar. **Yalnızca eksik olan varsa** dağıtımınızın paket yöneticisiyle kurmayı önerir; bu adımda yönetici (sudo) şifreniz istenir. Her şey zaten kuruluysa şifre sorulmaz.
2. Uygulamanın **son sürümünü GitHub'dan** indirir.
3. Ayrı bir Python sanal ortamına **PySide6** (arayüz) ve **yt-dlp** (indirme motoru) kurar. İlk kurulumda ~250 MB indirilir; birkaç dakika sürebilir. Sisteminizin Python paketlerine dokunmaz.
4. **Uygulama menüsüne** simgesiyle "Video Müzik İndirici" olarak ekler ve terminal için `video-muzik-indirici` komutunu oluşturur.

Kurulumdan sonra uygulamayı **uygulama menüsünden** veya terminalde `video-muzik-indirici` yazarak açın.

### Depoyu indirerek kurulum

```bash
git clone https://github.com/mehmet-cizmeci/video-muzik-indirici.git
cd video-muzik-indirici
bash install-linux.sh
```

---

## macOS

**Gereksinim:** macOS 11 (Big Sur) veya üstü; Apple Silicon (M1/M2/M3/M4) ve Intel Mac'ler.

### Tek komutla kurulum

**Terminal** uygulamasını açın (Launchpad → Diğer → Terminal, ya da ⌘+Boşluk → "Terminal") ve şunu yapıştırın:

```bash
curl -fsSL https://raw.githubusercontent.com/mehmet-cizmeci/video-muzik-indirici/main/install-macos.sh | bash
```

### Betik ne yapar?

1. **Homebrew**'u arar. Python ve ffmpeg, macOS'ta en yaygın paket yöneticisi olan [Homebrew](https://brew.sh) ile kurulur. Homebrew yoksa kurulup kurulmayacağını sorar; kurulumu sırasında **Mac giriş şifreniz** istenir.
2. Eksikse Homebrew ile **Python 3.12** ve **ffmpeg** kurar.
3. Uygulamanın **son sürümünü GitHub'dan** indirir ve ayrı bir Python sanal ortamına PySide6 ve yt-dlp kurar (~300 MB).
4. **`~/Applications/Video Muzik Indirici.app`** uygulamasını simgesiyle oluşturur. Uygulama **Launchpad**'de görünür; Dock'a sürükleyip sabitleyebilirsiniz.

Uygulamayı Launchpad'den veya Finder'da **Uygulamalar** (kişisel) klasöründen açın.

> Uygulama bu Mac'te betik tarafından oluşturulduğu için "tanımlanamayan geliştirici" uyarısı **çıkmaz**.

### Depoyu indirerek kurulum

```bash
git clone https://github.com/mehmet-cizmeci/video-muzik-indirici.git
cd video-muzik-indirici
bash install-macos.sh
```

---

## Güncelleme

Windows'taki gibi, uygulama açılırken GitHub'daki son sürümü denetler. Yeni sürüm varsa sağ üstte yeşil **"Yeni sürüm x.y.z"** düğmesi çıkar:

1. Düğmeye basın, sürüm notlarına göz atın.
2. **Şimdi güncelle**'ye basın. Uygulama, kurulum betiğini **güncelleme kipinde** çalıştırır: yeni sürümü indirir, Python paketlerini (PySide6, yt-dlp) günceller. Bu adımda şifre sorulmaz.
3. Uygulama kendini yeniden başlatır; süren indirmeler kaldığı yerden devam eder.

Elle güncellemek için terminalde:

```bash
# Linux
bash ~/.local/share/video-muzik-indirici/uygulama/install-linux.sh --guncelle
# macOS
bash ~/Library/Application\ Support/VideoMuzikIndirici/kurulum/uygulama/install-macos.sh --guncelle
```

İndirme motoru **yt-dlp** ayrıca günde bir otomatik güncellenir (Ayarlar → yt-dlp'yi güncelle ile elle de).

---

## Kaldırma

```bash
# Linux
bash ~/.local/share/video-muzik-indirici/uygulama/install-linux.sh --kaldir
# macOS
bash ~/Library/Application\ Support/VideoMuzikIndirici/kurulum/uygulama/install-macos.sh --kaldir
```

Betik önce onay ister, uygulamayı ve sanal ortamı siler, ardından **ayarların da silinip silinmeyeceğini** sorar. İndirdiğiniz videolar ve müzikler **silinmez**. macOS'ta Homebrew ile kurulan Python ve ffmpeg, başka programlar da kullanabileceği için yerinde bırakılır.

---

## Betik seçenekleri

| Seçenek | Ne yapar |
|---|---|
| *(seçeneksiz)* | Normal kurulum (zaten kuruluysa yeniden kurar / onarır) |
| `--guncelle` | Yalnızca uygulamayı ve Python paketlerini günceller; şifre istemez, soru sormaz |
| `--kaldir` | Uygulamayı kaldırır |
| `--surum v2.2.0` | Belirli bir sürümü kurar |
| `--dal main` | Bir daldaki en yeni (henüz sürüm olarak yayınlanmamış) kodu kurar |
| `--kaynak KLASÖR` | Bilgisayardaki bir kaynak klasöründen kurar (geliştirme) |
| `--evet` | Bütün sorulara "evet" der (gözetimsiz kurulum) |
| `--yardim` | Yardımı gösterir |

Tek komutla kurulumda seçenek vermek için: `curl -fsSL …/install-linux.sh | bash -s -- --evet`

---

## Dosyalar nereye kurulur?

### Linux

| Konum | İçerik |
|---|---|
| `~/.local/share/video-muzik-indirici/uygulama/` | Uygulama dosyaları ve kurulum betiğinin kopyası |
| `~/.local/share/video-muzik-indirici/venv/` | Python sanal ortamı (PySide6, yt-dlp) |
| `~/.local/bin/video-muzik-indirici` | Başlatıcı / terminal komutu |
| `~/.local/share/applications/video-muzik-indirici.desktop` | Uygulama menüsü kaydı |
| `~/.config/VideoMuzikIndirici/` | Ayarlar, yarım kalan kuyruk, günlük dosyası |
| `~/Downloads/Video Muzik Indirici/` | Varsayılan indirme klasörü |

### macOS

| Konum | İçerik |
|---|---|
| `~/Applications/Video Muzik Indirici.app` | Uygulama paketi (Launchpad'de görünür) |
| `~/Library/Application Support/VideoMuzikIndirici/kurulum/` | Uygulama dosyaları ve Python sanal ortamı |
| `~/Library/Application Support/VideoMuzikIndirici/` | Ayarlar, yarım kalan kuyruk, günlük dosyası |
| `~/Downloads/Video Muzik Indirici/` | Varsayılan indirme klasörü |

Kurulum **yönetici izni gerektirmez**; yalnızca eksik sistem paketleri (Linux) ve Homebrew'un ilk kurulumu (macOS) için şifre istenir.

---

## Sorun giderme

| Sorun | Çözüm |
|---|---|
| `curl: command not found` | `wget` ile kurun (yukarıdaki not) veya `sudo apt install curl` |
| "Python 3.9+ bulunamadı" | Dağıtımınızın paket yöneticisiyle `python3` kurun (eski dağıtımlarda `python3.9` / `python3.10` paketleri) |
| "Sanal ortam oluşturulamadı" (Ubuntu/Debian) | `sudo apt install python3-venv` (betik bunu kendisi önerir) |
| Uygulama açılmıyor, terminalde `qt.qpa.plugin: Could not load the Qt platform plugin "xcb"` | Betiği yeniden çalıştırın (eksik kitaplıkları kurar) veya: `sudo apt install libxcb-cursor0 libxkbcommon-x11-0` |
| Uygulama menüde görünmüyor | Oturumu kapatıp açın; veya terminalde `video-muzik-indirici` ile açın |
| `video-muzik-indirici: command not found` | `~/.local/bin` PATH'inizde değil: `echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc` ve yeni terminal açın |
| Önizlemede ses / görüntü yok (Linux) | PulseAudio veya PipeWire'ın çalıştığından emin olun; videonun kendisi yine indirilebilir |
| Fedora'da bazı videolar dönüştürülmüyor | Fedora'nın `ffmpeg-free` paketi bazı kodlayıcıları içermez. RPM Fusion'ı ekleyip `sudo dnf install ffmpeg --allowerasing` ile tam ffmpeg kurun |
| macOS'ta "Homebrew kurulamadı" | https://brew.sh adresindeki komutla Homebrew'u kurup betiği yeniden çalıştırın |
| Hata ayrıntısını görmek | Uygulamayı terminalden açın (`video-muzik-indirici` veya `~/Applications/Video\ Muzik\ Indirici.app/Contents/MacOS/video-muzik-indirici`); hata mesajları terminalde görünür |

Sorununuz çözülmediyse [GitHub Issues](https://github.com/mehmet-cizmeci/video-muzik-indirici/issues) sayfasından bildirin: dağıtımınızı / macOS sürümünüzü ve betiğin çıktısını ekleyin.
