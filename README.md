# Drive-By Wire · 0.27.0

**Fragaria Interactive · AIONIA**

Omega-3 ile yolu aç, arkadaşlarının sesini dinle. Oyun artık lineer: **1. etap → Emre/Eren ara sahnesi → 2. etap → Kurt’un kurtarışı → Devam edecek.** Karakterler yazılmış sırayla konuşur. Replikleri tek tek ilerletebilir veya atlayabilirsin.

**13 etap planlanıyor. Bu sürümde yalnızca ilk iki etap ve iki ara sahne oynanabilir. 3–13 hazır değildir.** Eski 13 son galerisi kaldırıldı; eski kararlar/kazanılmış kayıtlar yerel kayıt arşivinde korunur.

İkinci ara sahnede yol uçurumda kesilir. Kurt soldan gelip Aion’un aracına yandan çarpar, onu kenardan uzaklaştırır. Kurt iner ve Aion’la araç içindeyken konuşur. Sıkışan kapı yüzünden Aion yolcu tarafından yardım alarak çıkar. Kurt yeni bir araba getireceğine söz verir. Bu sürüm burada biter.

## Oyna

[Yayımdaki web oyunu (GitHub Pages)](https://kaansavukduran.github.io/drive-by-wire/) kendi sürümünü ana ekranda gösterir. Arabanı seçip **Oyna** düğmesine bas. Etap bitince **Ara sahneye geç** ile hikâyeyi izle. **Devam** sıradaki sayfayı açar. **Atla** o sahnedeki konuşmaları geçer. Yarış, patlama, Emre’nin yol kenarında bulunması ve uçurumdaki kurtarış yine oynar.

Daha önce tamamladığın sahneyi **Bölümler → Sahneyi izle** ile başından açabilirsin. Sahne bittiğinde Bölümler’e dönersin. İzleme sırasında kayıt, puan ve hikâye ilerlemesi değişmez.

- PC: oklar/WASD dört yönlü sürüş; fare sol/Space öne ateş; fare sağ/X sınırsız arka mayın; Esc/P mola.
- Gamepad: sol çubuk/D-pad; RT/A ateş, X mayın; menü/seçimlerde yönler ve A, geri B.
- Telefon/tablet: onaylı sabit joystick + bağımsız eylem düğmeleri. Dikey/yatay oynanış ve yön değişiminde güvenli mola.

Çatışmalar 2.100 m ve 2.550 m sürer. Altı şeritli yolda düşman grupları önden ve arkadan gelir. Art arda puan getiren hamleler skor çarpanını yükseltir. Robot durdurulduğunda etap tamamlanabilir. İlkinde Mühür-01, ikincisinde Yankı-02 vardır. Ölüm aynı etap başına döndürür; önceki ara sahne ve kayıtlar korunur. Ara sahneler replik/animasyon adımını kaydeder; yarım kısa hareket yeniden o adımdan oynar. İkinci ara sahne bittikten sonra yeniden açılış da Devam edecek ekranında kalır. Baştan oynamak açık bir düğmedir.

Kısa aksiyon yazıları gerçek metin yüksekliğine sığar. Normal konuşma kutuları daha dar ve kısa; uzun replikler bilgi kaybetmeden sayfalanır. Dokunmatik eylemler en az 44px kalır. Karakterler sabit kaynak ayak temasları ve ortak sahne koordinatları kullanır.

Godot 4.6.3 altyapısı, yüksek ayrıntılı pixel-art kaynaklar, seçilen araç, ses/hareket/font/tema ayarları ve klavye atamaları korunur. Kayıtlar bu cihazdadır; hesap/reklam/telemetri yoktur. Varsayılan koyu tema; Ayarlar’da açık/sistem, font, ses ve azaltılmış hareket seçenekleri vardır. Fiziksel cihaz ve insan oyun dengesi testi yapılmış sayılmaz.

## Geliştirme

Godot 4.6.3 standard ile project.godot dosyasını açıp F5 kullan veya:

```sh
godot --headless --editor --import --quit
GODOT=godot bash tests/run_all.sh
GODOT_BIN=godot python3 packaging/build_web.py
python3 -m http.server 8765 --directory build/web
```

Web’i http://localhost:8765 adresinden aç. HTML’ye çift tıklamak yeterli değildir. Normal girişte `?qa` yalnız salt okunur tarayıcı test durumunu açar; oyun durumuna yazma API’si yoktur.

`tests/browser_linear.cjs`: iki etap, iki ara sahne ve kayıtla devam için gerçek klavye/fare, Gamepad API veya dokunmatik girdileri. `DBW_INPUT=keyboard|pad|touch`, `DBW_URL` ve `DBW_EVIDENCE_DIR` ile çalışır. Eski browser_book/result_pad/touch_boss girişleri bu ortak akışa yönelir. `tests/browser_forge.cjs` altı düzen/input regresyonudur.

[Hikâye ve kayıt](docs/JOURNEY.md) · [Tasarım](docs/GAME_DESIGN.md) · [Kontroller](docs/CONTROLS.md) · [Sanat](docs/ART_BIBLE.md) · [Araştırma](docs/RESEARCH_VEHICULAR_COMBAT.md) · [QA](docs/QA.md) · [Forge](docs/FORGE.md) · [Sürüm](docs/RELEASE.md) · [AIONIA kaynak](docs/AIONIA_CURRENT_REFERENCE.md) · [Mahremiyet](docs/PRIVACY.md) · [Build](docs/BUILD.md)

Kaynaklar: data/story_book.json ve scripts/core/story_book.gd lineer ilerleme; road_story.json ilk ara sahne; cliff_story.json ikinci ara sahne. visual_art.json yeni resimlerin kaynak bölgeleri/hash/ayak temasları; assets/PROVENANCE.json üretim kaydıdır. Kullanıcının talebiyle sonraki kalite/Forge işleri Unslop becerisiyle yürütülür.

Canlı /version.json sürüm/build commit/giriş adresini bildirir. Build başarısı, yayın ve gerçek oynanış ayrı doğrulanır; otomatik Vercel yayını kota tarafından engellenebilir. Önizleme ile public domain aynı kaynak ağacından yayımlansa bile commit/target farkı yayın makbuzunda açıkça yazılır.

0.13.0: Her etap tek biyomdur: ilk etap Cam Ormanı, ikinci etap Buzlu Arşiv.180m’deki otomatik geçiş kaldırıldı; yarış da aynı ormanda kalır. Arkadan gelen araçlar gerçek kamera sınırının150 dünya birimi gerisinden başlar; mevcut araçlar yön değişiminde taşınmaz. Sürüşte yalnız Ateş ve Mayın, çıplak can barı ve kutusuz bildirimler vardır; karakter replikleri panelde kalır. Üç sohbet yanıtı farklı cevap verir, aynı hikâye ve sürüş kurallarına bağlanır. Mevcut Fragaria çileği web/native yükleyicisinde gerçek asset olarak paketlenir.

0.13.1: Kamyon kasasının ortasını açan saldırı resmi yerine sabit arka menteşeli kapılar; kademeli açılış, gerçek arka ağızdan yük bırakma ve kapanış. Gövde/kayıt/kontroller korunur.

0.13.2: Bildirimler ve kontrol ipuçları ayrı alanlarda; çıplak HUD yazısı iki temada okunur. Yön/font değişiminde okunan yer ve ayarlarda düzenlenen satır korunur. Gamepad ipucu gerçek özel atamayı gösterir; proje/web/Linux açıklaması gerçek lineer içerikle uyumludur.

0.13.3: İlk yol kenarı ara sahnesinde yaralı Emre yaklaşık %25 küçültüldü. Orijinal çizim, en-boy oranı, sabit ayak teması ve diğer karakterler değişmedi.

0.14.0: Üç oyuncu aracı için sabit pivot/hitbox üstünde gerçek hareket sözlüğü (zemin gölgesi, yanal direksiyon yatışı, ön teker açısı, far ışığı, atış tepmesi, mayın kapağı sinyali ve ilerleyici hasar dumanı); karşılaştırmalı araçlı çatışma araştırması; GitHub Pages yayınına motor ve dışa aktarılmış tarayıcı doğrulama kapısı eklendi.

0.15.0: Ön ateş isabet kıvılcımları, kamyon arka ağız yük darbesi ve arka mayın tek-olay patlama bütünlüğü (kurulma/sensör halkası + dürüst 60 px şok dalgası); Mühür-01 için açık oyunculuk durumları (gölge, namlu şarjı, ateş tepmesi, toparlanma soğutma penceresi, Faz 2 reaktör halkası) ve Cam Ormanı omuz atmosfer derinliği.

0.16.0: 15 katmanlı özgün prosedürel SFX ve 3 kesintisiz müzik katmanı (yol, boss, "Yan yana" sonrası) ile statik ses önbelleği; Modern Web Guidance kabuk iyileştirmeleri (`viewport-fit=cover`, safe-area, 44 px dokunmatik hedef, azaltılmış hareket ve temiz odak devri); 5 ardışık tekrar performans ölçümü (`browser_perf.cjs`) ve tam Mission 1 teknik kabul doğrulaması.

0.17.0: Hazırlık ve iki ara sahne sabit replik sırasına alındı. Kurt’un kurtarışında fren, yolcu kapısı ve iniş ayrı oynar. İki boss büyüdü ve her fazda uyarı, saldırı ve açık çekirdek döngüsü kullanır. Müzikler oyun paketinden çalınır. [Müzik kaynakları](THIRD_PARTY_NOTICES.md#music).

0.18.0: Üç oyuncu arabası 15 yatay piksel diliminden oluşan sprite stack kullanır. Araba seçimi açılı katman görünümünü, sürüş ise direksiyona göre sola ve sağa yatan pozları gösterir.

0.19.0: Araçlar, karakterler, boss’lar, yol engelleri ve yol kenarı eşyaları dikey piksel katmanlarıyla hacim kazandı. Oyuncu aracının gövde çözünürlüğü 96 × 148 piksel, boss’ların görünür genişliği ve yüksekliği %19 daha büyük.

0.20.0: Altı biyomun yolları yenilendi. Otomatik kamera etap boyunca dört kuş bakışı yönden geçer. Sürüşte Açı düğmesi, V veya sağ analog çubuğa basma yönü elle sabitler. Araç seçimi dört yeni görünüm sunar.

0.21.0: Araçların ayrı tepkiler verdiği, Kurt’un kapıya dönüp Aion’a yardım ettiği uçurum sahnesi. Üç düşman aracı ve iki boss için parça bazlı sprite stack gövdeleri. İki etapta hazırlanmış düşman dalgaları.

0.21.1: Hazırlıkta ve ara sahnelerde Atla düğmesi kalan replikleri tek basışta geçer.

0.21.2: Aion’un araç içi görünüşü onaylanan A tasarımına uyarlandı. Altı mavi uçlu solungaç ve beyaz önlük yakası kokpitte ayrı katmanlarda çizilir.

0.22.0: Etaplar üç kat uzadı. Altı şeritli yol iki kat genişledi. Düşman araçları %20 küçüldü ve iki etaba toplam 79 planlı düşman girişi eklendi.

0.23.0: Etap ritmi ve yerleştirilmiş ikmaller yenilendi. İki boss ayrı saldırılar ve ses işaretleri kullanıyor. Ulaşılan boss, Bölümler ekranından antrenmana açılıyor.
