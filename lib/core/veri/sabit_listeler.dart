// Değer adları veritabanında olduğu gibi saklanır (Drift `textEnum`), bu
// yüzden KARARLAR.md B8'deki ASCII anahtarlar (alt çizgili) korunur.
// ignore_for_file: constant_identifier_names

/// Pigment ve reçetelerin renk ailesi (B8). Görünen ad `Metinler`'de.
enum RenkAilesi {
  beyaz,
  siyah,
  gri,
  kirmizi,
  turuncu,
  sari,
  yesil,
  mavi,
  mor,
  pembe,
  kahverengi,
  bej,
  seffaf,
  diger,
}

/// Pigmentin fiziksel biçimi (B8).
enum PigmentTipi {
  toz,
  masterbatch,
  pasta,
  boya,
}

/// Baz malzeme türü (B8).
enum BazMalzemeTipi {
  tpr,

  /// Hafif (köpüklü) TPR; K9'da eklendi, yalnız Supabase'de vardır.
  tr_light,
  pvc_mikrolayt,
  pvc_airblow,
  tpu,
  diger,
}

/// Reçetenin durumu (B8). Yeni reçete `deneme` ile başlar.
enum ReceteDurumu {
  onayli,
  deneme,
  iptal,
}

/// Reçete kaleminin giriş birimi (K6, şema v5). Değer adları veritabanında
/// (`recete_kalem.giris_birimi`) ve CSV'de olduğu gibi yazılır. Sıra formdaki
/// seçici sırasıdır: en sık kullanılan önde (TASARIM 14.3.3).
enum MiktarBirimi {
  g,
  kg,
  mg,
}
