# Drive-By Wire · oyun tasarımı

Oyuncu vaadi: Omega-3 ve arkadaşlarınla iki tehlikeli yolu aç, mola anlarında birbirinizi dinle; hikâyeye kaldığın yerden dön.

Hedef: araç çatışması ve karakter sohbeti seven tek oyuncu. Mevcut Godot 4.6.3, serbest XY sürüş ve onaylı sabit joystick/klavye/gamepad korunur. Yeni motor/framework yoktur.

Başlık ekranında araba seçilip Oyna'ya basılınca etap doğrudan başlar; hazırlık konuşması Mola'daki yol günlüğünde okunur (0.25.0). Cam Ormanı 2.100 m, Buzlu Arşiv 2.550 m sürer. Robot yenildikten sonra sonuç ekranı ve ara sahne açılır. İkinci ara sahnenin ardından Devam edecek ekranı gelir. Oynanabilir içerik iki etap, hikâyenin geliştirme planı 13 etaptır. Replikler sabit sırada ilerler. Devam sıradaki metni açar. Atla kalan replikleri geçer ve hareketli hikâye adımları oynar.

Altı şeritte serbest sürüş, öne ateş ve sınırsız arka mayın temel oynanışı oluşturur. Cam Ormanı takipçilerden şerit değiştirerek kurtulmayı ve kısa ikmal aralıklarını öne çıkarır. Buzlu Arşiv’de çift kamyon düzenleri ve önceden işaretlenen yükler güvenli hattı belirler. Hikâyede kaybedilen sürüş aynı etabın başından denenir. Boss’lar aynı uyarı, ateş ve açık çekirdek döngüsünü korur; 0.24.0’da canları yaklaşık 1,9 katına çıktı, böylece dövüş tek bir pencereyle bitmez. Hikâyede karşılaşılan boss için Bölümler ekranında bağımsız antrenman açılır. Antrenman sonucu hikâye, güven, garaj ödülü ve rekor kayıtlarından bağımsızdır. Sonuç düğmeleri gamepad ile de kullanılabilir.

Koyu tema, tutarlı panel/odak aileleri, daha kompakt metin alanları, değişmeyen 44px eylemler ve kelime kaybetmeyen sayfalama kullanılır. Dekoratif hareket/ses ayrı kapatılabilir. Orijinal paftalardaki kısa oranlar ve ortak piksel işçiliği korunur. Uçurum sahnesinde görünen araç gövdeleri gerçekten temas eder; karakterler sabit ayak köklerine bağlıdır.

Kayıt/migrasyon ayrıntısı JOURNEY.md, kontrol kararı CONTROLS.md, gerçek test kapsamı QA.md. Fiziksel cihaz, yardımcı teknoloji ve insan eğlence testi otomasyona eşdeğer sayılmaz.
