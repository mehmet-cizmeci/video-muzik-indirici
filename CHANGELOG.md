# Değişiklik Günlüğü

## [2.2.0] — 2026-12-17

Linux ve macOS desteği.

### Yeni
- **Linux kurulum betiği** (`install-linux.sh`): tek komutla kurulum. Ubuntu/Debian/Mint (apt), Fedora (dnf), Arch (pacman), openSUSE (zypper); yalnızca eksik sistem paketlerini kurar (sudo şifresi yalnızca bir şey eksikse istenir), uygulamayı Python sanal ortamına kurar, uygulama menüsüne simgesiyle ekler ve `video-muzik-indirici` komutunu oluşturur
- **macOS kurulum betiği** (`install-macos.sh`): Homebrew ile Python ve ffmpeg, `~/Applications`'a simgeli `.app` paketi (Launchpad'de görünür); Apple Silicon ve Intel
- Linux ve macOS'ta da **uygulama içinden güncelleme**: "Şimdi güncelle" kurulum betiğini güncelleme kipinde çalıştırır ve uygulamayı yeniden başlatır
- Betiklerde `--guncelle`, `--kaldir`, `--surum`, `--evet` seçenekleri
- Her değişiklikte Ubuntu 22.04 / 24.04 ve macOS (Intel ve Apple Silicon) üzerinde otomatik kurulum testi

### Değişen
- Ayarlar ve araç klasörleri platforma uygun yerlerde: Linux `~/.config` ve `~/.local/share`, macOS `~/Library/Application Support`
- Linux/macOS'ta ikonlar açık kaynak Lucide setinden (SVG) çizilir; Windows'taki görünüm değişmedi
- yt-dlp güncellemesi Linux/macOS'ta sanal ortamda pip veya Homebrew ile yapılır
- İndirme iptalinde yt-dlp'nin başlattığı ffmpeg dahil tüm alt süreçler sonlandırılır (Linux/macOS)
- Uyku engelleme Linux'ta `systemd-inhibit`, macOS'ta `caffeinate` ile

## [2.1.0] — 2026-11-23

Her cihazda görüntülü oynayan videolar ve MP4 dönüştürücü.

### Yeni
- **Android uyumlu mod (varsayılan):** Videolar H.264 + AAC MP4 olarak indirilir. YouTube'un yeni **AV1** biçimini Android 9 ve öncesi oynatamıyor, eski cihazlar 60 fps / 1080p videoda görüntüyü gösteremiyordu ("ses var, görüntü yok"). İnen video yine de uyumsuzsa indirme sonunda otomatik dönüştürülür (durum: *Dönüştürülüyor*). İstenirse **Orijinal (en iyi kalite)** seçilebilir.
- **Kare hızı (FPS) seçimi:** 30 fps (önerilen, varsayılan), 25 fps, Orijinal veya 60 fps
- **Dosya adlarını düzelt (varsayılan açık):** Emoji, `｜ ⧸ ：` gibi karakterler ve sondaki `[video kimliği]` dosya adından temizlenir. Bu karakterler bazı telefonlarda dosyanın, hatta tüm klasörün görünmemesine yol açıyordu.
- **MP4 Dönüştürücü** (üst çubuk): Bilgisayardaki videoları (mkv, webm, avi, mov, …) Android / TV uyumlu MP4'e çevirir. Dosya veya klasör ekleme, sürükle-bırak, çözünürlük (720p önerilen) ve FPS sınırı, ad düzeltme, uyumlu olanları kayıpsız kopyalama, satır satır ilerleme ve iptal. **Orijinallere dokunmaz**; çıktılar ayrı klasöre (varsayılan: videonun yanındaki `Android uyumlu` klasörü) yazılır.

### Değişen
- Varsayılan çözünürlük 720p (her cihazda akıcı oynar)
- Kuyruktaki "Tür" sütunu uyumluluk modunu ve FPS sınırını da gösterir
- Seçenek kutularının adları kısaltıldı (ayrıntılar fare ile üzerine gelince görünür)

## [2.0.0] — 2026-11-10

Yeni arayüz, önizleme ve kendini güncelleme.

### Yeni
- **Modern arayüz** (Qt / PySide6): kartlı düzen, koyu ve açık tema (tek tıkla değişir), Windows 11 ikonları, yeni uygulama simgesi, koyu başlık çubuğu
- **Video ve ses önizleme**: bağlantı yapıştırılınca başlık, kanal, süre, görüntülenme, tarih, küçük resim ve en yüksek çözünürlük otomatik gelir; ▶ ile indirmeden izleme/dinleme; tamamlanan dosyaları uygulama içinde oynatma
- **Uygulama güncellemesi**: GitHub'daki yeni sürümü açılışta denetler; tek tıkla indirir, boyut ve SHA-256 ile doğrular, kendini değiştirip yeniden başlar; süren indirmeler kaldığı yerden devam eder; sürüm atlama ve elle denetleme
- **Ayarlar penceresi**: paralel indirme sayısı, tema, uyku engelleme, yt-dlp ve uygulama güncelleme tercihleri, günlük ve ayar klasörü kısayolları
- İndirme kuyruğunda ilerleme çubukları, renkli durum ikonları ve tür ikonları
- Bağlantıları pencereye **sürükle-bırak**
- İndirmeler bitince görev çubuğu bildirimi; sağ altta kısa bilgi mesajları
- Release'lerde güncelleyicinin doğrulaması için `.sha256` dosyası

### Değişen
- Kod ikiye ayrıldı: `core.py` (arayüzden bağımsız çekirdek) ve `ui_qt.py` (arayüz)
- Biten satıra çift tıklamak artık dosyayı önizlemede oynatır (klasörde göstermek için sağ tık → Klasörde göster)
- "Aynı anda" ayarı ana ekrandan Ayarlar penceresine taşındı
- Exe boyutu ~55 MB (Qt ve yerleşik oynatıcı nedeniyle)

### Düzeltilen
- Açılışta seçenekler yüklenirken indirme klasörünün varsayılana sıfırlanabilmesi önlendi

## [1.0.0] — 2026-11-05

İlk herkese açık sürüm.

### Özellikler
- Tek URL veya URL listesi girişi; `.txt` dosyasından liste yükleme
- İndirme türleri: Video + Ses, Sadece Ses, Sadece Video
- Video formatları: mp4, mkv, webm — 240p'den 4K'ya çözünürlük seçimi
- Ses formatları: mp3, m4a, opus, flac, wav — 96–320 kbps kalite seçimi
- Arka planda indirme kuyruğu, 1–5 paralel indirme
- Varsayılan ve seçilebilir indirme klasörü; tüm seçimlerin hatırlanması
- Oynatma listesi indirme (liste adlı klasöre, sıra numaralı)
- Kapak resmi ve etiket gömme, isteğe bağlı altyazı gömme
- Bağlantı kopmasında bekleyip kaldığı yerden devam etme
- Uyku/uyanma sonrası askıda kalan indirmeleri otomatik yeniden başlatma
- İndirme sürerken otomatik uykuyu engelleme
- Uygulama kapatılınca yarım kalan indirmeleri kaydedip sonraki açılışta sürdürme
- yt-dlp'yi tek tıkla veya açılışta otomatik güncelleme
- yt-dlp / FFmpeg yoksa ilk açılışta otomatik kurulum
- Hata ayrıntısı penceresi ve günlük dosyası
- Tek dosyalık Windows exe
