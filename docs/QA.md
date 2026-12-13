# Drive-By Wire · QA

## 0.27.0 · Patlama sonrası ve sahne tekrarı

- 0.26.2 canlı dokunma testi, 390 × 844, Chromium. İlk sahnede Atla sonrası gözlenen sıra `race → trap → complete`. Yaralı Emre ile Aion ve Eren'in yol kenarı görüntüsü kayboluyordu. Artık `roadside` hem atlanan hem normal akışta ayrı bir kayıt noktası. Atla kalan replikleri geçmeye devam eder.
- `tests/browser_mobile_layout.cjs` düşük güçte 320 × 568 ve 568 × 320 boyutlarında üç eşzamanlı girdi, dönüş, Mola, Atla, sahne içinde yenileme ve ikinci etaba otomatik geçişi sınar. `tests/browser_save_replay.cjs` yarım ve bitmiş hikâyede tamamlanan sahneleri izler, kayda ve asıl ilerlemeye geri döner. Chromium yerel web çıktısında iki akış da geçti.
- `test_boss_practice` izleme sonrası disk ve belleği, `test_paged_ui` iki fontta düğme konumlarını, `test_visual_art` 16 yön ve altı pozun sınırlarını, pivotlarını ve yön çeşitliliğini denetler. Fiziksel telefon, Apple Safari ve oyuncu kabulü NOT TESTED.

## 0.26.2 · Dar yatay telefonda dokunma ve düşük güç

- Canlı 0.26.1 (`55dc176`), 568 × 320 CSS px. Mola 39,1 px, mola menüsündeki yedi eylem 32 px. Chromium düşük güçte 320 × 568 açılışında oyun tuvali üst kenarı da aştı ve can metninin üstü kesildi.
- Düşük güç tuvali görünür alana sığar. Yatay dokunmatik mola menüsü iki sütundur. Chromium ve Linux WebKit 26.5 emülasyonunda Mola ve yedi mola eylemi 44,3 CSS px. Joystick, Ateş ve Mayın aynı anda çalışır. Ekranı çevirirken mola açılır, üç girdi temizlenir, Devam'dan sonra yeni dokunuş kabul edilir.
- Godot 4.6.3, 35 takım ve 3.305 kontrol PASS. Canlı 0.26.1 Chromium telefon emülasyonu iki etabı ve finali tamamladı. Yankı-02 turunda dokuz saldırı, ön ve arka faz, zafer ve uçurumda ekran dönüşü gözlendi.
- Chromium regresyonu `DBW_URL=http://127.0.0.1:8915 node tests/browser_mobile_layout.cjs`. WebKit ölçümünde menüler için tarayıcı dokunuşu, çoklu tutuş ve bırakma için sentetik DOM dokunma olayları kullanıldı. Bu Linux ortamındaki WebKit yazılım çizicisi `glBlitFramebuffer` uyarısı da verdi. Fiziksel iPhone ve Apple Safari NOT TESTED.

## 0.26.1 · Etap temposu ve okunurluk

- Cam Ormanı ilk darbeyi önden gelen, tek kasa taşıyan kamyonla tanıtır. Buzlu Arşiv önce arkadan yaklaşan araçları, sonra öndeki kasa ve arkadaki baskıyı birleştirir. 2.100/2.550 m ve 35/44 giriş korunur. İlk ikmaller tehdit dizisine göre kaydırıldı.
- Yol takvimi trafik dalgaları ve ikmali sahneden bağımsız işler. Araç seçimi ve düşman hareketi önceki fizik ve rastgelelik kaynaklarını kullanır. Boss öncesi sınır, şerit, yük ve dönüş verileri doğrulanır.
- Portre boss savaşında telsiz kutusu gövdeden kalkar. Replikler tam halde yol günlüğündedir. İki yönlü boss atlasında gövdeye sabit metal aşınma pikselleri ve ortak iki texel hedefi kullanılır.
- Yerel Chromium 156 SwiftShader, 320 × 568, aynı makinede ardışık 165 kare örnekleri. 0.25.1 → 0.26.1 p95 Cam Ormanı 16,7 → 16,8 ms, Yankı antrenmanı 16,8 → 16,7 ms, uçurum kontrol adımı 16,7 → 16,8 ms. PCK 41.453.208 → 41.721.784 bayt. Bu PC emülasyonu fiziksel telefon ölçümü sayılmaz.
- Tam klavye turu 0.26.0 adayında PASS. İlk 0.26.0 dokunmatik turu 2. etap 845 m'de hasarla sona erdi. 0.26.1'de 711–796 m bandında iki kamyon ayrıldı, 666 m'ye kalkan kondu. Fiziksel iOS/Android, kumanda ve beş yeni oyuncu testi NOT TESTED.

## 0.26.0 · Deneme sürüşü ve yönlü boss

- Klavye masaüstü ve Chromium 320 × 568 dokunmatik emülasyonunda ? → Sürüşü dene, şerit → Ateş → Mayın → sonuç → ana menü PASS. Alıştırma öncesi/sonrası kayıt değişmedi.
- Godot boss denetiminde kapalı zırh sekmesi, sekiz atlas yönü, gerçek mermi çıkışı, dört kamera yönünde portre manevra kadrajı ve iki fazda arka çekirdek doğrulandı. Can tabanı 380 / 480.
- Özgün zırh sesi ve mevcut CC0 boss müziğinde saldırı işaretlerine yer açan kısa ses kısılması eklendi. Kulakla dinleme, fiziksel cihaz ve gerçek oyuncu testleri NOT TESTED.

## 0.25.2 · Kayıt koruması

- REG-REPLAY: 0.24.0 canlıda ikinci etaptaki 3.140 hikâye puanı, Bölümler → İlk etaptan oyna ile silindi ve yenilemede geri gelmedi. 0.25.1 aynı yazma yolunu taşıyordu. Etap tekrarı antrenman gibi bağımsız çalışır. Yeni hikâye onay ister ve kalıcı antrenman, rekor, araç ve ayarları korur.
- Godot kitap akışı final profilinde tekrar galibiyeti, yenilgi, yeniden deneme ve galeriye dönüşten sonra tüm kaydı karşılaştırır. Chromium 320 × 568 ve 1280 × 720 iki ayrı kayıtta gerçek düğmelerle tekrar ve yenileme sonucu PASS.
- Web yardımı Shift+Tab ve F1 ile açılıp Escape ile tuvale döndü. 320 CSS px portrede Mola en az 44 CSS px ve ekran yataya döndüğünde hâlâ açık. Fiziksel dokunmatik, fiziksel kumanda ve ekran okuyucu NOT TESTED.

## 0.25.1 · Daha az yazı

Godot 4.6.3 native 35 takım ve 2.973 kontrol PASS.

- UI-25-05: etap sonu kutusunda yedi satır vardı (rota adı, hedef, güven, sonuç cümlesi). Şimdi en fazla dört satır: sonuç, puan/rekor, mesafe/düşman, tek Omega-3 cümlesi. Kutu yatayda 380 × 250 → 340 × 148 birim. Güven ve rota hedefi kayda yazılmaya devam eder; cümle yol günlüğünde kalır.
- UI-25-06: Mola'daki açı düğmesi "Açı: Açı Oto" diye tekrar ediyordu, artık "Açı Oto".
- UI-25-07: ayarlar başlığındaki "Sana göre bir yol" eki kaldırıldı. Telefonda tek sayfaya sığan ayarlarda "1 / 1" ve Önceki/Sonraki satırı gizlenir.
- UI-25-08: Garaj'ın alt bilgisi "v · Güven · Sefer · Rekor · En uzun" → "v · Rekor". "13 etaplık hikâye" satırı ve boş zemin kutusu kaldırıldı. "Hızlı sürüş · Space" düğmesi "Oyna" oldu.
- Chromium klavye ve dokunmatik tam oyun turları ve browser_road_camera PASS, konsol hatası yok.
- Fiziksel cihaz ve insan testi NOT TESTED.

## 0.25.0 · Araba seç, oyna

Godot 4.6.3 native 35 takım ve 2.973 kontrol PASS.

- UI-25-01 (ilk kanıt, 0.24.0 Chromium 1280 × 720 ve 390 × 844): başlıkta altı düğme, iki satır tanıtım ve kontrol metni vardı. Yola çıkmak için Oyna → Atla → Yola çık, yani üç basış gerekiyordu. Sürüşte büyük konuşma kutusu, Açı ve Mola düğmeleri ve "SÜRÜŞ · 4 YÖN" etiketi vardı. Şimdi başlıkta araba seçici (< araba >), tek birincil Oyna ve tek satır Garaj · Bölümler · ? · Ayarlar var. Araba seçimi kayda yazılır; araba görseline basınca dört açılı galeri açılır.
- UI-25-02: Oyna, ara sahne sonrası ve yeniden deneme hazırlık ekranı olmadan yola çıkar. Chromium ölçümünde Oyna basışından yol ekranına 0,9 sn. Hazırlık konuşması yol günlüğünde kalır.
- UI-25-03: Açı seçimi Mola menüsüne taşındı (V ve sağ çubuk korunur). Sürüş etiketi kaldırıldı. Etap başlığı ilk 5 sn ve boss sırasında görünür. Skor ve mesafe tek satırda. Konuşma kutusu 112 → 62 birim (yatay), sayfa sayacı kısa "1/3". Mola menüsü: Devam, Ayarlar, Yeniden sür, Ana menü, Açı, Yol günlüğü.
- UI-25-04: araba adı etiketi oluşturulurken sıfır genişlikte kelime kaydırması yüzünden 237 birim yüksekliğe kilitleniyordu; arka plakası sahnenin dibine uzuyordu. Tek satır yapıldı.
- Yardım tek sayfaya indi; tek sayfalık okuyucuda Önceki/Sonraki satırı gizlenir.
- test_ui_readability skor/mesafe/etap başlığı çakışmasını ilk yerleşimde FAIL verdi, düzeltildi.
- Chromium klavye ve dokunmatik tam oyun turları PASS, konsol hatası yok. browser_road_camera masaüstü ve dikey ekranda Mola → Açı yoluyla dört yön PASS.
- browser_warnings yeni akışta PASS. browser_forge, browser_quality, browser_perf, browser_truck_hatch, browser_update ve browser_vehicle_stack yeni akışa uyarlandı, bu sürümde çalıştırılmadı: NOT TESTED. browser_smoke eski sabit koordinatlar kullanıyor, güncel değil: NOT TESTED.
- Fiziksel telefon, gerçek kumanda, insan eğlence testi ve canlı Pages NOT TESTED.

## 0.24.0 · Okunur HUD, dik otomatik kamera, dikişsiz kenar

Godot 4.6.3 native 35 takım ve 2.978 kontrol PASS.

- HUD-24-01: telefon portresinde skor ve mesafe kutusu 16 birim, yazı 12 punto idi. Chromium hud_contract ilk FAIL kanıtı "HUD text fits: score"; Godot Label tek satırdan kısa kutuda hiçbir şey çizmedi. Kutular 20 birime büyütüldü, yerleşim çakışmaları yeniden düzenlendi. test_ui_readability tek satırlık kutularda yükseklik ≥ 1,4 × punto koşulunu denetler.
- CAM-24-01: otomatik kamera portrede dik kalır; yatayda aşağı yön ve 180° adım yoktur. Her dönüş 24 m önce "YOL DÖNÜYOR" bildirimiyle duyurulur. test_camera_auto 15 kontrol PASS. Chromium klavye turunda yönler [0,1,3] ve [0,3,1], dokunmatik portrede [0].
- EDGE-24-01: yatay ara sahne yarışında kenar dolgusu. Negatif genişlikli ayna çizimi web çizicisinde çizilmedi; ilk FAIL kanıtı dış %10 bantlarda sideVoidRatio 0,99. UV ile çevrilmiş poligon kullanıldı, oran 0,055. Kaynak karonun sol sütunundaki üç birimlik koyu kenar ayrı bir dikiş çizgisi yapıyordu; sol kenar şeridi bu sütunu örter. Aynalı şeritlerin bıraktığı gözle seçilen simetri ekseni de kaldırıldı: kenar artık sol ve sağ manzara bantlarını sırayla, dikey kaymayla ve 16 birimlik yumuşak geçişle diziyor. Yeni yerleşimde klavye turunda oran 0,028; ara sahne ekran görüntüsünde ayna ekseni veya sert dikiş görülmedi.
- HINT-24-01: masaüstü kontrol ipucu yalnız ilk 12 saniye, kutu/menü kapalıyken görünür.
- KR-02 yanlış bulgu: Bull Bar main’de zaten retired idi; denetim çıktısı kesildiği için yanlış raporlandı, kod değiştirilmedi.
- Kullanılmayan çarpma/hız/sıyrılma dalları kaldırıldı. Garajda sunulan her yükseltmenin canlı sürüş değerini değiştirdiği test edilir. Boss canları 380/480/620 (~1,9 kat). Kusursuz otomatik pilotla boss süresi 14 → 21 sn ve 17 → 22 sn.
- Başlık ekranı portrede biyom arka planı ve kadroyu panel içinde gösterir.
- Chromium klavye (1280 × 720) ve dokunmatik (390 × 844) tam oyun turları PASS, konsol hatası yok, iki boss ve iki ara sahne tamamlandı. browser_road_camera masaüstü ve portrede dört yön, galeri ve yeniden açılış PASS.
- Fiziksel telefon, gerçek kumanda, insan eğlence testi, kulakla ses dengesi ve canlı Pages NOT TESTED.

## 0.23.0 · Etap temposu, boss ve antrenman

Godot 4.6.3 native 34 takım ve 2.898 kontrol PASS.

- İlk 700 m aynı girişlerden Chromium klavye ve dokunmatik ile ölçüldü. Tek örnekli klavye karşılaştırmasında en uzun baskısız aralık 89 m → 59 m, dokunmatikte 48 m → 57 m oldu. Dokunmatik örneğinde hasar olayı 4 → 2, 700 m canlılığı 123 → 135 oldu. Trafik ve ikmal değişkenliği nedeniyle bu değerler oyuncu kabulü sayılmaz.
- Tüm etap takviminde arka arkaya planlı girişler arasındaki en uzun süre Cam Ormanı’nda 9,5 sn, Buzlu Arşiv’de 11 sn. Her rotada altı elle yerleştirilmiş ikmal var. Godot akış testi bunların boss başlangıcından önce doğduğunu denetler.
- Boss karşılaşması 155 kontrolü geçti. Mühür’ün şerit uyarıları, Yankı’nın arka atışları, çekirdekler ve dört yöndeki namlu/mermi eşleşmesi denendi. Chromium odak turunda iki boss görseli, ses seviyesi geçişi ve mola gözlendi.
- Antrenman 22 native kontrolü geçti. Chromium masaüstünde Mühür, dokunmatik portrede Yankı, gerçek mayın girişi, tekrar deneme, çıkış, yeniden açılış ve kayıt eşitliği denendi.
- Chromium 156’da klavye ve dokunmatik tam oyun turları PASS. İki boss ve ara sahneler tamamlandı, yeniden açılış kapanış kaydına döndü.
- Aynı makinede sırayla çalıştırılan 1280 × 720 Chromium SwiftShader karşılaştırmasında 0.22.0 → 0.23.0 soğuk açılışı 2.900 → 2.153 ms, Cam Ormanı kare süresi p95 16,7 → 16,7 ms. İki sürümde beşer yeniden sürüş PASS. Web PCK 41.441.016 → 41.452.248 bayt.
- Fiziksel telefon, gerçek kumanda, kullanıcı kabulü ve kulakla ses dengesi NOT TESTED.

## 0.22.0 · Uzun etaplar ve altı şerit

Godot 4.6.3 native 33 takım ve 2.779 kontrol PASS.

- 2.100 m ve 2.550 m hedefleri gerçek boss zaferi, ara sahne ve kayıt akışı üzerinden kontrol edilir. Cam Ormanı’nda 35, Buzlu Arşiv’de 44 planlı düşman girişi bulunur.
- Altı şerit, 512 dünya birimi asfalt, iki kat yatay sürüş aralığı ve dört kamera yönünde dış şeridin dar ekranda görünürlüğü kontrol edilir.
- Üç düşman aracının gövdesi, çarpışma kutusu, atış ve kamyon kapağı çıkışı %80 ölçek kullanır. Aion’un ve boss’ların gövde ölçeği korunur.
- Yedi saniyelik skor serisi çarpanı dar ekranda ölçülür. Planlı araç çarpışmadan sonra çekilir ve aynı temas yeni can kaybı oluşturmaz.
- Fiziksel cihaz ve gerçek oyuncu kabulü NOT TESTED.

## 0.21.2 · Aion kokpit çizimi

Godot 4.6.3 native 33 takım ve 2.759 kontrol PASS.

- 168 sürüş ve açılı önizleme karesinde araç alfa silüeti önceki sürümle piksel bazında aynı. Dört dünya atlasında yalnızca üç oyuncu aracının kokpit bölgeleri değişti.
- Godot araç testi üç aracın her birinde altı mavi solungaç ucunu ve beyaz yakayı nötr sürüş karesinden örnekler.
- Chromium masaüstü ve dokunmatik portre emülasyonunda üç araç, iki yönlü araç yatışı, dört kamera yönü ve dört galeri açısı PASS.
- Fiziksel cihaz ve gerçek oyuncu kabulü NOT TESTED.

## 0.21.1 · Tek basışla diyalog atlama

Godot 4.6.3 native 33 takım ve 2.738 kontrol PASS.

- Godot gamepad testi Atla üzerindeki tek A basışıyla Etap sayfasına geçişi ve Yola çık odağını kontrol eder.
- Chromium hikâye testi hazırlıkta tek tıklamayla Etap sayfasını, birinci ara sahnede tek dokunuşla kalan repliklerin geçildiğini ve yarış ile tuzağın oynadığını kontrol eder.
- Godot uçurum testi Atla düğmesinden yolcu çıkışına geçişi ve bunun kayıtla birlikte saklandığını kontrol eder.
- Fiziksel cihaz ve gerçek oyuncu kabulü NOT TESTED.

## 0.21.0 · Kurtarış ve karşılaşmalar

Godot 4.6.3 native 33 takım ve 2.738 kontrol PASS.

- Kurtarış için Godot odak paketi 141 kontrolü geçti. Her araçla yarım dünya pikseli hassasiyetindeki siluet teması, fren geçiş devamlılığı, sol yön, yüzde 90 ayak pivotu, kapıdan çıkış ve sahne kaydı ölçüldü.
- 390 × 844 dokunmatik Chromium emülasyonunda kurtarışın yaklaşması, çarpışması, kapı yardımı ve son repliği doğrulandı.
- İki etapta 700 m ve 850 m ile boss zaferinden sonra doğru ara sahne ve kayıt kontrol edilir. Üç ekran düzeninde ve dört farklı trafik diziliminde toplam 24 otomatik Godot sürüşü planlanan görünür düşman aralığına ulaştı.
- Dört kamera atlası, boss namlu işaretleri, çekirdek fazları ve dört yöndeki kamyon kapağı Godot testlerinde kontrol edilir.
- Fiziksel cihaz ve gerçek oyuncu kabulü NOT TESTED.

## 0.20.0 · Yönlü kamera ve zemin

- İlk ara sahnenin yarış adımı 390 × 844 Chromium portrede yeniden üretildi. Baseline ekran görüntüsünde `#1c3835` dolgunun 17.904 pikseli, eşdeğer aday görüntüsünde 0 pikseli ölçüldü. `browser_linear.cjs` aynı adımı tekrar denetler.
- `test_road_presentation.gd` tüm ana yönlerde ekran yönüne göre sürüşü, şerit sınırlarını ve dokunmatik Açı düğmesinin Mola’dan ayrılığını ölçer. `browser_road_camera.cjs` gerçek galeri ve sürüş girişini, dört elle seçilen açıyı ve yeniden açılışta seçim kaydını kullanır.
- Web PCK 41,6 MB. Geliştirme sırasında paketlenen eski kaynak resimlerin çıkarılması, aynı yeni içerikli ilk paketten yaklaşık 12,7 MB tasarruf sağladı.
- Fiziksel cihaz ve gerçek kullanıcı değerlendirmesi NOT TESTED.

## 0.19.0 · Dünya sprite stack

| Kontrol | Sonuç | Kanıt |
| --- | --- | --- |
| Native Godot 4.6.3 | PASS | 33/33 takım, 2.544/2.544 kontrol. %19 boss ölçeği, ön ve arka yönlerde atlas yoğunluğu, namlu ve mermi konumu, kamyon kapağı, uçurumda araç teması ve karakterlerin sabit ayak noktaları. |
| Chromium Web export | PASS | 1280 × 720 masaüstü ve 390 × 844 dokunmatik portre. Üç araç için seçim, kayıtlı araçla yeniden açılış, sağ ve sol yatış, nötr poz. |
| Dünya atlası | PASS | 2.048 × 2.832 içindeki 110 örneğin tamamı dolu ve birbirinden ayrı. Aion’un araç kaynak yoğunluğu iki katına çıktı. |
| Fiziksel cihaz ve gerçek kullanıcı kabulü | NOT TESTED | Yerel Godot ve Chromium emülasyonu kullanıldı. |

## 0.18.0 · Araç sprite stack

Taban canlı `0.17.0` (`c462dc300bde`). Üç oyuncu aracı için 15 derinlik dilimi, 13 direksiyon pozu ve araç seçiminde 32° açıdan görünüm.

| Kontrol | Sonuç | Kanıt |
| --- | --- | --- |
| Native Godot 4.6.3 | PASS | 33/33 takım ve 2.529/2.529 kontrol. Atlas sınırları, 42 ayrı kare, sprite/hasar merkezi, silah ve mayın noktaları, azaltılmış hareket ve RNG ayrımı. |
| Chromium release export | PASS | 1280×720 masaüstü ve 390×844 dokunmatik portre. Üç araç seçildi, yenileme sonrası kayıtlı araç sürüşte açıldı. Klavye ve dokunmatik joystick ile iki yatış yönü ve düz poza dönüş doğrulandı. |
| Paket | PASS | Araç başına tek hazır sprite. Yerel karşılaştırmada Web PCK 32,37 MB → 32,53 MB. Düzenlenebilir kesit paftası araç kaynakları arasında. |
| Web performansı | PASS | Chromium SwiftShader, düşük güç koşusunda Cam Ormanı p95 16,8 ms. Beş oyun içi yeniden sürüş hata vermedi. |
| Fiziksel cihaz ve kullanıcı değerlendirmesi | NOT TESTED | Chromium dokunmatik emülasyonu kullanıldı. |

Yeniden doğrulama için `bash tests/run_all.sh` ve yerel Web export’a karşı `node tests/browser_vehicle_stack.cjs`.

## 0.17.0 · Forge doğrulaması

Başlangıç GitHub `main` ve Pages `0.16.0` (`3551b72619ee`). Eski yayın, yerel doğrulama ve platform sınırları [0.16.0 QA arşivinde](history/QA-v0160.md).

| Alan | Sonuç | Kanıt |
| --- | --- | --- |
| Native Godot 4.6.3 | PASS | 33/33 takım, 2.427/2.427 kontrol. |
| Yerel Web release export | PASS | Godot 4.6.3. Chromium `156.0.8078.79` masaüstü, dikey ve yatay yükleme. 30 saniye WASM beklemesi ve PCK hata/yeniden dene akışı. |
| Chromium yerleşimleri | PASS | Masaüstü, telefon dikey/yatay, tablet dikey/yatay ve düşük güçlü telefon. |
| Klavye | PASS | İki savaş ve iki ara sahne. Mühür-01 ve Yankı-02 dörder kez saldırdı. Tek replik atlandı ve kurtarış sırasında yenileme doğru adıma döndü. Son regresyon, zafer animasyonunda mesafenin 400 m’de kaldığını denetler. |
| Dokunmatik | PASS | İki savaş ve iki ara sahne. Mühür-01 dört, Yankı-02 altı kez saldırdı. Toplu replik atlamada yarış ve tuzak oynadı. Kurt’un dünya noktası dönüşte korundu. Kapanış yeniden açıldı. |
| Emüle gamepad | PASS | İki savaş ve iki ara sahne, kumandayla okuma, mücadele ve kapanış. |
| Tehdit uyarıları | PASS | Gerçek arka giriş, saldırı hedefi ve ilerleme, mola sırasında sabit kaldı. |
| Müzik | PASS | Chromium oturumlarında üç paketlenmiş OGG kaynağı kullanıldı. Native kaynak testi dosyaların açıldığını doğruladı. [Lisans ve kaynaklar](../THIRD_PARTY_NOTICES.md#music). |
| Fiziksel cihaz, gerçek dinleme ve oyuncu kabulü | NOT TESTED | Tarayıcı girdi emülasyonu ve ses kaynağının oynatılması otomatik kanıttır. |
| GitHub Pages yayını | PASS | `0.17.0` [46345323345 numaralı çalıştırmada](https://github.com/kaansavukduran/drive-by-wire/actions/runs/46345323345) yayımlandı ve canlı açılış doğrulandı. |

## Web performansı

Aynı Linux Chromium SwiftShader ortamı, 1280×720 tarayıcı alanı, düşük güç 640×360 render. Her sahne için gerçek klavye akışına yayılan beş 600 ms örnekleme penceresi. Değerler milisaniyedir.

| Sahne | 0.16.0 p95 / p99 | 0.17.0 p95 / p99 | 50 ms üzeri kare önce / sonra |
| --- | --- | --- | --- |
| Cam Ormanı | 16,8 / 33,3 | 16,8 / 33,4 | 1 / 2 |
| Mühür-01 | 16,8 / 33,3 | 16,8 / 33,3 | 0 / 0 |
| Buzlu Arşiv | 16,8 / 33,4 | 16,8 / 33,3 | 0 / 1 |
| Yankı-02 | 16,8 / 33,3 | 16,7 / 16,8 | 0 / 1 |
| Kurt’un kurtarışı | 16,7 / 16,8 | 16,8 / 16,8 | 0 / 0 |

Ayrı açılış ve yeniden sürüş koşusunda soğuk açılış 2.896 → 2.474 ms, menü p95 33,4 → 33,4 ms. İki sürüm de aynı tarayıcı belgesi içinde beş ardışık yeniden sürüşü tamamladı. Sürüşte ayrılmış WASM belleği her tekrarda 69,73 MB kaldı. Adayın tekrarlarındaki JS heap 13,78–17,33 MB arasında değişti. PCK 30,59 → 32,37 MB oldu. Uçurum parçasını 12 saniyeye indirmek ilk aday PCK’sından 1,28 MB çıkardı. Bunlar bu ortama ait ölçümlerdir.

0.16.0’ın ilk tekrarlı yükleme koşusunda kapanmış yükleme katmanına ilerleme olayı ulaştı. 0.17.0 geç olayı durduruyor. Adayın yenileme ve yükleme kurtarma kontrollerinde aynı hata gözlenmedi.

Yeniden doğrulama için Godot 4.6.3 ile `bash tests/run_all.sh`, Web export için `GODOT_BIN=godot python3 packaging/build_web.py`. Yerel HTTP sunucusuna karşı `DBW_INPUT=keyboard|pad|touch node tests/browser_linear.cjs` ve `node tests/browser_perf.cjs`.
