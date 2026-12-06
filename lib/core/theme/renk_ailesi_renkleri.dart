import 'package:material_ui/material_ui.dart';

import 'package:renk_recetesi/core/veri/sabit_listeler.dart';

/// Renk ailesinin temsilî rengi (docs/TASARIM.md 9.1). Yalnız
/// `RenkKutucugu` içinde kullanılır; K3'te reçetenin fotoğraf rengi varsa
/// onun yerine o gösterilir. `diger` için `null` ("renk yok" biçimi).
Color? renkAilesiTemsiliRenk(RenkAilesi aile) => switch (aile) {
      RenkAilesi.beyaz => const Color(0xFFF4F4EF),
      RenkAilesi.siyah => const Color(0xFF1E1E1E),
      RenkAilesi.gri => const Color(0xFF8E8E8E),
      RenkAilesi.kirmizi => const Color(0xFFC62828),
      RenkAilesi.turuncu => const Color(0xFFEF6C00),
      RenkAilesi.sari => const Color(0xFFF5C400),
      RenkAilesi.yesil => const Color(0xFF2E7D32),
      RenkAilesi.mavi => const Color(0xFF1E4FA0),
      RenkAilesi.mor => const Color(0xFF6A1B9A),
      RenkAilesi.pembe => const Color(0xFFE57BA6),
      RenkAilesi.kahverengi => const Color(0xFF6D4C41),
      RenkAilesi.bej => const Color(0xFFD9C3A0),
      RenkAilesi.seffaf => const Color(0xFFFFFFFF),
      RenkAilesi.diger => null,
    };
