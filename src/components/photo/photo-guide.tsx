/** Standard photo protocol shown wherever photos are taken. */
export function PhotoGuide() {
  return (
    <details className="rounded-md border bg-card p-4 text-sm">
      <summary className="cursor-pointer font-medium">📷 Standart çekim kuralları (sonucun güvenilirliği buna bağlı)</summary>
      <ol className="mt-3 list-decimal space-y-1.5 pl-5 text-muted-foreground">
        <li>Her zaman <b>aynı ışık</b> (tercihen D65 ışık kabini), aynı telefon, aynı mesafe ve açı. Gün ışığı / tavan lambası kullanmayın.</li>
        <li>Telefonun <b>Pro/Manuel modunda beyaz dengesi ve pozlamayı sabitleyin</b>; HDR, filtre, “sahne iyileştirme” kapalı.</li>
        <li>Kartelanın <b>düz ve dokusuz arka yüzünü</b> çekin. Işığı 45° açıdan verin, kamerayı dik tutun; parlama olmasın.</li>
        <li>Mümkünse karede her seferinde <b>aynı beyaz/gri referans kartı</b> bulunsun ve analizde işaretleyin.</li>
        <li>Müşteri numunesini de <b>aynı düzende</b> çekin; en iyisi bizim kartelamızla yan yana, aynı karede.</li>
        <li>iPhone: Ayarlar › Kamera › Formatlar › <b>“En Uyumlu”</b> (JPEG). Fotoğrafı sıkıştıran uygulamalarla (WhatsApp) göndermeyin.</li>
        <li>Numune alanını işaretlerken kenarlardan, gölgeden ve parlak noktalardan uzak, düz bir bölge seçin.</li>
      </ol>
      <p className="mt-3 text-xs text-muted-foreground">
        Fotoğraf tahmini spektrofotometre ölçümünün yerini tutmaz. Aynı çekim düzenindeki fotoğraflar arasında göreli karşılaştırma için kullanılır.
      </p>
    </details>
  );
}
