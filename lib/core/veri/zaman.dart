// Zaman damgası yardımcıları (B3, B11, B-207).

/// [zaman]'ı UTC'ye çevirip milisaniyeye kırpar (B-207).
///
/// Drift tarihleri ISO metin olarak saklar; mikrosaniyeli bir zaman
/// `…00.123400Z`, mikrosaniyesiz biri `…00.123Z` yazılır ve metin
/// karşılaştırmasında (`'4' < 'Z'`) sıra bozulur. Kırpılınca kesir hanesi
/// her zaman üç basamaktır; SQL `ORDER BY` ve `>` kronolojik çalışır.
DateTime milisaniyeyeKirp(DateTime zaman) =>
    DateTime.fromMillisecondsSinceEpoch(
      zaman.millisecondsSinceEpoch,
      isUtc: true,
    );

/// [zaman]'ın takvim gününü UTC gece yarısı olarak döndürür (ör. reçete
/// tarihi). Saat ve saat dilimi bilgisi atılır; gün, verilen değerin kendi
/// (yerel ya da UTC) günüdür.
DateTime gunBasi(DateTime zaman) =>
    DateTime.utc(zaman.year, zaman.month, zaman.day);
