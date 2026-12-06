import 'package:material_ui/material_ui.dart';

/// AppBar başlığı; ekran okuyucuya başlık olarak bildirilir
/// (docs/TASARIM.md 7.7).
class EkranBasligi extends StatelessWidget {
  const EkranBasligi(this.metin, {super.key});

  final String metin;

  @override
  Widget build(BuildContext context) {
    return Semantics(header: true, child: Text(metin));
  }
}
