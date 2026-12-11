# Drive-By Wire · Arayüz kararları

Amaç, küçük telefonda ilk sürüşe hızlı girip saldırı ve karşılık pencerelerini okuyabilmek. Hedef kitle daha önce oynamamış dokunmatik, klavye ve kumanda oyuncuları. Görsel yön, mevcut gece yolu ve araç resimlerini öne çıkaran sakin, keskin ve yüksek kontrastlı bir HUD.

| Parça | Karar ve gerekçe | Değerlendirilen alternatif |
|---|---|---|
| Ana menü | Araç seçici ve tek ana eylem. Kayıt varsa kaldığı etap veya ara sahne eylemde adlandırılır. Yardım, Garaj, Bölümler ve Ayarlar destek satırında. | Önceki zorunlu hazırlık sayfası açılışı uzatıyordu. |
| Sürüş ve mola | Can ve mesafe kısa; tehdit adı ve açık çekirdek koşula bağlı. Portrede 50 Godot birimi 320 px genişlikte en az 44 CSS px. Odak çerçevesi iki birim. | Sürekli rehber kartı portrede tehdit alanını örtüyor. |
| Ara sahne | Metin ve kalan replikleri geçme tek görsel blokta. Film adımlarıyla oyuncu girdisi arasındaki ayrım korunur. | İkinci bir atlama menüsü aynı kararı tekrarlıyor. |
| Tipografi | Sistem UI ve gömülü yedek. Lexend seçeneği metinde, VT323 Fragaria yükleyicisinde. Türkçe ğüşıöçİĞŞ kapsamını Godot testi ölçer. Yardım metni en çok 68 karakter genişliğe yakın. | Gövdenin tamamını pixel font yapmak uzun Türkçe satırlarda okunurluğu düşürüyor. |
| Renk ve hareket | Paylaşılan koyu/açık roller UiSkin'de. Köşesiz birim kenar, 4/8 birim boşluk, iki birimli odak. Uyarı çizgi/şekil/metin taşır, azaltılmış hareket bunları korur. HTML yardımı web kabuğunun aynı temel renklerini kullanır. | Gradyan, cam efekti ve tekrarlayan kartlar sürüş yönü veya durum bilgisi eklemiyor. |

Referans, canlı 0.25.1 menüsü, önceki 320 px ve final görüntüleri ile repodaki UiSkin ve onaylı araç çizimleridir. Harici bir arayüzün düzeni veya kimliği alınmadı. Varlık ve lisans koşulları [CREDITS.md](../CREDITS.md) içindedir.
