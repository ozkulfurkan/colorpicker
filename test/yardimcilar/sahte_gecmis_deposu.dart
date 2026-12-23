import 'package:renk_recetesi/features/gecmis/veri/gecmis.dart';
import 'package:renk_recetesi/features/gecmis/veri/gecmis_deposu.dart';

/// Verilen kayıtları döndüren sahte geçmiş; [hata] verilirse okunamaz.
class SahteGecmisDeposu implements GecmisDeposu {
  const SahteGecmisDeposu({this.kayitlar = const [], this.hata});

  final List<GecmisKaydi> kayitlar;
  final Object? hata;

  @override
  Future<List<GecmisKaydi>> receteGecmisi(String receteId) async {
    final h = hata;
    if (h != null) throw h;
    return kayitlar;
  }
}
