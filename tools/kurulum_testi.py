"""Kurulum testi (GitHub Actions'ta Linux / macOS için; Windows'ta da çalışır).

Kurulum betiğiyle kurulan uygulamayı, kurulan sanal ortamın Python'uyla sınar:
araçların bulunması, ayar klasörü, sürüm, betikle güncelleme kipi, SVG ikonlar, pencerenin açılması (ekran görüntüsü),
gerçek bir indirme (ffmpeg ile mp3'e dönüştürme) ve indirme iptalinde alt süreçlerin sonlanması.

Kullanım:  <venv>/bin/python tools/kurulum_testi.py <kurulu-uygulama-klasörü> <ekran.png>
Ortam:     QT_QPA_PLATFORM=offscreen (ekransız makinede)
"""
import os
import queue
import subprocess
import sys
import tempfile
import time

APP, SHOT = sys.argv[1], sys.argv[2]
sys.path.insert(0, APP)
tmp = tempfile.mkdtemp(prefix="vmi-kurulum-testi-")
os.environ["XDG_CONFIG_HOME"] = os.path.join(tmp, "config")   # Linux'ta gerçek ayarlara dokunma
os.environ["APPDATA"] = os.path.join(tmp, "config")
hatalar = []


def kontrol(ad, kosul, ayrinti=""):
    print(("  ✓ " if kosul else "  ✗ ") + ad + (f"  ({ayrinti})" if ayrinti else ""), flush=True)
    if not kosul:
        hatalar.append(ad)


import core  # noqa: E402

print(f"Video Müzik İndirici {core.APP_VERSION} — {sys.platform}, Python {sys.version.split()[0]}", flush=True)
ytdlp, ffmpeg = core.find_exe("yt-dlp"), core.find_exe("ffmpeg")
kontrol("yt-dlp bulundu", bool(ytdlp), ytdlp)
kontrol("ffmpeg bulundu", bool(ffmpeg), ffmpeg)
kontrol("ffprobe bulundu", bool(core.find_ffprobe(ffmpeg)), core.find_ffprobe(ffmpeg))
kontrol("yt-dlp çalışıyor", bool(core.ytdlp_version(ytdlp)), core.ytdlp_version(ytdlp))
beklenen = {"darwin": os.path.join("Library", "Application Support", "VideoMuzikIndirici")}.get(
    sys.platform, os.path.join(tmp, "config", "VideoMuzikIndirici"))
kontrol("ayar klasörü platforma uygun", core.CONFIG_DIR.endswith(beklenen), core.CONFIG_DIR)
if os.environ.get("VMI_KURULUM_BETIGI"):
    kontrol("uygulama içi güncelleme kipi = kurulum betiği", core.self_update_mode() == "installer",
            str(core.self_update_mode()))

# --- gerçek indirme: doğrudan mp4 bağlantısı, ses olarak (ffmpeg ile mp3)
URL = "https://www.w3schools.com/html/mov_bbb.mp4"
try:
    info = core.probe(ytdlp, URL)
    kontrol("bağlantı bilgisi (önizleme) alındı", bool(info.get("title")), info.get("title"))
except Exception as e:  # noqa: BLE001
    kontrol("bağlantı bilgisi (önizleme) alındı", False, str(e)[:200])

out = os.path.join(tmp, "indirilenler")
ev = queue.Queue()
dl = core.Downloader(ytdlp, ffmpeg, ev)
job = core.Job(URL, dict(core.DEFAULTS, folder=out, type="Sadece Ses", aformat="mp3", thumbnail=False))
dl.add(job)
son = time.time() + 180
while time.time() < son:
    try:
        k, j = ev.get(timeout=5)
    except queue.Empty:
        continue
    if k == "done" and j is job:
        break
dosya = job.file or ""
kontrol("indirme tamamlandı (mp3)", job.status == "Tamamlandı" and os.path.isfile(dosya) and os.path.getsize(dosya) > 1000,
        f"{job.status} {os.path.basename(dosya)} {job.error[:150]}")

# --- iptal: yt-dlp ve başlattığı alt süreçler birlikte sonlanmalı (Linux/macOS: süreç grubu)
BUYUK = "https://archive.org/download/BigBuckBunny_124/Content/big_buck_bunny_720p_surround.mp4"
job2 = core.Job(BUYUK, dict(core.DEFAULTS, folder=out, type="Video + Ses", vformat="mp4", compat=core.COMPAT_MODES[1]))
dl.add(job2)
son = time.time() + 120
while time.time() < son and not (job2.status == "İndiriliyor" and job2.proc):
    time.sleep(0.5)
pid = job2.proc.pid if job2.proc else None
dl.cancel(job2)
son = time.time() + 30
while time.time() < son and job2.status not in core.FINAL:
    time.sleep(0.5)
kontrol("indirme iptal edildi", job2.status == "İptal edildi", job2.status)
if pid and os.name != "nt":
    time.sleep(1)
    try:
        os.killpg(pid, 0)
        kalan = True
    except ProcessLookupError:
        kalan = False
    except PermissionError:
        kalan = True
    kontrol("iptalde süreç grubu tamamen sonlandı", not kalan)

# --- uyku engelleme açılıp kapanabiliyor
s = core.SleepInhibitor()
s.set(True)
time.sleep(0.5)
s.set(False)
kontrol("uyku engelleme açıldı/kapandı", True)

# --- arayüz: pencere açılır, SVG ikonlar kullanılır, ekran görüntüsü
core.save_settings(dict(core.load_settings(), app_update_check=False, last_update_check=time.time(), folder=out))
import ui_qt  # noqa: E402
from PySide6.QtCore import QTimer  # noqa: E402

app = ui_qt.create_app()
kontrol("ikonlar SVG'den çiziliyor" if os.name != "nt" else "ikon kipi seçildi",
        ui_qt.ICON_MODE == "svg" or os.name == "nt", ui_qt.ICON_MODE)
w = ui_qt.MainWindow()
w.resize(1320, 860)
w.show()


def bitir():
    kontrol("pencere açıldı ve araçlar tanındı", bool(w.ytdlp and w.ffmpeg), w.st_right.text())
    w.grab().save(SHOT)
    kontrol("ekran görüntüsü kaydedildi", os.path.isfile(SHOT), SHOT)
    app.quit()


QTimer.singleShot(1500, lambda: w.url_edit.setPlainText(URL))
QTimer.singleShot(15000, bitir)
app.exec()

print(flush=True)
if hatalar:
    print("BAŞARISIZ: " + ", ".join(hatalar), flush=True)
    sys.exit(1)
print("Tüm denetimler geçti.", flush=True)
