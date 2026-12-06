/// Formun kapanırken önceki sayfaya bıraktığı sonuç: gösterilecek mesaj ve
/// (arşivlemede) "Geri al" için kayıt kimliği.
class FormSonucu {
  const FormSonucu(this.mesaj, {this.geriAlId});

  final String mesaj;

  /// Verilirse bilgi çubuğunda "Geri al" eylemi arşivden çıkarır.
  final String? geriAlId;
}
