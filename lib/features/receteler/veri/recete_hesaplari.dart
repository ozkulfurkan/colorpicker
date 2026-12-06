// Reçetenin hesaplanan alanları (şartname "Veri modeli", KARARLAR B5, B7,
// "boş reçete" kararı). Saf işlevler; veritabanına bağlı değildir.

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Kalemlerin phr toplamı; boş reçetede 0.
double toplamPhrHesapla(Iterable<ReceteKalemi> kalemler) =>
    kalemler.fold(0, (toplam, k) => toplam + k.oranPhr);

/// Reçetedeki pigment sayısı; boş reçetede 0. Aynı pigment bir reçetede
/// iki kez olamaz (B6), yine de farklı pigmentler sayılır.
int pigmentSayisiHesapla(Iterable<ReceteKalemi> kalemler) =>
    kalemler.map((k) => k.pigment.id).toSet().length;

/// "Şu an yapılabilir": en az bir kalem var ve bütün kalem pigmentleri
/// stokta ve arşivsiz (B5). Boş reçete yapılabilir sayılmaz.
bool yapilabilirMi(Iterable<ReceteKalemi> kalemler) =>
    kalemler.isNotEmpty &&
    kalemler.every((k) => k.pigment.stokta && !k.pigment.arsivlendi);

/// Pigment gramı: phr × baz_g / 100 (B7). [bazGram] kullanıcının girdiği
/// baz malzeme miktarıdır.
double gramHesapla(double oranPhr, double bazGram) => oranPhr * bazGram / 100;

/// Gramı ekranda gösterilecek metne çevirir (B7): 0,01 g'a yuvarlanır,
/// ondalık ayırıcı virgül, binlik ayırıcı nokta ("1.234,50 g"); 0'dan büyük
/// ama 0,01 g altı değerler "< 0,01 g" yazılır.
String gramYaz(double gram) {
  if (!gram.isFinite) return '– g';
  if (gram > 0 && gram < 0.01) return Metinler.gramCokAz;
  final kurus = (gram * 100).round();
  final tam = kurus ~/ 100;
  final ondalik = (kurus % 100).toString().padLeft(2, '0');
  final rakamlar = tam.toString();
  final gruplu = StringBuffer();
  for (var i = 0; i < rakamlar.length; i++) {
    if (i > 0 && (rakamlar.length - i) % 3 == 0) gruplu.write('.');
    gruplu.write(rakamlar[i]);
  }
  return '$gruplu,$ondalik g';
}
