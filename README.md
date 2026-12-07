# Pealos v3.0 — Unseen. Unstoppable.

**Pealos**, derin paket inceleme (DPI) sistemlerini, SNI filtrelemeyi ve DNS zehirlenmesini sıfır yapılandırma ile aşmak için geliştirilmiş, kendi C11 ağ motoruna sahip masaüstü DPI Bypass ve Ağ Güvenliği uygulamasıdır.

> **İndirme (Windows):** En güncel kurulum ve taşınabilir sürümler için [GitHub Releases](https://github.com/yiitpepek/Pealos-DPI/releases) sayfasını ziyaret edin.
> - **Installer (`Setup.exe`):** Standart kurulum sihirbazı (Başlat Menüsü & Masaüstü kısayolu + otomatik güncelleme).
> - **Portable (`Portable.exe`):** Kurulum gerektirmeyen tek dosya taşınabilir sürüm.
> - **One-Click Run (`OneClick.zip`):** Çıkarıp `Pealos.exe` ile doğrudan çalıştırabileceğiniz hazır klasör paketi.

---

## Öne Çıkan Özellikler (Pealos Pro v3.0)

1. **Sürücüsüz C11 Yerel Ağ Motoru (`pealos-core.exe`):**
   - Her alan adı için **20 farklı DPI aşma tekniğini** aynı anda yarıştırır (`Auto-Race`) ve kazanan tekniği site bazında belleğe kaydeder.
   - **12 Kullanıcı Alanı (Userspace) Stratejisi:** `auto`, `split-sni`, `disorder-sni`, `split-sni-mid`, `double-split`, `split2`, `tlsrec-sni-mid`, `tlsrec-sni`, `split-disorder-tlsrec`, `multisplit`, `multidisorder`, `multisplit-tlsrec`, `none`.
2. **Paket Katmanı (WinDivert / NFQUEUE) Derin DPI Motoru (`pealos-core-adv.exe`):**
   - İran, Çin ve Türkiye (Superonline vb.) gibi TCP akışını birleştiren derin/stateful DPI sistemleri için düşük TTL sahte (decoy) paket enjeksiyonu (`fakeddisorder`, `fakedsplit`, `fake`).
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

---

## Derleme ve Paketleme Komutları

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

Çıktılar (`release/` klasörü — İngilizce, kullanıcı dostu):
- **`release/Installer/`:** `Pealos-3.0.0-Windows-x64-Setup.exe` (Kurulumlu sürüm)
- **`release/Portable/`:** `Pealos-3.0.0-Windows-x64-Portable.exe` (Kurulumsuz tek dosya taşınabilir sürüm)
- **`release/One-Click Run/`:** `Pealos.exe` + `bin/` (Tek tıkla doğrudan çalıştırılabilir sürüm)
