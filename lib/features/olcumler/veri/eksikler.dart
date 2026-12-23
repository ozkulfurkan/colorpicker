import 'package:renk_recetesi/features/receteler/veri/recete.dart';

/// Reçetenin formülasyona hazır olması için gerekenler.
enum Eksik { fotograf, olcum, pigment }

Set<Eksik> receteEksikleri(ReceteDetayi d) => {
      if (d.recete.anaFotografId == null) Eksik.fotograf,
      if (d.gecerliOlcum == null) Eksik.olcum,
      if (d.kalemler.isEmpty) Eksik.pigment,
    };

int hazirReceteSayisi(List<ReceteDetayi> receteler) =>
    receteler.where((d) => receteEksikleri(d).isEmpty).length;
