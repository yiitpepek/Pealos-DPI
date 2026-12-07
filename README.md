# Pealos v3.0 — Unseen. Unstoppable.

[English](#english) | [Türkçe](#türkçe)

---

## English

**Pealos** is a next-generation desktop DPI Bypass & Network Security suite powered by its own native C11 networking engine, built to bypass Deep Packet Inspection (DPI), SNI filtering, and DNS poisoning with zero configuration.

> **Download (Windows x64):** Visit [GitHub Releases](https://github.com/yiitpepek/Pealos-DPI/releases) for the latest installer and portable builds.
> - **Installer (`Setup.exe`):** Standard setup wizard (Start Menu & Desktop shortcuts + auto-updates).
> - **Portable (`Portable.exe`):** Single-file portable executable, no installation required.
> - **One-Click Run (`OneClick.zip`):** Extract and launch directly via `Pealos.exe`.

### Key Features (Pealos Pro v3.0)

1. **Driverless C11 Local Network Engine (`pealos-core.exe`):**
   - Races **20 DPI bypass techniques** per domain simultaneously (`Auto-Race`) and caches the winning strategy per site.
   - **12+ Userspace Strategies:** `auto`, `split-sni`, `disorder-sni`, `split-sni-mid`, `double-split`, `split2`, `tlsrec-sni-mid`, `tlsrec-sni`, `split-disorder-tlsrec`, `multisplit`, `multidisorder`, `multisplit-tlsrec`, `none`.
2. **Packet-Layer Deep DPI Engine (`WinDivert` / `NFQUEUE` — `pealos-core-adv.exe`):**
   - Low-TTL decoy packet injection (`fakeddisorder`, `fakedsplit`, `fake`) for stateful DPI networks.
   - **Auto-TTL** (automatic SYN-ACK hop detection), **Forged TCP RST Drop (`dropRst`)**, **QUIC (UDP/443) Blocking**, **Discord Voice UDP Decoys (`udpFake`)**, and **Packet-Layer TLS Record Splitting (`tlsrec`)**.
3. **Quick Protection Profiles:**
   - **Smart Auto:** 20-technique race + Encrypted DNS.
   - **Gaming & Voice:** Low-latency mode for Discord, Roblox, and online games with app/relay tunneling.
   - **Deep Stateful DPI:** Hybrid TLS record splitting + disorder strategy.
   - **Stealth DNS Only:** Multi-provider Encrypted DNS-over-HTTPS (DoH) without modifying TCP segments.
4. **Live Telemetry HUD & Diagnostics:**
   - Live download speed, active strategy, and learned domain count on the home screen.
   - One-click reachability checks (Discord, Roblox, YouTube, X, GitHub) and DNS cache flush.
5. **Learned Domains & Technique Inspector:**
   - Live table of bypassed domains and winning techniques, peak session speeds, and one-click reset.

### Build & Package

```bash
# 1. Build native C11 engines & fetch WinDivert drivers
node scripts/build-core.js
node scripts/build-core-advanced.js
node scripts/fetch-windivert.js

# 2. Check translations & build Next.js UI
npm run verify

# 3. Build Windows Installer, Portable, and One-Click Run packages
npm run dist:win
```

---

## Türkçe

**Pealos**, derin paket inceleme (DPI) sistemlerini, SNI filtrelemeyi ve DNS zehirlenmesini sıfır yapılandırma ile aşmak için geliştirilmiş, kendi C11 ağ motoruna sahip masaüstü DPI Bypass ve Ağ Güvenliği uygulamasıdır.

> **İndirme (Windows x64):** En güncel kurulum ve taşınabilir sürümler için [GitHub Releases](https://github.com/yiitpepek/Pealos-DPI/releases) sayfasını ziyaret edin.
> - **Installer (`Setup.exe`):** Standart kurulum sihirbazı (Başlat Menüsü & Masaüstü kısayolu + otomatik güncelleme).
> - **Portable (`Portable.exe`):** Kurulum gerektirmeyen tek dosya taşınabilir sürüm.
> - **One-Click Run (`OneClick.zip`):** Çıkarıp `Pealos.exe` ile doğrudan çalıştırabileceğiniz hazır klasör paketi.

### Öne Çıkan Özellikler (Pealos Pro v3.0)

1. **Sürücüsüz C11 Yerel Ağ Motoru (`pealos-core.exe`):**
   - Her alan adı için **20 farklı DPI aşma tekniğini** aynı anda yarıştırır (`Auto-Race`) ve kazanan tekniği site bazında belleğe kaydeder.
   - **12 Kullanıcı Alanı (Userspace) Stratejisi:** `auto`, `split-sni`, `disorder-sni`, `split-sni-mid`, `double-split`, `split2`, `tlsrec-sni-mid`, `tlsrec-sni`, `split-disorder-tlsrec`, `multisplit`, `multidisorder`, `multisplit-tlsrec`, `none`.
2. **Paket Katmanı (WinDivert / NFQUEUE) Derin DPI Motoru (`pealos-core-adv.exe`):**
   - TCP akışını birleştiren derin/stateful DPI sistemleri için düşük TTL sahte (decoy) paket enjeksiyonu (`fakeddisorder`, `fakedsplit`, `fake`).
   - **Auto-TTL** (SYN-ACK TTL mesafesi otomatik algılama), **Sahte TCP RST Düşürme (`dropRst`)**, **QUIC (UDP/443) Engelleme**, **Discord Ses UDP Sahte Paketleri (`udpFake`)** ve **Paket Katmanı TLS Kayıt Bölme (`tlsrec`)**.
3. **Pealos Hızlı Koruma Profilleri (Ana Ekran):**
   - **Akıllı Otomatik (`Smart Auto`):** 20 teknik yarışı + Şifreli DNS.
   - **Oyun & Ses (`Gaming & Voice`):** Discord, Roblox ve çevrimiçi oyunlar için düşük gecikmeli mod + Discord & Oyun/Uygulama Proxy tünellemesi.
   - **Agresif Derin DPI (`Deep Stateful DPI`):** TLS Kayıt Bölme + Ters Sıra hibrit stratejisi.
   - **Yalnızca Gizli DNS (`Stealth DNS Only`):** TCP segmentlerine dokunmadan yalnızca çoklu sağlayıcılı Şifreli DNS-over-HTTPS (DoH).
4. **Canlı Telemetri HUD & Çoklu Platform Tarayıcı:**
   - Ana ekranda canlı indirme hızı, aktif strateji ve öğrenilen site sayısı.
   - Tek tıkla **Discord, Roblox, YouTube, X ve GitHub** erişim/bypass testi ve **DNS Önbellek Temizleme**.
5. **Öğrenilen Alan Adları & Teknik Müfettişi (İstatistikler Paneli):**
   - Hangi alan adının hangi DPI tekniği ile açıldığını canlı tablo halinde görüntüleme, oturum zirve hızları (`Peak Download / Upload`) ve tek tıkla öğrenilen teknik belleğini sıfırlama.

### Derleme ve Paketleme Komutları

```bash
# 1. Yerel C11 motorlarını derle ve WinDivert sürücülerini indir
node scripts/build-core.js
node scripts/build-core-advanced.js
node scripts/fetch-windivert.js

# 2. Çeviri kontrolü ve Next.js arayüz derlemesi
npm run verify

# 3. Windows Kurulum, Portable ve Tek Tıkla Çalıştır paketlerini oluştur
npm run dist:win
```

Çıktılar (`release/` klasörü):
- **`release/Installer/`:** `Pealos-3.0.0-Windows-x64-Setup.exe` (Kurulumlu sürüm)
- **`release/Portable/`:** `Pealos-3.0.0-Windows-x64-Portable.exe` (Kurulumsuz tek dosya taşınabilir sürüm)
- **`release/One-Click Run/`:** `Pealos.exe` + `bin/` (Tek tıkla doğrudan çalıştırılabilir sürüm)
