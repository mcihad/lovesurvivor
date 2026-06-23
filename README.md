# Geometric Survivor

Love2D ile çalışan, varlıkları ve sesleri çalışma anında üretilen arena survival oyunu.

## Çalıştırma

```bash
love .
love . --debug
```

## Paketleme

Linux, Windows veya macOS paketi üretmek için:

```bash
make pack linux
make pack windows
make pack macos
```

Windows ve macOS hedefleri ilk çalıştırmada LÖVE 11.5 runtime arşivlerini indirir.
Sürüm etiketini değiştirmek için örneğin `make VERSION=1.0.0 pack linux`
komutunu kullanabilirsiniz. Üretilen dosyalar `dist/` klasörüne yazılır.
Açılmış paket dizinleri ayrıca `.build/package/<platform>/` altında hazırlanır.

## Düşman Tasarım Editörü

Ana menüdeki `Düşman Tasarım Editörü` ile oyundaki düşman şablonları fareyle
düzenlenebilir. Editör; görünüm, can, hız, temas hasarı, ölüm skoru, deneyim,
tehdit gücü, ortaya çıkma seviyesi ve zamanı, dalga ağırlığı, periyodik doğum,
menzilli saldırı, yavrulama, parçalanma ve renk alanlarını içerir.

`ÇİZİM` sekmesinde hazır şekiller yerine tamamen özel bir düşman silüeti
çizilebilir. Kalem modu fare basılı tutulurken serbest çizim yapar. Köşe modu
nokta eklemeyi ve sürükleyerek düzeltmeyi sağlar; sağ tıkla nokta silinir.
Kalem bırakıldığında çizgi sadeleştirilir ve merkezlenir. `DÜZELT`, `YUMUŞAT`
ve `RASTGELE` araçlarıyla silüet ayrıca işlenebilir. Özel polygon noktaları
düşman şablonuyla birlikte kaydedilir.
Çizim tuvalindeki `SNAP` düğmesi açıkken eklenen ve sürüklenen köşeler ızgaraya
oturur. Yanındaki `- / +` düğmeleriyle ızgara yoğunluğu `4`, `8`, `16` veya
`32` bölme olarak ayarlanabilir. Tüm oyun menüleri klavyenin yanında fareyle de
kullanılabilir.

Sol paneldeki `RASTGELE DÜŞMAN` düğmesi tutarlı özelliklere sahip yeni bir özel
şablon üretir. Üretici hızlı, ağır, avcı, menzilli ve elit arketiplerden birini
seçer; can, hasar, hız, yarıçap, ödül ve doğum ağırlığını birlikte dengeler.
`SEVİYE HESAPLA` düşmanın dayanıklılığını ve saldırı baskısını ölçerek çıkacağı
asgari seviyeyi yeniden belirler.

Yerleşik şablonlar `data/enemies.lua` dosyasından yüklenir. Editörde kaydedilen
değişiklikler LÖVE kullanıcı veri dizinindeki `enemy_designs.lua` dosyasında
saklanır ve yeni koşul başladığında kullanılır. Yerleşik düşmanlar silinmek
yerine devre dışı bırakılabilir; yeni özel düşmanlar eklenebilir, çoğaltılabilir
ve silinebilir.

Editörü doğrudan açmak için `love . --editor` komutu da kullanılabilir.

## Kontroller

| Tuş | İşlev |
| --- | --- |
| `WASD` / ok tuşları | Hareket; ok tuşları menü/kart seçimi |
| `Enter` / `Space` | Seçimi onayla |
| `Tab` | Oyun sırasında koşu yetenekleri |
| `Esc` | Duraklat veya geri dön |
| `F11` | Tam ekranı aç / kapat |

Ana menüdeki ve duraklatma ekranındaki `Ayarlar` bölümü ses seviyesini,
tam ekran/çözünürlük/VSync seçeneklerini, azaltılmış görsel efektleri,
arayüz/ipucu görünümünü, odak kaybında duraklatmayı, oyun dilini ve oyun
tuşlarını değiştirir. Varsayılan dil Türkçedir; İngilizce ve Almanca da
seçilebilir. Tuşlar yeniden atanabilir; ayarlar kullanıcı veri dizinindeki
`settings.save` dosyasında saklanır.

Silahlar otomatik ateş eder. Her seviye sonunda sunulan kartlardan biri mevcut
tekil yetenek dalını geliştirir veya yeni bir dal açar. Yetenekler 4. ve 7.
seviyelerde evrim adları ve daha güçlü davranışlar kazanır.

`Yıldırım` rastgele darbe noktalarına elektrik indirir; `Laser` ise baktığı
hedef yönünde düz bir ışında tüm kesiştiği düşmanları deler. `Volt` ile
`Yıldırım` efektleri prosedürel elektrik shader'ı ile çizilir. `Yarık`
kalabalık düşman kümelerinde çekim alanı açar; `Mayın` oyuncunun arkasına
yakınlık patlayıcıları bırakır. `Diken` hasar alınca yakındaki düşmanlara
misilleme yapar; `Yenilenme` kısa süre hasar alınmadığında canı yavaşça
toparlar.

Çoklu Pulse ve Disk atışlarında merkez mermisi korunur; çoklu Laser ışınları
hedef doğrultusunda paralel ilerler. Meteor çarpmaları daha belirgin bir darbe
oluşturur ve zeminde kısa süre kalan çatlaklar bırakır. `Deep Nova` evriminden
itibaren Nova daha sık ve daha güçlü vurur; alan darbesi prosedürel shader ile
çizilir. `Orbit` ilk dört seviyede dört küreye ulaşır; beşinci seviyeden
sekizinci seviyeye kadar yeni küre eklemek yerine giderek daha hızlı döner.

Kalıcı yetenek ağacı artık düz kolonlar yerine birbirini açan uzmanlık
dallarından oluşur. Ana ağacı `Sentez` ile tamamlayınca ikinci katman olan
`Yıldız Ağı` açılır; bu katman Pulse, Volt, Laser, Nova, Orbit, Disk, Meteor,
Yarık ve Mayın gibi silahları daha sert güçlendirir. Tüm katmanları
tamamlamak ayrıca güçlü zirve ve yükseliş bonusları verir.

Otuz beşinci seviyeden itibaren kart havuzuna tekrar edilebilir `Aşırı Yük`
seçenekleri katılır. Normal dallar tamamen dolduğunda hasar, silah temposu ve
dayanıklılık kartlarının üçü birden sunulur. Böylece ileri seviyeler boşa gitmez.
Geç oyundaki elit canı ve temas hasarı artışı da sonsuz koşularda ani bir duvar
oluşturmaması için yumuşak büyüme eğrisine geçer.

Ölen düşmanlardan zaman zaman kırmızı can paketleri düşer; oyuncu yaralıyken
yeniden can kazandırır. Can paketleri yalnızca ihtiyaç varken düşer ve bir
süre sonra kaybolur. Uzayan koşularda ağır düşmanlar ve üçlü mermi atan dev
titanlar arenaya katılır. Titanlar düzenli aralıklarla hızlı yavrular çağırır;
ağır ve bölünen düşmanlar öldüğünde peşine düşen küçük parçalara ayrılabilir.
Üçüncü dakikadan sonra dalga baskısı giderek sertleşir.

Oyuncu öldüğünde sonuç ekranı hemen açılmaz. Dünya kısa süre ağır çekimde
akarken oyuncunun konumunda katmanlı bir patlama oynar; ardından koşu özeti
gösterilir. Bu sinematik ekran titretme kullanmaz.

## Kalıcı Yetenek Ağacı

Her koşu bittiğinde skor, süre ve ulaşılan seviyeye göre `Ustalık` kazanılır.
Ana menüdeki `Kalıcı Yetenek Ağacı` veya oyun sonundaki `Yetenek Ağacı`
seçeneği ile puanlar düğümlere harcanır. Ağaç Dayanıklılık, Çeviklik, Enerji
ve Cephanelik dallarına ayrılır; etkiler yalnızca sonraki koşuda başlar.

`Disk`, `Cryo` ve `Meteor` kartları kalıcı ağaçtaki ilgili lisans düğümleri
alınmadan kart havuzuna girmez. İleri düğümlerin maliyetleri giderek artar ve
zirve düğümü tüm ana dalları gerektirir. Erken düğümler birkaç koşuda açılır;
dallar ilerledikçe maliyetler yumuşak biçimde yükselir. Böylece her koşu
kalıcı ilerlemeye katkı sağlar. Kayıt Love2D kullanıcı veri dizinindeki
`mastery.save` dosyasında tutulur.

İleri Enerji düğümleri `Pulse`, `Needle` ve `Disk` mermilerine yakındaki yeni
hedeflere sekme kazandırır. İleri Cephanelik düğümleri ise ölen düşmanlardan
rastgele yönlere kısa menzilli hasar parçaları saçılmasını sağlar.

Arayüz, Türkçe glifleri yüksek kalitede işlemek için `assets/fonts`
klasöründeki Apache 2.0 lisanslı Noto Sans fontlarını kullanır. Lisans metni
font dosyalarının yanında bulunur.

## Debug Modu

`love . --debug` ile sağ altta FPS, kare süresi, düşman sayısı, toplam can ve
tehdit gücü analizi görünür. Oyun sırasında `Ctrl+Space` kart/yetenek yönetimini
açar. Bu ekranda `R` kartları yeniler, `Tab` aktif silah listesine geçer ve
`Delete` ile temel `Pulse` hariç seçili aktif silah kaldırılabilir.
