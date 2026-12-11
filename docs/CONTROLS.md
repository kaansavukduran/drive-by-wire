# Kontroller · 0.17.0

Son açık kullanıcı kararı: sürüşte yalnız Ateş ve Mayın eylemleri. Serbest dört yön hareket ve sabit joystick korunur. Turbo, fren, sıyrılma ve ayrı alan darbesi girişleri kaldırıldı; eski atamalar kayıtta korunur fakat etkin değildir. Kullanıcı seçimini açıkça verdiği için yeniden şema onayı istenmez.

| İş | PC | Xbox / gamepad | Telefon/tablet |
|---|---|---|---|
| Serbest sürüş | Oklar / WASD | Sol çubuk / D-pad | Sabit sol joystick |
| Öne ateş | Fare sol, Space/F | RT / A | Ateş |
| Arkaya mayın | Fare sağ, X | X | Mayın |
| Mola | Esc/P | Start | Mola |
| Menü / sohbet | Yönler, Enter, Esc | Analog/D-pad, A/B | Görünür düğmeler |

Hazırlık ve ara sahneler yazılmış replikleri sırayla gösterir. Devam sonraki sayfaya veya repliğe geçer. Atla, bulunduğun konuşmadaki kalan replikleri tek dokunuşta geçer. Yarış, çarpışma ve iniş animasyonları oynar. Ana menüde Oyna doğrudan yola çıkar. Ana menüdeki ? → Sürüşü dene, kayıt yazmadan şerit değiştirme, ateş ve mayın alıştırması açar. T, Omega-3’e isteğe bağlı yazı kutusunu açar; eski hız/sıyrılma komutları sürüş yeteneğini geri açmaz.

Ateş ve mayın aynı anda kullanılabilir; parmak sahipliği, bırakma/iptal, odak kaybı ve ekran dönüşü basılı girdileri temizler. Mayın sınırsız ve beklemelidir. Atamalar/deadzone mevcut Ayarlar içindedir; yalnız etkin hareket ve iki eylem listelenir. Emekli turbo/tampon yükseltmeleri yeni teklifler arasında görünmez; kayıtları silinmez.

Önceki seçimin tarihçesi [0.12.0 kontrol kaydı](history/CONTROLS-v0120.md). Gerçek platform/test sonucu QA ve yayın makbuzundadır. Gamepad API emülasyonu fiziksel Xbox kanıtı değildir.

## Sürüş kamerası

Mola menüsündeki Açı düğmesi (0.25.0'dan beri yol ekranında değil), klavyede V veya gamepad’de sağ analog çubuğa basma otomatik, yukarı, sağa, aşağı ve sola bakan kuş bakışı görünümleri sırayla seçer. Seçim cihazdaki oyun kaydıyla açılır. Otomatik mod etap yolunda çeyrek dönüşler uygular ve çatışma sonu için yukarı bakan görünüşe gelir. 0.24.0'dan beri otomatik mod dikey telefon ekranında yolu hep yukarı bakar tutar, yolu ekranın aşağısına çevirmez ve 180° dönmez; her dönüşten yaklaşık iki saniye önce "YOL DÖNÜYOR" bildirimi çıkar. Elle seçilen dört yön değişmedi. Azaltılmış hareket seçeneğinde geçişler anlıktır. Kamera dönerken oklar ve joystick ekrandaki yönü izler. Ateş aracın önü, mayın aracın arkası boyunca çalışır.

## Boss antrenmanı

Ana menüde Bölümler’i aç. Hikâyede ulaştığın boss’un Antrenman düğmesini seç. Mühür-01’de işaretli şeritleri boşalt ve açık çekirdeğe ateş et. Yankı-02 arka faza geçtiğinde açık çekirdeğe mayın bırak. Sonuç ekranından aynı boss’u tekrar dene veya Bölümler’e dön. Hikâye ilerlemesi, güven, garaj ödülü ve rekor ayrı kayıtlardır.
