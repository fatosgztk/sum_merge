<div align="center">

# 🍬 Mergemallow

**Aynı sayıları birleştir, tahtada tek top kalsın!**

Flutter ile geliştirilmiş, renkli ve tatlı bir sayı birleştirme bulmaca oyunu.

![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-FF5FA2)
![Seviye](https://img.shields.io/badge/Seviye-100-8C6BFF)

</div>

---

## 📸 Ekran Görüntüleri

<div align="center">
  <img src="screenshots/splash.jpg" width="200" alt="Açılış ekranı" />
  <img src="screenshots/levels.jpg" width="200" alt="Seviyeler" />
  <img src="screenshots/game.jpg" width="200" alt="Oyun ekranı" />
</div>

---

## 🎮 Nasıl Oynanır?

1. **Aynı iki sayıyı birleştir:** Bir topu tut ve aynı sayıdaki komşu topun üstüne sürükle. `2 + 2 = 4` olur.
2. **Sadece yan yana ya da alt alta:** Toplar yukarı, aşağı, sağa ve sola birleşir. Çapraz birleşmez!
3. **Sırayı düşün:** Top, bıraktığın yerde kalır. Hangi tarafa sürüklediğin önemli.
4. **Çarpan topları (51. seviyeden sonra):** `×2`, `×3`, `×4` yazan toplar komşu sayıyla birleşince onu çarpar: `4 × 3 = 12`.
5. **Amaç:** Tahtada tek top kalana kadar birleştir!

> Oyunu ilk kez oynayanlar için seviyeler ekranında el animasyonuyla anlatan isteğe bağlı bir **"Nasıl Oynanır?"** bölümü var.

---

## ✨ Özellikler

- 🧩 **100 seviye.** 3x3'ten 7x7'ye büyüyen tahtalar ve 5 zorluk: Kolay, Orta, Zor, Uzman, Efsane.
- ✖️ **Çarpan topları.** 51–100 arası seviyelerde toplama ile çarpma aynı tahtada.
- ✅ **Her bulmaca çözülebilir.** Seviyeler tersten üretilir, yani her birinin kesin bir çözümü vardır.
- 💡 **Akıllı ipucu.** Çıkmaza girdiysen çözümü kesin olan son duruma geri sarar. Arama arka planda yapılır, oyun donmaz.
- ⭐ **Süreye göre 3 yıldız** ve seviye başına en iyi süre rekoru.
- 🪙 **Yıldız ekonomisi.** Seviye bitirdikçe yıldız kazanılır, ipucu için harcanır.
- 🎁 **Günlük ödül.** Üst üste gelinen gün sayısına göre büyür.
- 🔥 **Kombo.** Hızlı ardışık birleştirmeler kombo sayılır.
- ↩️ Geri alma ve seviyeyi baştan başlatma.
- 👆 **Nasıl Oynanır modu.** Parmak animasyonuyla adım adım, oyuncunun kendisinin denediği eğitim.
- 🌅 Pastel gün batımı teması, birleşmede parçacık patlaması, 3D dönen toplarla açılış ekranı.
- 🔊 Kodla üretilen ses efektleri ve titreşim. İkisi de ayarlardan kapatılabilir.
- 💾 İlerleme telefonda kalıcı olarak saklanır.
- 🔒 100. seviyeden sonra **"Yeni seviyeler yakında"** ekranı, ardından baştan oynama.

---

## 🗺️ Seviyeler

| Seviyeler | Tahta | Zorluk | Yenilik |
|---|---|---|---|
| 1–3 | 3x3 | Kolay | Temel birleştirme |
| 4–8 | 4x4 | Orta | |
| 9–14 | 5x5 | Zor | |
| 15–30 | 6x6 | Uzman | |
| 31–50 | 7x7 | Efsane | |
| 51–60 | 5x5 | Zor | `×2` çarpan topları |
| 61–75 | 6x6 | Uzman | `×2`, `×3` |
| 76–100 | 7x7 | Efsane | `×2`, `×3`, `×4` |

---

## 🛠️ Kullanılan Teknolojiler

- [Flutter](https://flutter.dev) & Dart
- [`google_fonts`](https://pub.dev/packages/google_fonts): Fredoka yazı tipi
- [`shared_preferences`](https://pub.dev/packages/shared_preferences): ilerleme ve ayarların kaydı
- [`audioplayers`](https://pub.dev/packages/audioplayers): ses efektleri
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons): uygulama simgesi

---

## 📁 Proje Yapısı

```
lib/
├── main.dart                  # Uygulama girişi ve tema
├── game/
│   ├── level_config.dart      # 100 seviyenin ayarları
│   ├── puzzle_generator.dart  # Bulmacayı tersten üreten algoritma
│   ├── solver.dart            # İpucu için çözüm arayan algoritma
│   ├── game_state.dart        # Tahta durumu, geri alma, ipucu
│   ├── board_utils.dart       # Komşuluk ve birleşme kuralları
│   ├── progress_store.dart    # Kalıcı kayıt
│   ├── wallet.dart            # Yıldız bakiyesi
│   ├── daily_reward.dart      # Günlük ödül
│   ├── game_settings.dart     # Ses / titreşim ayarları
│   └── sound_fx.dart          # Ses efektleri
├── screens/
│   ├── splash_screen.dart       # Açılış ekranı
│   ├── level_select_screen.dart # Seviye seçimi
│   ├── game_screen.dart         # Oyun ekranı
│   ├── how_to_play_screen.dart  # Nasıl Oynanır modu
│   └── coming_soon_screen.dart  # "Yeni seviyeler yakında" ekranı
└── widgets/                     # Top, buton, arka plan, parçacık efekti vb.
```

---

## 🚀 Kurulum ve Çalıştırma

Bilgisayarında [Flutter](https://docs.flutter.dev/get-started/install) kurulu olmalı.

```bash
git clone https://github.com/fatosgztk/sum_merge.git
cd sum_merge
flutter pub get
flutter run
```

Android için APK oluşturmak:

```bash
flutter build apk --release
```

Oluşan dosya: `build/app/outputs/flutter-apk/app-release.apk`

---

## 🔮 Planlananlar

- [ ] 100'den sonra yeni seviyeler
- [ ] Yeni çarpan türleri ve özel toplar

---

<div align="center">

**Geliştiren:Fatoş 🫶🏻

</div>
