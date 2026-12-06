import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:renk_recetesi/app.dart';
import 'package:renk_recetesi/core/veri/yeniden_deneme.dart';

void main() {
  runApp(
    const ProviderScope(
      retry: yenidenDenemeYok,
      child: RenkRecetesiUygulamasi(),
    ),
  );
}
