# Drive-By Wire · AIONIA sanat kılavuzu

Güncel uygulama 0.11.0 · 13 Kasım 2026 · [Güncel AIONIA referansı](AIONIA_CURRENT_REFERENCE.md). Eski bölümler önceki üretim kaydını da içerir.

## Kimlik ve sınır

Fragaria Interactive ana marka, Fragaria Games yayın markası, AIONIA kurgu evrenidir. Bu kısa oyunda sıcak bir dijital yol arkadaşı ile tehlikeli otoyolun gerilimi yan yana gelir. MOMO'nun ifadesi ve garajın sıcaklığı sevimli yönü; güven/hafıza derinliği; 1.200 metrelik kuşatmayı aşma hedefi ölçek ve risk hissini taşır. Ana evrene yeni tarih, tür veya coğrafya eklenmez.

Fragaria çilek referansı ve 18 karakter referansı indirildi, görüntülendi, boyutları ve SHA-256 özetleri kaydedildi. Başlangıç belgesi son görsel kanon onayının beklediğini açıkça söylüyor. Dosya adındaki canonical ifadesi onay kabul edilmedi. Çilek görseli resmî logo diye yayımlanmadı; yazılı marka hiyerarşisi kullanıldı. Yeni karakter varyantı çizilmedi.

## Oyun için sabit kararlar

- Mantıksal alan 640×360; masaüstü varsayılan 1280×720. Godot GL Compatibility, en-boy oranı korunur. `canvas_items` UI yazısını gerçek ekran çözünürlüğünde tutar; nearest filtre piksel çizimlerini keskin büyütür. 1440p tam 4× varlık ölçeğidir. Tam kat olmayan ekranlarda piksel genişlikleri eşit olmayabilir; bu sınır fiziksel cihaz testini gerektirir.
- Varlıklar mevcut projenin 48×80 araç paftalarını, manifestteki yol/çevre boyutlarını ve karakter paftalarını kullanır. Tüm evrene tek tile boyutu dayatılmaz.
- Palet: mürekkep `#111d2b`, gece mavisi `#23354c`, krem `#fff2df`, nane `#9de1c3`, gül `#f4a8c5`, enerji camgöbeği `#79d4ff`, ödül altını `#ffce70`. Çevrenin mevcut toprak/bakır tonları korunur.
- Panel ve düğmeler ortak UiSkin ile kare kenar, 1–2 piksel çerçeve, belirgin nane odak sınırı kullanır. Yazı Lexend; yalnız eksik oklar için lisanslı ControlSymbols alt kümesi. Bulanık gölge ve yeni asset kolajı yoktur.
- Katı renkler için hesaplanan metin kontrastı: krem/mürekkep 15,41:1; krem/düğme 11,29:1; ikincil metin/devre dışı düğme 5,96:1. Bu hesap bütün olası kareler için otomatik WCAG sertifikası değildir; gerçek ekranlar ayrıca incelendi.
- Onarım artı, enerji şimşek, koruma kalkan biçimiyle ayrılır. Sayı ve yazı rengi destekler. Ayarlar yalnız renkle anlatılmaz; Açık/Kapalı yazılır.

## Animasyon, hizalama ve kamera

Mevcut `assets/MANIFEST.json` kare genişliği/yüksekliği, sütun sayısı, pivot, fps, döngü ve kaynak yollarını taşır. Oyuncu animasyonları `main.gd/ANIMS` içinde 8–16 fps, MOMO ve çevre manifestte tanımlıdır. Sabit kare sayısını artırmak için yapay tekrar eklenmedi.

Ön/arka ateş tehdide yönelir; mermi arabanın hedefe bakan kenarından çıkar. Ateş, hasar animasyonunu veya devam eden şerit değişimi pozunu kesmez. Hareket/çarpışmalar Godot'un 60 Hz fizik adımındadır; render FPS'i ayrı ölçülür. Kamera sabit yukarıdan görünür; yalnız isteğe bağlı kısa darbe sarsıntısı vardır. Mola sırasında dünya ve sarsıntı durur. Arka plan hareketi kapatıldığında dekoratif yol/çevre akışı ve MOMO'nun boşta hareketi durur; yaklaşan düşmanların oynanış hareketi sürer.

## Referanslar ve kullanım

Orijinaller Drive'da değişmeden durur; yerel indirmeler çalışma alanının attachments klasöründedir. Projeye büyük referans atlasları oyun varlığı olarak gömülmedi. `assets/sources/AIONIA_REFERENCES.json` her dosyanın URL'sini, özetini, çözünürlüğünü, renk modunu ve onay durumunu taşır. `assets/sources/.gdignore` referans kayıtlarını runtime kaynak taramasından ayırır.

| Karakter | İncelenen kaynaklar | Bu oyunda karar |
| --- | --- | --- |
| Aion | Ana referans, canonical-base, T poz A/B, turnaround, canonical/motion sprite | Pembe gövde, mavi göz/solungaç uçları, beyaz önlük ve DNA kuyruğu korunur. Arka kuyruk A/B farkı kesinleştirilmedi. Mevcut garaj çizimi değiştirilmedi. |
| Kurt | T poz/modelleme, canonical/motion sprite | Gri/mor kürk, açık göğüs/kuyruk ucu ve mor lanet izi referansı kaydedildi. Yeni görünüm/oynanabilir karakter eklenmedi. |
| Kuzu | v01/v02 pafta, canonical/motion sprite | Krem yün, amber göz, koyu toynak; v02 hale/kitap farkı kayıtlıdır. Son onay varsayılmadı. |
| Baykuş Ömer | Kanatlar açık modelleme, canonical/motion sprite | Kahverengi tüy, krem yüz/göğüs, amber göz korunur. Mevcut garaj çizimi değiştirilmedi. |
| Tavşan Emre | T poz/modelleme paftası | Bej tüy, yeşil göz, açık mavi gömlek, kırmızı kravat, koyu pantolon kaydedildi. Sprite yok; uydurma animasyon eklenmedi. |

Aion/Kurt/Kuzu motion atlasları 1536×1024; görülen 12×8 düzen için 128×128 aday hücreler vardır. Ömer ve canonical atlasların boyutları farklıdır; kullanıcı onayı, kare ayrımı, alfa temizliği ve pivot doğrulaması yapılmadan doğrudan runtime atlası sayılmazlar. Referansların tamamı final kaynak olarak onay bekler. Bu oyundaki mevcut paftaların çizim/lisans kaydı `assets/PROVENANCE.json` ve `THIRD_PARTY_NOTICES.md` içindedir.

## 0.6.0 · İLİN ve Fragaria yükleyicisi

Kullanıcının yeni AI talebiyle İLİN oluşturuldu; [JOURNEY.md](JOURNEY.md) yüz siluetini, paletini ve OYUN/TASLAK statüsünü kaydeder. Eski CRT/MOMO yüzü ve MOMO panosu yeni oyuncu akışında kullanılmaz. Aion, Kurt, Kuzu, Ömer ve Emre kaynakları korunur.

Yükleyici `assets/brand/fragaria-reference.jpg` dosyasını kullanır. 1058×1487, 144131 byte; SHA-256 `e72d624a012cb86e5b21011452fd1a8fb1954b2f19c68b51d8910bebef093828`. Özgün Drive JPG'si değişmeden kopyalandı; çizim yeniden üretilmedi. Siyah arka plan, pixel marka yazısı ve on parçalı ölçülen yükleme çubuğu standardın art direction'ını uygular. Onay klasöründe ayrı final logo/kompozisyon bulunmadı; bu kullanım kesin logo/ANA kanon onayı iddiası taşımaz.

Normal UI tek koyu/açık palet ve sistem tercihiyle çalışır; oyun dünyasının pixel çizimleri tema değiştirince yeniden renklendirilmez. HTML normal metinleri system-ui; native UI SystemFont, Web Canvas gömülü font yedeği; Lexend isteğe bağlıdır. Marka pixel yazısı istisnadır.

0.6.0 oyun simgesi de yeni İLİN çiziminden gelir: `assets/brand/ilin-icon.svg` özgün pixel geometri; `tools/art/render_ilin_icon.gd` PNG çıktısını üretir. Eski MOMO ikonu arşiv varlığı olarak kaldı, uygulama/favicon/export onu kullanmaz. Garajın eski terminal yüzeyi runtime paneliyle kapatılıp İLİN gösterilir; kaynak arka plan değiştirilmez.

Yayın kapısı: bu sürümde özel referansların, kaynak ağacının ve test ekranlarının public GitHub aktarımı onaylanmadı. Yerel geliştirme/inceleme tamamlandı; dal ve uzak önizleme 0.6 olarak yayımlanmadı.

## 0.7.0 · Aion sürücü ve tutarlı dünya koordinatları

Kullanıcı eski sürücüyü değiştirmeyi ve diğer karakterlerle konuşmayı istedi. Ana Aion referansı ve dört karakterin paftaları yeniden incelendi. Yeni araç/portreler AI destekli oyun uyarlamasıdır; mevcut kaynaklar korunur, final ANA kanon varyantı ilan edilmez. Kaynak özeti, orijinal üretim hash'i ve işlenmiş dosya hash'i `assets/sources/OMEGA3_ART.json` içindedir.

- Araç: 4×2 hücre, her hücre 64×96; sabit pivot (32,45), çizim 48×80. Gövde animasyonun alfa sınırına göre hizalanmaz. Oyuncu hitbox merkezi fizik `(car_x,car_y)`; sprite yalnız görüntü için en fazla yarım mantıksal piksele yuvarlanır.
- Ön namlu `(0,-30)`, arka mayın `(0,+30)` aynı fizik merkezine bağlıdır. Namlu parlaması/elektrik görseli araç merkezini izler; fırlatılan mermi ve mayın kendi dünya hareketine geçer. Kamera sarsıntısı bütün dünya katmanına uygulanır; UI CanvasLayer'da kalır.
- 8 ayrı araç pozu vardır: dört sürüş/ifade, iki turbo, bir ön ateş, bir hasar. Yeni yürüme/koşma karakter animasyonları varmış gibi gösterilmez. Sakin göz kırpma yaklaşık 3,8 sn aralıklıdır; azaltılmış harekette dekoratif sürüş pozu sabittir.
- Portre: 3×2 atlas, 64×64 hücre, beş karakter ve bir kullanılmayan hücre. Portreler statiktir. Runtime alfa eşiği 0,94, kare en-boy oranı ve eşit hücreler korunur. Replik boyu portreyi esnetmez.
- Büyük üretimler `tools/art/import_omega_atlas.gd` ile hücre hücre nearest örneklenir. Bu bir oyun varlığı içe alma adımıdır; yeni motor veya renderer değildir. Orijinal üretimler değiştirilmez. Atlas PNG toplamı 131.244 byte; gerçek GPU bellek tahsisi ölçülmüş sayılmaz.

Sabit joystick sekizgen piksel kontur ve ortak UiSkin paleti kullanır. Aynı eylem ailesi eşit ölçü/kenar/boşluk kullanır; joystick, mola ve eylem hitbox'ları için dört native ve altı tarayıcı düzeni denetlenir. [Kontrol kararı](CONTROLS.md).

## 0.7.1 · Sürücü yönü

Aion, kuzeye bakan aracın sürüş yönüne döner. Başın arkası, mavi uçlu solungaçlar ve beyaz önlük görünür; direksiyon ve eller başın kuzeyindedir. Sekiz karelik atlas aynı fizik pivotunu `(32,43.5)` kullanır; yeni çizimin gövde merkezine göre doğrulandı. Silah/mayın çıkış noktaları ve hitbox değişmedi. Üretim orijinali yerelde korunur; oyuna 64×96 hücreler nearest örneklenir. Yeni karelerde sürücü yüzü arkaya çizilmez.

## 0.7.2 · Garaj sahne alanları

Mevcut characters_standing.png değiştirilmez. Ana menü ve garajda Aion ilk satırın ilk karesi, Ömer ikinci satırın ilk karesinde sabit durur. Bu sahne boşta farklı gövde pozları arasında çevrim yapmaz. Sprite2D 72×64 bölge, merkezli X ve (36,61) ayak pivotu kullanır; Ömer kendi merkezinde sola döner. Her karakter ayrı Control alanında, tamamı sığacak şekilde çizilir. Zaman, diyalog veya seçim kareyi/konumu değiştirmez. Dikey/yatay düzen tek yerleşim fonksiyonundan türetilir; UI bu alanları kullanmaz.


## 0.8.0 · Yol robotları ve biyomlar

Üç özgün robot aynı koyu mürekkep/çelik gölge/açık metal paletini kullanır. Mühür-01 sıcak amber zırh/çift namlu, Yankı-02 mavi kanatlı verici, Tasnif-13 pembe ağır gövde siluetindedir. robot_art.gd blokları aynı merkezde çizer; egzost hareketi çekirdeği/hitbox’ı oynatmaz. NPC atlası değişmez. Robot portresinde atlasın alfa kesme shader’ı kullanılmaz; mevcut karakterler aynı shader ve atlasla kalır.

Altı biyomda mevcut yol dokusu korunur; çevrede şehir direkleri, yağmurlu hat, cam ağaçlar, buz kristalleri, santral boruları ve arşiv kabinleri ayrı şekillerle çizilir. Yeni robot/çevre uyarlamaları OYUN/TASLAK; ana evren kanonu ilan edilmez.

## 0.9.0 · Yeni oyun paftaları

`tools/art/author_road_story.py` mevcut yerel Pillow ile özgün piksel geometrisini tekrar üretir; runtime bağımlılığı eklemez. Özel referanslar dışarı gönderilmez. `ROAD_STORY_ART.json` boyut/pivot/fps/hash ve TASLAK statüsünü kaydeder.

- Postacı ve Kuyruklu Yıldız: 64×96 kare, 4×2 atlas; farklı gövde silüetleri, teker/ışık/turbo/atış/hasar kareleri. Aion’un mevcut sürücü resmi runtime’da aynı noktada katmanlanır; karakter yeniden uydurulmaz. Mevcut Yol Arkadaşı aynen korunur.
- Emre tuzak atlası: 8 ayrı 64×96 kare; çatlak, gövde deformasyonu, alev ve duman. Araç pivotu (32,43.5) sabittir.
- Yaralı Emre: 6 ayrı 128×80 kare, 5 fps; nefes, göz kırpma ve uzanan el. Zemin pivotu (64,72) sabittir. Bej kürk, yeşil göz, açık mavi gömlek, kırmızı kravat ve koyu pantolon korunur. Mevcut portre ve paftanın yerine final kanon diye geçirilmez.

Aion’un yer sahnesi mevcut sabit 72×64 ayakta karesini kullanır; yeni yürüme veya diz çökme animasyonu yapılmış sayılmaz. Patlama efekti mevcut sprite sheet’tir. Azaltılmış hareket yaralı karakteri sabit pozda tutar ve dekoratif yarış akışını durdurur; sahne geçişleri çalışır.


## 0.10.0 · Yol kenarı oyunculuğu

0.9.0’ın küçük, düz geometrili yaralı Emre çizimi bu sahnenin duygu ve kimlik gereksinimini karşılamıyordu. Yeni paftalar kürk, dikiş, kumaş kıvrımı, yüz ifadesi ve aynı serin gece/sıcak yol ışığıyla üretildi. Aion’un pembe/mavi solungaçları, beyaz önlüğü ve DNA kuyruğu; Emre’nin bej kürkü, yeşil gözü ve düz kırmızı kravatı korunur. Eren turuncu kürk, uzun kirpik, benek, sivri yanak, koyu ceket ve çizgili kravatla ayrı okunur. Kullanıcının kedi referansı ayrıntı/ışık hedefidir; karakterlere kedi kimliği veya maceracı kıyafeti taşınmaz.

`data/story_cast_art.json` runtime pafta ölçüleri, kaynak temas noktaları, sabit dünya kökleri, klip süreleri ve PNG SHA-256 özetlerini tutar. Meta veri `assets/sources/.gdignore` altında tutulmaz; ilk web denemesinde dışa aktarımın onu atlaması gerçek tarayıcı testinde yakalandı. Normal `data/*.json` ihracıyla düzeltildi.

- Emre: 1536×1024, 3×2, 512×512 hücre, **6 ayrı** nefes/uzanma/göz kırpma pozu. Her kaynak karenin basılı arka ayak noktası ayrı ölçülür; dünya kökü (445,248) değişmez.
- Aion: 1254×1254, 2×2, 627×627 hücre, **4 ayrı** diz çökme/göz kırpma/el uzatma pozu. İki boşta poz ve iki etkileşim pozu vardır; dört karelik yeni yürüyüş iddiası yoktur. Basılı ayak dünya kökü (210,248).
- Eren: aynı 2×2 hücre düzeni, **4 ayrı** ayakta/göz kırpma/diz çökme/battaniyeyle yardım pozu. Sağ ayakkabı kökü (520,248); çömelme gövdenin bu topuk çevresinde bilinçli yer değiştirmesidir. Yardımdan sonra yeniden ayağa zıplatılmaz.
- Arka plan: 1536×1024 orman/yol/enkaz, kaynak destek çizgisi y777. Aktörlerin ayak düzlemi bu yola oturur. Dikey ekranda arka plan kırpılır; UI veya konuşma sayfası dünya köklerini kaydırmaz.

`story_cast_art.gd` Sprite2D bölge/offset/ölçeğini kaynak temasına göre ayarlar; fizik veya dünya kökü alfa kutusundan hesaplanmaz. Gölgeler sabittir. Düşük alfa üretim halesi ortak cutout malzemesiyle temizlenir; gövde hareketi sahte kamera sallantısıyla üretilmez. Azaltılmış hareket nefes/kırpma döngüsünü durdurur, yardım pozunu ve seçimleri korur. Klipler kısa poz tutuşlarıdır; ara kare üretimi veya yürüme animasyonu yapılmış sayılmaz.

Bu paftalar OYUN/TASLAK; özel modelleme paftalarının yerine kesin kanon ilan edilmez. Orijinal referanslar, önceki runtime çizimleri ve kaynak kayıtları korunur. Eski `author_road_story.py` yalnız 0.9.0 geometrik kaynaklarını tekrar üretir; yeni paftaların üreticisi değildir.


## 0.10.1 · İşçilik ve özgün oranlar

Kullanıcı0.10.0’ın ayrıntı/ışık kalitesini beğendi ancak karakterleri paftalara göre fazla olgun buldu. Paftayla karşılaştırmada Emre’nin uzun gövdesi/dar gözleri, Eren’in uzun bacakları/dar yüzü ve Aion’un eklenmiş koyu gömlek/pantolon/boyun kartı doğrulandı. Yeni görseller aynı modelin yalnız küçültülmesi değildir: her pafta özgün referans ve önceki oyun karesinin ayrıntı/ışık örneği birlikte kullanılarak yeniden düzenlendi. Kaynak paftalar public depoya eklenmez.

Aion: geniş yuvarlak yüz, büyük mavi gözler, kısa pembe çıplak uzuv/gövde, beyaz kısa kollu önlük, özgün sonsuzluk/yaprak işareti ve küçük pembe/beyaz/mavi göğüs rozeti. Emre: iri yeşil gözler, yuvarlak krem yanak, iki ön diş, kısa açık mavi gömlek/düz kırmızı kravat/kahverengi kemer ve kısa koyu pantolon. Eren: geniş sivri yanak tüyleri, iri bordo gözler, özgün kirpik/benek/çizgili kravat, kısa ceket ve bacaklar, büyük yuvarlak ayakkabı. Kanon kimliği korunur; yeni oyun paftaları final kanon onayı diye sunulmaz.

Atlas düzenleri ve14 ayrı poz korunur. Yeni gerçek kaynak temasları: Aion(290,552); Emre x450/y405–406; Eren ayakta(360,610), diz çökerken(450,590). Mantıksal dünya kökleri aynıdır; Emre’nin sahne ölçeği0.4375→0.375 ile daha kısa gövde silüetine uyarlandı. Eren’in yeni geniş yüzü/kulakları için portre kaynak kutusu400×400’e açıldı. Arka plan, klip sırası/süreleri ve kamera düzeni değiştirilmedi. Anatomik sadakat elle karşılaştırıldı; bu ölçüm otomatik bir kanon/estetik sertifikası değildir.


## 0.11.0 · Bütün oyunda ortak işçilik

Kullanıcının beğendiği0.10.1 sahne ayrıntısı; Omega-3, altı portre ve sabit garaj aktörü, dört araç gövdesi, düşmanlar, taret, bosslar, altı biyom, garaj ve çatışma nesne/efektlerine taşındı. İşçilik artışı karakteri olgunlaştırmaz: Aion ana referansı; Kurt, Kuzu v01, Ömer, Emre ve Eren paftaları kimlik/oran kaynağıdır. Kuzu’ya onaysız hale/kitap eklenmez. Yeni çizimler OYUN/TASLAK, özel paftalar kaynak olarak public depoda yoktur.

`data/visual_art.json`11 yeni PNG’nin boyut/grid/hash kaydını ve6 karakterin ayrı portre/ayak bölgelerini tutar. `visual_art.gd` yalnız kaynak bölgesi/çizim kaydıdır; giriş, fizik, RNG veya genel oyun motoru sağlamaz. PNG’ler ilk import tamamlandıktan sonra yüklenir; ilk temiz editor taramasını yeni Texture preload hatasına bağlamaz. Ortak canvas cutout malzemesi düşük alfa üretim halesini temizler; tint vertex aşamasında ayrı alınarak dokunun iki kez çarpılıp kararması önlenir.

- Omega-3: aynı split-anten/pusula kanadı/bellek tohumu kimliği,6 sinyal pozu: sakin/kırpma/konuşma/endişe/heyecan/hasar. Gövde boyutu/Control kökü değişmez; durum gerçek konuşma/hasar/mood verisine bağlıdır, azaltılmış hareket dekoratif kırpmayı durdurur.
- Karakterler: iki2×2 pafta,6 özgün tam gövde; Aion/Ömer ek kırpma kareleri kaynakta bulunur fakat sabit garaj döngüsüne sokulmaz. Portreler ayrı ölçülmüş kafa bölgelerini oranı korunarak gösterir; garaj aynı kaynaklardaki gerçek ayak temaslarıyla aynı sabit alanlara oturur. Yüksek çözünürlüklü rawrect değil gerçek globaltransform sınırı doğrulanır.
- Araçlar: üç oyuncu+Emre için4 ayrı sabit gövde. Eski8 karelik gövde döngüsü yeni animasyon diye sayılmaz; hareket/atış/turbo/hasar zamanlaması ve ayrı efektler korunur. Oyuncu gövde kayıt alanı48×74; merkez aynı fizik merkezi, mayın+30 ve namlu çıkışı mevcut dünya kökünden. Sürücü başı/solungaç veya Emre kulakları ileri bakar.
- Düşmanlar: üç türün normal/saldırı pozları; kaynak güney yönlüdür, oyunda dikey çevrilip yol yönü kuzeye bakar. Kamyon arka yük kapağı ve pickup yuvası böyle doğru tarafta kalır. Ayrı taret aynı eski(0,12) yuvasında hedefe döner; mermi/uyarı kuralları değişmez.
- Bosslar: üç özgün silüet/amber-cyan-rose çekirdek, normal ve gerçek uyarı anına bağlı şarj karesi.100×76 mantıksal kayıt, fizik çekirdeği ve HUD sınırları aynı.
- Yol:6 ayrıntılı overhead yüzey. Kaynak dış kenar/iki şerit çizgisi kayıtları138/218/294/376; beş kesit bunları mevcut192/288/352/448 dünya çizgilerine taşır. Dikey atlas kenarından2px temiz iç bölge kullanılır;640px tekrar periyodu aynı dünya hızında akar. Görsel yol ilerlemesi engellerden farklı hızla kaymaz. Biyom değişimi ve azaltılmış hareket kuralları korunur; rastgele blok dekorlar artık üstüne çizilmez.
- Garaj1536 hedefli üretilmiş1672×941 kaynak, aynı640×360 sahne koordinatına oturur; kaynakta terminal ekranı boştur, Omega-3 çalışma anında çizilir. Orijinal logo yeniden uydurulmaz. UI metni/ana eylemler önceki okunabilir tema ve ölçülerini korur.
- Patlama6 gerçek aşama; silah/taret/iki farklı mermi/smoke paftası;8 mayın/ikmal/engel/namlu nesnesi. İkmal şekilleri artı/şimşek/kalkanla ayrılır. İnce hız/uyarı çizgileri işlevsel piksel geri bildirimidir; dekorasyon uğruna büyütülmez.

Toplam55 kaynak hücresi vardır; iki kullanılmayan garaj blink alternatifi dahil tümü55 animasyon diye sunulmaz. Sonuç yalnız atlas önizlemesiyle kabul edilmez; gerçek export, sahne akışı, sabit pikseller, telefon/yatay/tablet ve kontrol ailesiyle doğrulanır. Yeni görsel kaynaklar performansın bütün fiziksel cihazlarda ölçüldüğü anlamına gelmez.


## 0.12.0 · Uçurum ve Kurt

Üç yeni PNG, aynı mevcut pixel-art dilinde özgün oyun uyarlamasıdır; özel Kurt modelleme paftası kimlik/oran kaynağıdır, public depoya eklenmez. Kurt kısa gövdeli, iri cyan gözlü gri/lila kurt; krem göğüs/kuyruk ve mor kol izi korunur. Kıyafet/kitap eklenmez. kurt_scene1261×1247, 2×2, dört ayrı poz: sağa iki yürüyüş, endişeli soru ve sakin güvence. Farklı taban pikselleri visual_art.json içindeki ayrı kaynak ayaklarına bağlanır. Yürümede eyleme bağlı kök ilerler; konuşmada sabittir. Gövdeyi kamera titreşimiyle yürütme yoktur.

cliff1672×941 tek overhead zemin; mantıksal640×360, gerçek kopmuş yol kenarı y108. cliff_cars1254×1254, 2×2: mor Kurt aracı ve üç oyuncu seçimine uygun boş kokpitli hasarlı gövde. Bu dört kare çarpışma animasyonu sayılmaz; çarpışma aynı sahne uzayında iki araç kökünün zamana bağlı hareketidir. Kurt aracı kuzey kaynağından90derece çevrilip sağa ilerler. Yaklaşım Aion318/250→318/168; Kurt76/180→273/168. Darbe ve fren sırasında iki kök birlikte sağa gider; Aion400/198’de durur. Görünen alfa gövdelerinin teması üç gerçek seçili kaynakla ayrıca denetlenir; yalnız ham bölge kutusu ölçülmez. Aion ön tamponu y108’i geçmez.

Sahne dönüşümü viewporta göre hesaplanır; araç, karakter, efekt ve zemin aynı projeksiyondadır. Metin değişimi kaynak köklerini kaydırmaz. Dikey dönüş güvenli mola verir. Dört çizilmiş Kurt pozu dışında yeni yürüme seti iddiası yoktur. Aion mevcut onaylı ayakta gövdesini kullanır. Kaynak hakları/üretim/hash assets/PROVENANCE.json; hücre/temaslar data/visual_art.json.


## 0.13.0 · Görünürlük ve marka

Her çatışma etabı tek atlas bölgesi kullanır: Cam Ormanı2, Buzlu Arşiv3. Ara sahnedeki dostça yarış2 olarak sabittir. Mesafe180 görsel değiştirmez. HUD canı sade10px bar, metrik ve geçici geri bildirimler kutusuz/kontrastlı metin; karakter repliği panelde tutulur. İki eylem düğmesi aynı60px ailede, joystick ayrı sabit yerde.

Arka trafik kaynağı kamera tabanının150 dünya birimi gerisi; ön kamyon kamera tepesinin150 birim ilerisi. Kaynak sprite yarı yüksekliği54 ve kamera ölçeğiyle tamamının görünmez başladığı test edilir. Başlangıç Y’si saklanır; temizlik alt sınırı yeni uzak araçları doğdukları karede yok etmez. Yerleşim değişimi mevcut dünya konumunu değiştirmez.

Fragaria çilek dosyası kaynakla bit düzeyinde aynı:1058×1487 JPEG, SHA256 e72d624a012cb86e5b21011452fd1a8fb1954b2f19c68b51d8910bebef093828.0.13.0 açık isteğiyle bu sembol public yükleyici assetine dahil edilir; yeni çizim veya final logo varyantı üretilmedi. Paketleme dosya eksikse durur; sessizce wordmark’a düşmez. Web/native gerçek ilerleme, hata ve yeniden dene akışları korunur.

## 0.13.1 · Kamyonun arka kapıları

Kamyon artık saldırıda atlasın yanlış orta/tavan açıklığı olan5.hücresine geçmez; bütün döngüde aynı2.hücre gövdesi kullanılır. Yeni resim üretilmedi. İki kapının metal dokusu aynı kamyon atlasından alınır; kapı yüzeyi dikey, menteşe eksenleri arka dikmelerde sabittir. Ortak araç köküne göre menteşeler(-15,48)/(8,48), rijit yaprak11.5, izdüşüm yüksekliği6 ve dışa105derece açılış; yük çıkışı(-3.5,52). Bu kaynak hizası oyunun mevcut flipped gövdesi içindir, evren geneline ölçü dayatılmaz.

0.4sn açılış uyarı sırasında gerçekleşir;0.65sn gerçek bırakma anında tam açıktır,0.12sn geçiş beklemesi ve0.28sn kapanış izler. Saldırı iptalinde aynı köklerden kapanır. Mekanik hareket zamanlamayı anlatır; süs/rasgele titreşim değildir. Kapı animasyonu fizik kökünü/hitbox'ı, saldırı RNG'sini veya hızını değiştirmez. Uyarı ve çıkan gerçek nesne aynı arka ağız merkezini kullanır.


## 0.13.3 · Emre sahne ölçeği

Kullanıcının yalnız küçültme talebi: story_cast_art.json içinde emre.scale 0.375 → 0.28 (74.67%). Altı mevcut kare tek, eşit XY ölçeği kullanır. PNG, kaynak ayak temasları, world[445,248], animasyon ve Aion/Eren verileri değişmez; yeni resim/yeniden çizim yoktur. Yaralı yatay gövde, aynı ayrıntıyla diğer karakterlere yakın boyutta görünür.

## 0.17.0 · Boss ve uçurum atlasları

Boss atlası, 160×120 hücrede (80,60) dünya pivotunu kullanır. Her robot için giriş, zırh, şarj, atış, açık çekirdek, faz ve yenilgi kayıtları vardır. Pozlar saldırı durumuyla değişir. Atış geri tepmesi 0,24 saniyedir, uyarı 1,05 saniye ve çekirdek açıklığı 1,8 saniyedir. Mühür-01 ve Yankı-02 çizimleri 1,35 ve 1,45 ölçek kullanır. Namlu ve uyarı başlangıcı, aynı dünya pivotundaki (±24,21) bağlantı noktalarına bağlıdır. Yan kanatların görünümü hasar alanının dışına taşabilir.

Aion’un iniş atlası üç 96×96 hücre ve (48,82) ayak noktası kullanır. 2,5 saniyelik inişin ilk kısmı kapıya, son kısmı zemine ayrılır. Son kare ile takip eden replik aynı dünya noktasını kullanır. Kurt mevcut dört kayıtlı pozu kullanır. Atlaslar `python3 tools/art/author_forge_0170.py` komutuyla yerel çizimlerden üretilir. Kaynak, boyut ve özetler `data/visual_art.json` ve `assets/PROVENANCE.json` içinde kayıtlıdır.

## 0.18.0 · Araç sprite stack

Yol Arkadaşı, Postacı ve Kuyruklu Yıldız mevcut gövde renklerinden ve açık kokpitlerinden türetilen 15 yatay dilim kullanır. Tekerlek, kaporta ve Aion’un kokpit yüksekliği aynı zemin merkezine göre çizilir. `python3 tools/art/author_vehicle_stacks.py` komutu 48×74 kesit paftasını ve 64×96 hücreli oyun atlasını üretir. Oyun atlasında araç başına 13 direksiyon pozu ve araç seçimi için 32° açıdan bir görünüm vardır. Her birleşik kare tek sprite olarak ve en yakın piksel örneklemesiyle çizilir. Asıl dilim paftası `tools/art/vehicle_stack_sections.png` içindedir.

## 0.19.0 · Dünya sprite stack atlası

- Araç gövdesi 96 × 148 kaynak piksel, hareket hücresi 128 × 192 ve oyun içi hücre 64 × 96. Her oyuncu aracı 15 yatay kesitten oluşur.
- Dünya atlası nesnenin ekrandaki büyüklüğüne göre mantıksal piksel başına yaklaşık iki kaynak piksel kullanır. Küçük mayın 48 × 48, kamyon 112 × 216, Mühür-01 322 × 244 ve Yankı-02 346 × 262 piksellik hücrelere sahiptir.
- Düşman ve NPC araçları, kurtarış araçları, ayakta duran ve canlanan karakterler, boss pozları, silahlar, yol eşyaları ve hacimli dekorlar kendi kesit profilleriyle hazırlanır. Kamera üstüne çizilen bilgi panelleri, portreler, zemin ve ışık efektleri kendi çizim yöntemini kullanır.
- Her boss yönü ve saldırı pozu önceden birleştirilir. Oyun bir nesne için bir atlas karesi çizer. Plaka ayakları, kapı menteşeleri ve karakter temas noktaları kayıtlı pozlarını korur.
- Kaynak üretimi için sırasıyla `python3 tools/art/author_vehicle_stacks.py` ve `python3 tools/art/author_world_stacks.py` çalıştırılır. Kayıtlı sanat dosyaları ve Pillow yeterlidir.

## 0.20.0 · Dört yön ve zemin

Yol dokuları 1.280 × 1.280 piksel ve 640 birimlik dünya periyoduyla üretilir. Şerit çizgileri ve yol kenarları mevcut dünya koordinatlarına kayıtlıdır. Doku kayarken ve kamera dönerken çizim ekranın ters dönüşümle bulunan sınırlarına kadar uzanır. Garaj, uçurum ve Cam Ormanı ara sahnesi, orijinal destek geometrilerine hizalanmış ayrıntı katmanları kullanır.

Dört ana yön için oyuncu ve dünya atlasları aynı yatay kesitlerden ayrı ayrı oluşturulur. Böylece kamera döndüğünde hacmin ışığa bakan yüzü yeniden yansıtılır. Araç inceleme ızgarasında sütunlar ön, sağ yan, arka ve sol yan sırasındadır. [Araç paftası](../assets/art/vehicle_turnarounds.png) · [Düşman ve boss paftası](../tools/art/opponent_turnarounds.png) · [Karakter paftası](../assets/art/cast_views.png)

Karakter paftası ayak işaretine kayıtlı ön, iki üç çeyrek yan ve yeniden boyanmış arka görünümdür. Bu oyun ölçeğinde bir uyarlamadır. Var olan canlandırılmış ara sahne pozları kendi ayak ve temas verileriyle kullanılır. Dört kaynak aracı Pillow ile çalışır: `author_world_stacks.py`, `author_vehicle_stacks.py`, `author_cast_views.py`, `author_road_surfaces.py`.

## 0.21.0 · Rakip gövdeleri

`tools/art/opponent_depth.py` üç araç ve iki robot için parçaların çizimdeki yerini, fiziksel kesit aralığını ve yan yüzey malzemelerini kayıtlar. `python3 tools/art/author_world_stacks.py` dört kuş bakışı atlası, bölge verisini ve [rakipler için dönüş paftasını](../tools/art/opponent_turnarounds.png) yeniden üretir. Gövde ve namlu yükseklikleri kamera yönü değiştiğinde yeniden yansıtılır. Karakter ve temas kontrolü [QA kaydında](QA.md).

## 0.21.2 · Aion’un kokpit görünüşü

Onaylanan A tasarımı 32 × 34 piksel, saydam sürücü kaynağına alındı. Üç araca ayrı kokpit hizasıyla yerleşir. Başın arka silüeti, üç çift mavi uçlu solungaç ve beyaz önlük yakası aynı 15 dilimli sistemle sürüş pozlarına ve araç galerisine yansıtılır. Kokpitteki sürücü ara sahnelerin sağlam araç karelerinde de bu kaynaktan üretilir. Araç dış silüeti ve fizik pivotları korunur.

Yeniden üretmek için sırayla `python3 tools/art/author_vehicle_stacks.py` ve `python3 tools/art/author_world_stacks.py` çalıştırılır.

## 0.23.0 · Telefon ölçeğinde karşılaşmalar

Takipçinin far ve kabin ayrımı, kamyonetin taret çevresi ve kamyonun kasa çizgileri beş düşman karesinde yeniden işlendi. Altı şeridin dış kenarları, yüzeyle aynı periyotta kayan ince metal ve titreşim işaretleri kullanır. Mühür’ün iki tehdit şeridi çizgili birer zemin şekliyle, Yankı’nın arka uyarıları eşkenar dörtgenlerle işaretlenir. Açık çekirdekler ayrı renk ve halka biçimlerinden okunur. Namlu ve mermi dünya bağlantısı, düşman araçlarının %80 ölçeği ve kaynak pivotları korunur.

## 0.26.0 · Boss katmanları

Mühür-01 paletli ağır gövde, Yankı-02 tekerlekli takip aracı. İki atlasın her biri 8 yön × 6 poz taşır. Yatay kesitler hazırlama sırasında birleştirilir. Oyun, kare başına tek kırpılmış sprite çizer. Kaynak hedefi dünya birimi başına iki texel. Gövde büyüklüğü, hava/zemin gölgesi, fizik merkezi ve namlu soketleri dönüş yönünden türetilir.

Yankı omuza girip oyuncunun arkasına geçerken yön ve saldırı durumu ayrı. Portre kamera oyuncuyu ve manevrayı gösterir. Gövde arka konuma oturmadan hedef kilidi kurulmaz. Açık çekirdek halkası, zırh sekmesindeki çelik rengi köşeli işaret ve mayın dalgası ayrı şekiller.
