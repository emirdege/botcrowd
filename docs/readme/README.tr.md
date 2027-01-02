# Botcrowd

[English](../../README.md) · **Türkçe** · [Deutsch](README.de.md) · [Español](README.es.md) · [Português (Brasil)](README.pt-BR.md) · [हिन्दी](README.hi.md)

**Godot oyunun için simüle oyuncular ve buldukları sorunları onaran komutlar.** Botlar dakikalar içinde yüzlerce tur oynar, nerede ve neden kaybettiklerini söyler. Gerisini Claude yapar: fikirden oynanabilir ilk sürüme, zorluk, görünüm, telefon ekranları, kayıt ve mağazalar.

Bu sayfa kısa sürümdür. Resimler, bütün seçenekler ve sınırlar [İngilizce sayfada](../../README.md).

<img src="../demo.gif" width="700" alt="">

## Kur

[Godot](https://godotengine.org/download) 4.5 ya da yenisi ve [Claude Code](https://claude.com/claude-code) gerekir. Claude'u oyununun klasöründe böyle başlat:

```sh
git clone https://github.com/emirdege/botcrowd
claude --plugin-dir /path/to/botcrowd
```

Yeni oyun için boş bir klasör yeter. Sonra kendi sözlerinle yaz. Komutu Claude seçer ya da sen yazarsın.

## Komutlar

| Komut | Sen dersin ki | Sana çıkan |
|---|---|---|
| `/botcrowd:start` | "Strateji oyunu yapmak istiyorum" "Nereden başlayayım?" | Tür, tema ve elindekiler hakkında birkaç soru, ekranların ve gelirin planı, botların da oynadığı bir ilk sürüm |
| `/botcrowd:test` | "Çok mu zor?" "Bazen çöküyor" "Takılıyor" | Simüle oyuncuların yaşadıkları, çökmeler, bozuk kayıtlar ve her betiğin harcadığı süre |
| `/botcrowd:ui` | "Telefonumda kötü görünüyor" | Her ekran beş telefon ve tablet boyunda ölçülür, onarılır, yeniden ölçülür |
| `/botcrowd:look` | "Çalışıyor ama sıkıcı görünüyor" | Kendi oyununda bitmiş, yeni bir görünüm ve oynarken sürümler arasında geçiş |
| `/botcrowd:mobile` | "İlerlemeyi kaydet" "Daha ne eksik?" | Kayıt, dokunma, arama gelince duraklama, ses, ayarlar, çeviri, reklam yerleri |
| `/botcrowd:design` | "Gece balıkçılığı üzerine bir fikrim var" | Benzer oyunlar ve çözümleri, bir tasarım belgesi, oynanabilir bir deneme |
| `/botcrowd:brief` | "Bana kahraman için Blender promptu yaz" | Karakter, animasyon, harita, ekran ve sesler için ölçülü briefler, gelen dosyanın kontrolü |
| `/botcrowd:release` | "Google Play'e koyabilir miyim?" | Ayarlarının mağaza kurallarıyla karşılaştırması ve denenecek bir sürüm |

## Claude olmadan dene

```sh
cd botcrowd
godot --headless --path . --import
godot --headless --path . --script res://addons/botcrowd/run.gd
```

Terimi bilmiyorsan kendi sözlerinle ara. Liste altı dilde: İngilizce, Türkçe, Almanca, İspanyolca, Portekizce, Hintçe.

```sh
godot --headless --path . --script res://addons/botcrowd/terms.gd -- lang=tr find="karakterin kenarı parlasın"
```

## Bilmen gerekenler

- Simüle oyuncular tahmindir. Bölümleri birbiriyle karşılaştırırlar, gerçek oyuncuların kaçının kalacağını söylemezler ve eğlenceyi ölçemezler. Elinde bölüm başına gerçek oyuncu sayıları varsa `calibrate.gd` ikisini karşılaştırır. `try.gd` ise göze batan bir bölümde başka değerler dener ve hangisinin işe yaradığını, oyununu değiştirmeden gösterir.
- Kendi oyununu bağlamak için `addons/botcrowd/templates` içinde üç hazır şablon var: eşleştirme (match-3), platform ve idle. `check_adapter.gd` botlar oynamadan önce bağlantıdaki hatayı söyler, `idle.gd` ise bir idle oyunun 30 gününü oynar. İstersen Godot'un içinden de çalışır: proje ayarlarındaki eklentilerden "Botcrowd"u aç, altta düğmeli bir panel çıkar.
- `goals.gd` oyunun ekonomisini farklı şeyler isteyen oyuncularla dener: yoktan para, tekrar alınan ödül, atlanan bölüm, biriken ya da yetmeyen para, ödeme duvarı ve işe yaramayan ürün arar.
- `story.gd` dallanan bir hikâyenin bütün yollarını gezer: kimsenin ulaşamadığı sahne, çıkmaz ve hiçbir şeyi değiştirmeyen seçim arar.
- Bilgisayar telefon değildir. Yayından önce gerçek bir telefonda dene.
- Araçların çıktısı İngilizcedir, Claude seninle kendi dilinde konuşur.
- Bu çeviriyi Claude yazdı. Yanlış bir cümle görürsen düzeltmen bize yardım olur.

[Katkı](../../CONTRIBUTING.md) · [Lisans](../../LICENSE)
