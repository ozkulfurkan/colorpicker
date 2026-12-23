import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:renk_recetesi/core/l10n/metinler.dart';
import 'package:renk_recetesi/core/veri/kimlik.dart';
import 'package:renk_recetesi/core/router/cikis_korumasi.dart';
import 'package:renk_recetesi/core/router/yollar.dart';
import 'package:renk_recetesi/core/theme/olculer.dart';
import 'package:renk_recetesi/core/veri/girdi_sinirlari.dart';
import 'package:renk_recetesi/core/veri/sabit_listeler.dart';
import 'package:renk_recetesi/core/veri/veri_hatalari.dart';
import 'package:renk_recetesi/core/widgets/arsiv_bilgi_kutusu.dart';
import 'package:renk_recetesi/core/widgets/bilgi_cubugu.dart';
import 'package:renk_recetesi/core/widgets/bos_durum.dart';
import 'package:renk_recetesi/core/widgets/cakisma_karti.dart';
import 'package:renk_recetesi/core/widgets/ekran_basligi.dart';
import 'package:renk_recetesi/core/widgets/geri_butonu.dart';
import 'package:renk_recetesi/core/widgets/hata_durumu.dart';
import 'package:renk_recetesi/core/widgets/icerik_alani.dart';
import 'package:renk_recetesi/core/widgets/kaydet_cubugu.dart';
import 'package:renk_recetesi/core/widgets/onay_diyalogu.dart';
import 'package:renk_recetesi/core/widgets/renk_kutucugu.dart';
import 'package:renk_recetesi/core/widgets/sayacsiz.dart';
import 'package:renk_recetesi/core/widgets/yukleniyor.dart';
import 'package:renk_recetesi/features/baz_malzemeler/baz_malzeme_saglayicilari.dart';
import 'package:renk_recetesi/features/baz_malzemeler/veri/baz_malzeme.dart';
import 'package:renk_recetesi/features/olcumler/olcum_alanlari.dart';
import 'package:renk_recetesi/features/olcumler/olcum_formu.dart';
import 'package:renk_recetesi/features/olcumler/olcum_saglayicilari.dart';
import 'package:renk_recetesi/features/olcumler/veri/olcum.dart';
import 'package:renk_recetesi/features/denemeler/hedef_saglayicilari.dart';
import 'package:renk_recetesi/features/formulasyon/formulasyon_saglayicilari.dart';
import 'package:renk_recetesi/features/oneri/oneri_saglayicilari.dart';
import 'package:renk_recetesi/features/pigmentler/pigment_saglayicilari.dart';
import 'package:renk_recetesi/features/pigmentler/sayi_bicimi.dart';
import 'package:renk_recetesi/features/pigmentler/veri/pigment.dart';
import 'package:renk_recetesi/features/receteler/recete_saglayicilari.dart';
import 'package:renk_recetesi/features/receteler/recete_suzgeci.dart';
import 'package:renk_recetesi/features/receteler/veri/recete.dart';
import 'package:renk_recetesi/features/receteler/veri/miktar_hesaplari.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_deposu_provider.dart';
import 'package:renk_recetesi/features/receteler/veri/recete_hesaplari.dart';

/// Reçete ekleme / düzenleme formu (docs/TASARIM.md 9.5): başlık alanları,
/// pigment kalemleri, isteğe bağlı bilgiler.
///
/// [id] yoksa yeni reçete; varsa reçete ve kalemleri depodan yüklenip
/// düzenlenir. Kök gezgindedir: alt menü görünmez. Arşivleme formda değil,
/// detaydadır (TASARIM 9, karar 4).
class ReceteFormuEkrani extends ConsumerWidget {
  const ReceteFormuEkrani({
    super.key,
    this.id,
    this.konum = ReceteKonumu.receteler,
    this.oneri,
    this.deneme,
    this.ayniId,
    this.kopyaId,
  });

  /// Hızlı giriş (TASARIM 17.5): yeni reçete bu reçetenin bazı ve
  /// partisiyle açılır.
  final String? ayniId;

  /// Yeni reçete bu reçeteden kopyalanır (kod, tarih, fotoğraf ve ölçüm
  /// hariç).
  final String? kopyaId;

  /// Düzenlenecek reçete; `null` ise yeni reçete.
  final String? id;

  /// Verilirse yeni reçete formu öneriyle dolu açılır (TASARIM 12.4);
  /// geri reçete önerisine döner.
  final OneriFormu? oneri;

  /// Verilirse form bir hedefin denemesiyle dolu açılır (TASARIM 18).
  final DenemeFormu? deneme;

  /// Düzenlenen reçetenin detayının açıldığı sekme (geri yolu).
  final ReceteKonumu konum;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = this.id;
    final bazlar = ref.watch(tumBazMalzemelerProvider);
    final pigmentler = ref.watch(tumPigmentlerProvider);
    final recete = id == null ? null : ref.watch(receteProvider(id));
    final kaynakId = id == null ? kopyaId ?? ayniId : null;
    final kaynak =
        kaynakId == null ? null : ref.watch(receteProvider(kaynakId));
    final ustYol = id != null
        ? konum.detay(id)
        : oneri != null
            ? Yollar.renkBulOneri
            : deneme != null
                ? deneme!.ustYol
                : kaynakId != null
                    ? Yollar.receteDetay(kaynakId)
                    : Yollar.receteler;
    final baslik = id == null ? Metinler.yeniRecete : Metinler.receteyiDuzenle;

    // Önce eldeki veri: akış sonradan hata verse de açık form kaybolmasın.
    final bazListesi = bazlar.value;
    final pigmentListesi = pigmentler.value;
    final receteYuklendi = (recete == null || recete.hasValue) &&
        (kaynak == null || kaynak.hasValue);
    if (bazListesi != null && pigmentListesi != null && receteYuklendi) {
      final detay = recete?.value;
      if (recete != null && detay == null) {
        return _DurumSayfasi(
          ustYol: ustYol,
          baslik: Metinler.recete,
          govde: const BosDurum(
            ikon: Icons.search_off,
            baslik: Metinler.receteBulunamadiBaslik,
            aciklama: Metinler.receteBulunamadiAciklama,
            buton: _RecetelereDonButonu(),
          ),
        );
      }
      return _ReceteFormu(
        key: ValueKey((
          detay?.recete.id,
          id == null ? 0 : ref.watch(formKusagiProvider(id)),
        )),
        baslangic: detay,
        oneri: id == null ? oneri : null,
        deneme: id == null ? deneme : null,
        kaynak: kaynak?.value,
        kopya: kopyaId != null,
        ustYol: ustYol,
        bazlar: bazListesi,
        pigmentler: pigmentListesi,
      );
    }
    if (bazlar.hasError ||
        pigmentler.hasError ||
        (recete?.hasError ?? false) ||
        (kaynak?.hasError ?? false)) {
      return _DurumSayfasi(
        ustYol: ustYol,
        baslik: baslik,
        govde: HataDurumu(
          hata: bazlar.error ??
              pigmentler.error ??
              recete?.error ??
              kaynak?.error,
          yeniliyor: bazlar.isLoading ||
              pigmentler.isLoading ||
              (recete?.isLoading ?? false),
          tekrarDene: () {
            ref
              ..invalidate(tumBazMalzemelerProvider)
              ..invalidate(tumPigmentlerProvider);
            if (id ?? kaynakId case final id?) {
              ref.invalidate(receteProvider(id));
            }
          },
        ),
      );
    }
    return _DurumSayfasi(
      ustYol: ustYol,
      baslik: baslik,
      govde: const Yukleniyor(),
    );
  }
}

/// Form yüklenirken, bulunamadığında ya da hata olduğunda (KaydetCubugu
/// yok).
class _DurumSayfasi extends StatelessWidget {
  const _DurumSayfasi({
    required this.ustYol,
    required this.baslik,
    required this.govde,
  });

  final String ustYol;
  final String baslik;
  final Widget govde;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: UstSayfaGeriButonu(ustYol: ustYol),
        title: EkranBasligi(baslik),
        titleSpacing: IcerikAlani.baslikBoslugu(context),
      ),
      body: IcerikAlani(child: govde),
    );
  }
}

class _RecetelereDonButonu extends StatelessWidget {
  const _RecetelereDonButonu();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () => context.go(Yollar.receteler),
      child: const Text(Metinler.recetelereDon),
    );
  }
}

/// Formdaki bir pigment kalemi: pigment, oran (phr) ya da miktar + birim
/// alanı ve odağı (TASARIM 9.5.2, 14.3.3). Partisiz reçetede oran,
/// partilide miktar alanı görünür; odak hangisi görünüyorsa onundur.
class _Kalem {
  _Kalem({
    required this.pigment,
    required this.ilkOran,
    this.ilkMiktar = '',
    this.birim = MiktarBirimi.g,
  })  : oran = TextEditingController(text: ilkOran),
        miktar = TextEditingController(text: ilkMiktar);

  /// Eklendiği andaki pigment; güncel stok/arşiv bilgisi formun pigment
  /// listesinden okunur.
  final Pigment pigment;

  /// Açılıştaki oran metni (yeni kalemde boş). Kayıtlı değer değişmedikçe
  /// ondalık sınırı yeniden sorulmaz (kg fiyatı kuralı gibi).
  final String ilkOran;

  /// Açılıştaki miktar metni (partili reçetede).
  final String ilkMiktar;
  final TextEditingController oran;
  final TextEditingController miktar;
  MiktarBirimi birim;

  /// Birim seçici programla değiştiğinde yeniden kurulsun diye sayaç.
  int birimSurumu = 0;

  /// Uygulamanın hesapladığı alanın taşıdığı kesin phr (TASARIM 14.0 karar
  /// 5): alan metni [hesaplananMetin] (ve miktar hâlinde birim
  /// [hesaplananBirim]) değişmedikçe kaydedilen ve yeniden hesaplanan phr
  /// budur; böylece yuvarlama birikmez.
  double? kesinPhr;
  String? hesaplananMetin;
  MiktarBirimi? hesaplananBirim;
  final FocusNode odak = FocusNode();

  /// Hesaplanmış değeri kalem alanlarına yazar.
  void hesaplananYaz({
    required double? phr,
    String? oranMetni,
    String? miktarMetni,
    MiktarBirimi? yeniBirim,
  }) {
    kesinPhr = phr;
    if (oranMetni != null) {
      oran.text = oranMetni;
      hesaplananMetin = oranMetni;
      hesaplananBirim = null;
    }
    if (miktarMetni != null) {
      miktar.text = miktarMetni;
      hesaplananMetin = miktarMetni;
      if (yeniBirim != null && yeniBirim != birim) {
        birim = yeniBirim;
        birimSurumu++;
      }
      hesaplananBirim = birim;
    }
  }

  /// Parti değişikliğinden önceki hâl ("Geri al").
  _KalemGorunumu gorunum() => (
        oran: oran.text,
        miktar: miktar.text,
        birim: birim,
        kesinPhr: kesinPhr,
        hesaplananMetin: hesaplananMetin,
        hesaplananBirim: hesaplananBirim,
      );

  void geriYukle(_KalemGorunumu g) {
    oran.text = g.oran;
    miktar.text = g.miktar;
    if (birim != g.birim) {
      birim = g.birim;
      birimSurumu++;
    }
    kesinPhr = g.kesinPhr;
    hesaplananMetin = g.hesaplananMetin;
    hesaplananBirim = g.hesaplananBirim;
  }

  void dispose() {
    oran.dispose();
    miktar.dispose();
    odak.dispose();
  }
}

typedef _KalemGorunumu = ({
  String oran,
  String miktar,
  MiktarBirimi birim,
  double? kesinPhr,
  String? hesaplananMetin,
  MiktarBirimi? hesaplananBirim,
});

/// Formdaki değerlerin anlık görüntüsü (kaydedilmemiş değişiklik denetimi).
/// Kalemler "pigment=oran" dizisi olarak karşılaştırılır (sıra dahil).
typedef _Degerler = (
  String kod,
  String renkAdi,
  RenkAilesi? renkAilesi,
  String? bazId,
  ReceteDurumu durum,
  String parti,
  String kalemler,
  String musteri,
  DateTime? tarih,
  String kalinlik,
  String notlar,
);

class _ReceteFormu extends ConsumerStatefulWidget {
  const _ReceteFormu({
    super.key,
    required this.baslangic,
    this.oneri,
    this.deneme,
    this.kaynak,
    this.kopya = false,
    required this.ustYol,
    required this.bazlar,
    required this.pigmentler,
  });

  /// Düzenlenen reçete; `null` ise yeni reçete.
  final ReceteDetayi? baslangic;

  /// Önerili yeni reçete (TASARIM 12.4): baz, durum "deneme", kalemler ve
  /// notlar dolu; kod, renk adı ve renk ailesi boş.
  final OneriFormu? oneri;

  /// Bir hedefin denemesi: baz, şarj ve tartılacak gramlar dolu.
  final DenemeFormu? deneme;

  /// Hızlı girişin kaynağı: baz ve parti buradan; [kopya] ise kalemler ve
  /// diğer bilgiler de.
  final ReceteDetayi? kaynak;
  final bool kopya;

  /// Geri okunun yığın boşken gideceği yol.
  final String ustYol;

  /// Arşivliler dahil bütün baz malzemeler, koda göre.
  final List<BazMalzeme> bazlar;

  /// Arşivliler dahil bütün pigmentler, koda göre.
  final List<Pigment> pigmentler;

  @override
  ConsumerState<_ReceteFormu> createState() => _ReceteFormuState();
}

class _ReceteFormuState extends ConsumerState<_ReceteFormu> {
  final _formAnahtari = GlobalKey<FormState>();
  final _mesajci = GlobalKey<ScaffoldMessengerState>();

  /// Açık parti "Geri al" çubuğu (UI-2).
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _partiMesaji;

  late final TextEditingController _kod;
  late final TextEditingController _renkAdi;
  late final TextEditingController _musteri;
  late final TextEditingController _tarihMetni;
  late final TextEditingController _kalinlik;
  late final TextEditingController _notlar;

  /// Parti miktarı (kg) alanı ve en son uygulanan değeri (TASARIM 14.3.1):
  /// uygulanan parti doluysa kalemler miktarla, boşsa phr ile girilir.
  late final TextEditingController _parti;
  late final String _ilkParti;
  double? _uygulananParti;

  /// Yeni kalemin birimi: bu formda en son seçilen; yoksa g (14.3.3).
  MiktarBirimi _sonBirim = MiktarBirimi.g;

  final _kodOdak = FocusNode();
  final _renkAdiOdak = FocusNode();
  final _aileOdak = FocusNode();
  final _bazOdak = FocusNode();
  final _musteriOdak = FocusNode();
  final _tarihOdak = FocusNode(debugLabel: 'tarih');
  final _kalinlikOdak = FocusNode();
  final _notlarOdak = FocusNode();
  final _partiOdak = FocusNode();

  RenkAilesi? _aile;
  String? _bazId;
  late ReceteDurumu _durum;
  DateTime? _tarih;

  /// Formdaki kalemler, ekleme sırasıyla (`sira` = konum, TASARIM 9 karar 3).
  final List<_Kalem> _kalemler = [];

  /// Kaldırılan kalemler: "Geri al" için saklanır, form kapanınca atılır.
  final List<_Kalem> _kaldirilanlar = [];

  late final _Degerler _ilkDegerler;
  bool _degisti = false;

  late final OlcumFormu _olcum;

  /// Kopyada arşivli olduğu için gelmeyen baz ve pigment kodları.
  final List<String> _kopyalanmayan = [];

  /// Açılıştaki kalınlık metni (kayıtlı değer değişmedikçe ondalık sınırı
  /// yeniden sorulmaz).
  late final String _ilkKalinlik;

  AutovalidateMode _dogrulama = AutovalidateMode.disabled;

  /// Depodan dönen kod çakışması; kod değişince silinir.
  String? _kodHatasi;

  /// Kayıt sürüyor.
  bool _isleniyor = false;

  /// Yeni kaydın kimliği formda bir kez üretilir: bağlantı koparken
  /// "Kaydet"e yeniden basılırsa yinelenen kayıt oluşmaz (TASARIM 15.4).
  final String _yeniId = yeniKimlik();
  final String _olcumId = yeniKimlik();

  /// Çıkış onaylandı ya da form kendisi kapanıyor: yeniden sorulmaz.
  bool _cikisSerbest = false;

  /// Çıkış sorusu ekranda (iki kez açılmasın).
  bool _soruAcik = false;

  /// `GoRoute.onExit` için kaydedilen soru (UI-101).
  late final CikisSorusu _cikisSorusu = _cikisSor;

  /// Kaydetme çakışmaya düştü (TASARIM 15.4): formun üstünde kart.
  bool _cakisma = false;
  final GlobalKey _cakismaAnahtari = GlobalKey();

  void _cakismaGoster() {
    setState(() {
      _isleniyor = false;
      _cakisma = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final kart = _cakismaAnahtari.currentContext;
      if (kart != null) Scrollable.ensureVisible(kart);
    });
  }

  /// "Güncel hâlini yükle": onaydan sonra kayıt yeniden okunur ve form
  /// onunla yeniden kurulur; kayıt yoksa ya da arşivlendiyse üst listeye.
  Future<void> _guncelHaliniYukle() async {
    final eski = widget.baslangic;
    if (eski == null || _isleniyor) return;
    if (!await guncelHaliniYukleOnayi(context) || !mounted) return;
    final id = eski.recete.id;
    final kokMesajci = ScaffoldMessenger.maybeOf(context);
    setState(() => _isleniyor = true);
    try {
      final yeni = await ref.refresh(receteProvider(id).future);
      if (!mounted) return;
      _cikisSerbest = true;
      if (yeni == null || yeni.recete.arsivlendi && !eski.recete.arsivlendi) {
        bilgiGoster(kokMesajci, context, Metinler.kayitArtikYok);
        context.go(Yollar.receteler);
        return;
      }
      ref.read(formKusagiProvider(id).notifier).yenile();
    } catch (_) {
      if (!mounted) return;
      _cikisSerbest = false;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.baglantiYok);
    }
  }

  bool get _duzenleme => widget.baslangic != null;

  @override
  void initState() {
    super.initState();
    final d = widget.baslangic;
    final kopya = widget.kopya ? widget.kaynak : null;
    // Alanların dolduğu reçete: düzenlenen ya da kopyalanan.
    final r = (d ?? kopya)?.recete;
    _kod = TextEditingController(text: d?.recete.kod ?? widget.deneme?.kod ?? '');
    _renkAdi = TextEditingController(text: r?.renkAdi ?? '');
    _musteri = TextEditingController(text: r?.musteri ?? '');
    final kalinlik = r?.numuneKalinligiMm;
    _ilkKalinlik = kalinlik == null ? '' : fiyatYaz(kalinlik);
    _kalinlik = TextEditingController(text: _ilkKalinlik);
    _notlar = TextEditingController(text: r?.notlar ?? '');
    _aile = r?.renkAilesi;
    _bazId = d?.recete.bazMalzemeId;
    // Şema varsayılanı: deneme.
    _durum = d?.recete.durum ?? ReceteDurumu.deneme;
    if (d == null) {
      // Yeni kayıtta bugün dolu gelir (TASARIM 9.5.1).
      final bugun = DateTime.now();
      _tarih = DateTime(bugun.year, bugun.month, bugun.day);
    } else {
      // Kayıtlı gün UTC gece yarısıdır; yerel saate çevrilmeden okunur.
      final gun = d.recete.tarih;
      _tarih = gun == null ? null : DateTime(gun.year, gun.month, gun.day);
    }
    _tarihMetni = TextEditingController(text: _tarihYaz(_tarih));
    if (d == null) {
      final baz = widget.kaynak?.bazMalzeme;
      if (baz != null && !baz.arsivlendi) {
        _bazId = baz.id;
      } else if (baz != null) {
        _kopyalanmayan.add(baz.kod);
      }
    }
    final deneme = d == null ? widget.deneme : null;
    final parti =
        (d ?? widget.kaynak)?.recete.partiMiktariKg ?? deneme?.partiKg;
    _ilkParti = parti == null ? '' : kgYaz(parti);
    _parti = TextEditingController(text: _ilkParti);
    _uygulananParti = parti;
    for (final k in (d ?? kopya)?.kalemler ?? const <ReceteKalemi>[]) {
      // Arşivli pigment yalnız zaten içinde olduğu reçetede kalabilir (B5).
      if (d == null && k.pigment.arsivlendi) {
        _kopyalanmayan.add(k.pigment.kod);
        continue;
      }
      if (parti == null) {
        _kalemler.add(_yeniKalem(k.pigment, fiyatYaz(k.oranPhr)));
        continue;
      }
      // Partili reçete kayıtlı miktar + birimle açılır (yeniden
      // hesaplanmaz, 14.3.2); kesin phr korunur.
      final kayitli = k.girisMiktari;
      final birim = k.girisBirimi;
      final ({double miktar, MiktarBirimi birim}) m =
          kayitli != null && birim != null
              ? (miktar: kayitli, birim: birim)
              : uygunMiktar(k.oranPhr * parti / 100);
      // Kullanıcının yazdığı (3 ondalıkla tam) olduğu gibi; hesaplanmış
      // birimin ondalığıyla (mg 1, g 2, kg 3; UI-4). Dokunulmazsa kesin phr
      // korunur.
      final metin = kayitli != null &&
              birim != null &&
              ondalikUygunMu(kayitli, GirdiSinirlari.miktarOndalikEnCok)
          ? alanMetni(kayitli, GirdiSinirlari.miktarOndalikEnCok)
          : miktarAlanMetni(m.miktar, m.birim);
      final kalem = _yeniKalem(k.pigment, '', miktar: metin, birim: m.birim)
        ..kesinPhr = k.oranPhr
        ..hesaplananMetin = metin
        ..hesaplananBirim = m.birim;
      _kalemler.add(kalem);
    }
    final oneri = widget.oneri;
    if (d == null && oneri != null) {
      _oneriyleDoldur(oneri);
    }
    if (deneme != null) _denemeyleDoldur(deneme);
    _olcum = OlcumFormu(
      olcum: d?.gecerliOlcum,
      varsayilan: ref.read(olcumVarsayilaniProvider).value,
    )..addListener(_degisiklikDenetle);
    _ilkDegerler = _degerler();
    for (final denetleyici in [
      _kod,
      _renkAdi,
      _musteri,
      _kalinlik,
      _notlar,
      _parti,
    ]) {
      denetleyici.addListener(_degisiklikDenetle);
    }
    // Parti alan odaktan çıkınca uygulanır (14.0 karar 3).
    _partiOdak.addListener(() {
      if (!_partiOdak.hasFocus && mounted) _partiyiUygula();
    });
    CikisKorumasi.kaydet(_cikisSorusu);
  }

  @override
  void dispose() {
    CikisKorumasi.kaldir(_cikisSorusu);
    _olcum.dispose();
    for (final denetleyici in [
      _kod,
      _renkAdi,
      _musteri,
      _tarihMetni,
      _kalinlik,
      _notlar,
      _parti,
    ]) {
      denetleyici.dispose();
    }
    for (final odak in [
      _kodOdak,
      _renkAdiOdak,
      _aileOdak,
      _bazOdak,
      _musteriOdak,
      _tarihOdak,
      _kalinlikOdak,
      _notlarOdak,
      _partiOdak,
    ]) {
      odak.dispose();
    }
    for (final kalem in [..._kalemler, ..._kaldirilanlar]) {
      kalem.dispose();
    }
    super.dispose();
  }

  /// Önerili formun ön değerleri (TASARIM 12.4). Arşivli pigmentler
  /// [oneriFormDegerleri]'nde zaten çıkarılmıştır; bu arada silinmiş ya da
  /// arşivlenmiş pigment de eklenmez (form onu reddederdi, B5).
  void _oneriyleDoldur(OneriFormu oneri) {
    final degerler = oneri.degerler;
    _bazId = degerler.bazMalzemeId;
    _durum = degerler.durum;
    _notlar.text = oneri.notlar;
    final pigmentler = {for (final p in widget.pigmentler) p.id: p};
    for (final k in degerler.kalemler) {
      final pigment = pigmentler[k.pigmentId];
      if (pigment == null || pigment.arsivlendi) continue;
      if (_kalemler.any((x) => x.pigment.id == pigment.id)) continue;
      _kalemler.add(_yeniKalem(pigment, phrYaz(k.oranPhr)));
    }
  }

  void _denemeyleDoldur(DenemeFormu deneme) {
    _bazId = deneme.bazMalzemeId;
    _renkAdi.text = deneme.renkAdi ?? '';
    _aile = deneme.renkAilesi;
    _musteri.text = deneme.musteri ?? '';
    _notlar.text = deneme.notlar;
    final pigmentler = {for (final p in widget.pigmentler) p.id: p};
    for (final (id, gram) in deneme.gramlar) {
      final pigment = pigmentler[id];
      if (pigment == null) continue;
      if (pigment.arsivlendi) {
        _kopyalanmayan.add(pigment.kod);
        continue;
      }
      _kalemler.add(_yeniKalem(pigment, '',
          miktar: alanMetni(gram, GirdiSinirlari.miktarOndalikEnCok)));
    }
  }

  _Kalem _yeniKalem(
    Pigment pigment,
    String oran, {
    String miktar = '',
    MiktarBirimi birim = MiktarBirimi.g,
  }) {
    final kalem = _Kalem(
      pigment: pigment,
      ilkOran: oran,
      ilkMiktar: miktar,
      birim: birim,
    );
    kalem.oran.addListener(_degisiklikDenetle);
    kalem.miktar.addListener(_degisiklikDenetle);
    return kalem;
  }

  _Degerler _degerler() => (
        _kod.text,
        _renkAdi.text,
        _aile,
        _bazId,
        _durum,
        _parti.text,
        [
          for (final k in _kalemler)
            '${k.pigment.id}=${k.oran.text}/${k.miktar.text}/${k.birim.name}',
        ].join('|'),
        _musteri.text,
        _tarih,
        _kalinlik.text,
        _notlar.text,
      );

  void _degisiklikDenetle() {
    final degisti = _degerler() != _ilkDegerler || _olcum.degisti;
    if (degisti != _degisti) setState(() => _degisti = degisti);
  }

  static String _tarihYaz(DateTime? tarih) {
    if (tarih == null) return '';
    String iki(int sayi) => sayi.toString().padLeft(2, '0');
    return '${iki(tarih.day)}.${iki(tarih.month)}.${tarih.year}';
  }

  /// Pigmentin güncel hâli (stok/arşiv başka sekmede değişmiş olabilir).
  Pigment _guncel(Pigment pigment) {
    for (final p in widget.pigmentler) {
      if (p.id == pigment.id) return p;
    }
    return pigment;
  }

  // Doğrulama (TASARIM 9.5.3).

  /// Depodaki kuralın aynısı (B4, B-201): normalleştirilmiş kod denetlenir.
  String? _kodDogrula(String? deger) =>
      kodDenetle(kodNormallestir(deger ?? '')) ?? _kodHatasi;

  String? _renkAdiDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return Metinler.renkAdiBos;
    return uzunlukDenetle(
      metin,
      Metinler.renkAdi,
      GirdiSinirlari.renkAdiEnCok,
    );
  }

  String? _aileDogrula(RenkAilesi? deger) =>
      deger == null ? Metinler.renkAilesiSecin : null;

  String? _bazDogrula(String? deger) =>
      deger == null ? Metinler.bazMalzemeSecin : null;

  String? _musteriDogrula(String? deger) => uzunlukDenetle(
        (deger ?? '').trim(),
        Metinler.musteri,
        GirdiSinirlari.musteriEnCok,
      );

  String? _notlarDogrula(String? deger) => uzunlukDenetle(
        (deger ?? '').trim(),
        Metinler.notlar,
        GirdiSinirlari.notlarEnCok,
      );

  /// "En çok 3 ondalık" yalnız kullanıcının yazdığı metne uygulanır:
  /// açılıştaki ve uygulamanın hesapladığı metin muaftır (14.3.2).
  String? _oranDogrula(String? deger, _Kalem kalem) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return Metinler.oranBos;
    final oran = fiyatCoz(metin);
    if (oran == null) return Metinler.oranGecersiz;
    if (oran <= 0) return Metinler.oranSifirdanBuyuk;
    if (metin != kalem.ilkOran &&
        metin != kalem.hesaplananMetin &&
        fiyatOndalikSayisi(metin) > GirdiSinirlari.oranPhrOndalikEnCok) {
      return Metinler.oranOndalik;
    }
    if (oranPhrDenetle(oran) != null) return Metinler.oranCokBuyuk;
    return null;
  }

  /// Miktar alanı (14.3.3): boş, sayı değil, ≤ 0, > 3 ondalık (yazılan
  /// metinde), parti için fazla (phr > 1000).
  String? _miktarDogrula(String? deger, _Kalem kalem) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return Metinler.miktarBos;
    final miktar = fiyatCoz(metin);
    if (miktar == null) return Metinler.kalemMiktarGecersiz;
    if (miktar <= 0) return Metinler.miktarSifirdanBuyuk;
    if (metin != kalem.ilkMiktar &&
        metin != kalem.hesaplananMetin &&
        fiyatOndalikSayisi(metin) > GirdiSinirlari.miktarOndalikEnCok) {
      return Metinler.oranOndalik;
    }
    final parti = _uygulananParti;
    if (parti != null &&
        kalemMiktariDenetle(miktar, kalem.birim, parti) ==
            MiktarHatasi.partiIcinFazla) {
      return Metinler.miktarPartiIcinFazla(kgYaz(partiIcinEnCokKg(parti)));
    }
    return null;
  }

  /// Parti alanı (14.3.1): boş geçerli; sayı değil, ≤ 0, > 10000, > 3
  /// ondalık hatadır.
  String? _partiDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return null;
    final kg = fiyatCoz(metin);
    if (kg == null) return Metinler.partiGecersiz;
    if (kg <= 0) return Metinler.miktarSifirdanBuyuk;
    if (kg > GirdiSinirlari.partiMiktariEnCokKg) return Metinler.partiCokBuyuk;
    if (metin != _ilkParti &&
        fiyatOndalikSayisi(metin) > GirdiSinirlari.miktarOndalikEnCok) {
      return Metinler.oranOndalik;
    }
    return null;
  }

  /// Kalemin hesaplanmış alanı kullanıcı dokunmadan duruyor mu?
  bool _dokunulmamis(_Kalem k) {
    if (k.kesinPhr == null) return false;
    if (_uygulananParti == null) return k.oran.text == k.hesaplananMetin;
    return k.miktar.text == k.hesaplananMetin && k.birim == k.hesaplananBirim;
  }

  /// Kalemin şu anki phr'si (geçerli değilse `null`): dokunulmamış
  /// hesaplanmış alanda kesin phr; değilse yazılan oran ya da miktardan.
  double? _kalemPhr(_Kalem k) {
    final p = _uygulananParti;
    if (_dokunulmamis(k)) return k.kesinPhr;
    if (p == null) {
      final oran = fiyatCoz(k.oran.text);
      return oran != null && oran > 0 && oran.isFinite ? oran : null;
    }
    final miktar = fiyatCoz(k.miktar.text);
    if (miktar == null || !(miktar > 0)) return null;
    return phrHesapla(miktar, k.birim, p);
  }

  // Parti (TASARIM 14.3.1, 14.3.2).

  /// Parti alanındaki değeri uygular. Hatalıysa kartlar bir önceki geçerli
  /// hâlinde kalır. Değişmediyse bir şey yapmaz.
  void _partiyiUygula() {
    if (_isleniyor) return;
    if (_partiDogrula(_parti.text) != null) return;
    final metin = _parti.text.trim();
    final yeni = metin.isEmpty ? null : fiyatCoz(metin);
    final eski = _uygulananParti;
    if (yeni == eski) return;
    final onceki = (
      metin: eski == null ? '' : kgYaz(eski),
      parti: eski,
      kalemler: {for (final k in _kalemler) k: k.gorunum()},
    );
    setState(() {
      for (final k in _kalemler) {
        if (eski == null) {
          // boş → değer: miktar uygun birimde, kesin phr korunur.
          final phr = _kalemPhr(k);
          if (phr == null) {
            k
              ..hesaplananYaz(
                phr: null,
                miktarMetni: '',
                yeniBirim: MiktarBirimi.g,
              )
              ..hesaplananMetin = null;
            continue;
          }
          final m = uygunMiktar(phr * yeni! / 100);
          k.hesaplananYaz(
            phr: phr,
            miktarMetni: miktarAlanMetni(m.miktar, m.birim),
            yeniBirim: m.birim,
          );
        } else if (yeni == null) {
          // değer → boş: phr hâline döner.
          final phr = _kalemPhr(k);
          if (phr == null) {
            k
              ..oran.text = ''
              ..kesinPhr = null
              ..hesaplananMetin = null;
            continue;
          }
          k.hesaplananYaz(phr: phr, oranMetni: phrAlanMetni(phr));
        } else {
          // değer → değer: phr sabit, miktar yeni partiyle; hatalı alana
          // dokunulmaz.
          if (_miktarDogrula(k.miktar.text, k) != null && !_dokunulmamis(k)) {
            continue;
          }
          final phr = _kalemPhr(k);
          if (phr == null) continue;
          final m = uygunMiktar(phr * yeni / 100);
          k.hesaplananYaz(
            phr: phr,
            miktarMetni: miktarAlanMetni(m.miktar, m.birim),
            yeniBirim: m.birim,
          );
        }
      }
      _uygulananParti = yeni;
    });
    _degisiklikDenetle();
    if (eski == null) return;
    final mesaj = _mesajGoster(
      yeni == null ? Metinler.partiSilindi : Metinler.partiDegisti(kgYaz(yeni)),
      eylem: SnackBarAction(
        label: Metinler.geriAl,
        onPressed: () => _partiGeriAl(onceki),
      ),
    );
    _partiMesaji = mesaj;
    mesaj?.closed.whenComplete(() {
      if (identical(_partiMesaji, mesaj)) _partiMesaji = null;
    });
  }

  /// Parti değişikliğinin "Geri al" çubuğu açıksa kapatır (UI-2): kalem
  /// eklenince ya da kaldırılınca eski kalem hâline dönmek anlamsızdır.
  void _partiGeriAliniKapat() {
    if (_partiMesaji == null) return;
    _partiMesaji = null;
    _mesajci.currentState?.hideCurrentSnackBar();
  }

  /// "Geri al": partiyi ve kalem alanlarını bir önceki hâline getirir.
  void _partiGeriAl(
    ({
      String metin,
      double? parti,
      Map<_Kalem, _KalemGorunumu> kalemler,
    }) onceki,
  ) {
    if (!mounted || _isleniyor) return;
    setState(() {
      _parti.text = onceki.metin;
      _uygulananParti = onceki.parti;
      for (final k in _kalemler) {
        final g = onceki.kalemler[k];
        if (g != null) k.geriYukle(g);
      }
    });
    _degisiklikDenetle();
  }

  /// Kaydedilecek kalem (14.3.5): dokunulmamış hesaplanmış alanda kesin phr
  /// ve ondan türetilen miktar; yazılan miktarda ondan hesaplanan phr.
  ReceteKalemGirdisi _kalemGirdisi(_Kalem k) {
    final parti = _uygulananParti;
    final phr = _kalemPhr(k)!;
    if (parti == null) {
      return ReceteKalemGirdisi(pigmentId: k.pigment.id, oranPhr: phr);
    }
    if (_dokunulmamis(k)) {
      return ReceteKalemGirdisi(
        pigmentId: k.pigment.id,
        oranPhr: phr,
        girisMiktari: miktarHesapla(phr, parti, k.birim),
        girisBirimi: k.birim,
      );
    }
    return ReceteKalemGirdisi.miktarla(
      pigmentId: k.pigment.id,
      miktar: fiyatCoz(k.miktar.text)!,
      birim: k.birim,
      partiKg: parti,
    );
  }

  String? _kalinlikDogrula(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return null;
    final mm = fiyatCoz(metin);
    if (mm == null) return Metinler.kalinlikGecersiz;
    if (numuneKalinligiDenetle(mm) != null) return Metinler.kalinlikAralik;
    if (metin != _ilkKalinlik &&
        fiyatOndalikSayisi(metin) >
            GirdiSinirlari.numuneKalinligiOndalikEnCok) {
      return Metinler.kalinlikOndalik;
    }
    return null;
  }

  /// Hatalı ilk alana kaydırır ve odak verir; kalem hatasında o kartın
  /// oran alanına.
  void _ilkHatayaOdaklan() {
    final sira = [
      (_kodDogrula(_kod.text), _kodOdak),
      (_renkAdiDogrula(_renkAdi.text), _renkAdiOdak),
      (_aileDogrula(_aile), _aileOdak),
      (_bazDogrula(_bazId), _bazOdak),
      (_partiDogrula(_parti.text), _partiOdak),
      for (final k in _kalemler)
        (
          _uygulananParti == null
              ? _oranDogrula(k.oran.text, k)
              : _miktarDogrula(k.miktar.text, k),
          k.odak,
        ),
      (_musteriDogrula(_musteri.text), _musteriOdak),
      (_kalinlikDogrula(_kalinlik.text), _kalinlikOdak),
      (_notlarDogrula(_notlar.text), _notlarOdak),
    ];
    for (final (hata, odak) in sira) {
      if (hata != null) {
        _odakla(odak);
        return;
      }
    }
  }

  void _odakla(FocusNode odak) {
    odak.requestFocus();
    final alan = odak.context;
    if (alan != null) Scrollable.ensureVisible(alan, alignment: 0.1);
  }

  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _mesajGoster(
    String mesaj, {
    SnackBarAction? eylem,
  }) =>
      bilgiGoster(_mesajci.currentState, context, mesaj, eylem: eylem);

  // Kalemler (TASARIM 9.5.2).

  Future<void> _pigmentEkle() async {
    if (_isleniyor) return;
    final recetedekiler = {for (final k in _kalemler) k.pigment.id};
    final secilebilir = [
      for (final p in widget.pigmentler)
        if (!p.arsivlendi) p,
    ];
    final secilen = await _pigmentSec(context, secilebilir, recetedekiler);
    if (secilen == null || !mounted) return;
    if (_kalemler.any((k) => k.pigment.id == secilen.id)) return;
    final kalem = _yeniKalem(secilen, '', birim: _sonBirim);
    setState(() => _kalemler.add(kalem));
    _partiGeriAliniKapat();
    _degisiklikDenetle();
    // Yeni kartın oran alanı odaklı gelir ve görünür olur.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_kalemler.contains(kalem)) return;
      _odakla(kalem.odak);
    });
  }

  void _kalemiKaldir(_Kalem kalem) {
    if (_isleniyor) return;
    final yer = _kalemler.indexOf(kalem);
    if (yer < 0) return;
    setState(() => _kalemler.removeAt(yer));
    _partiGeriAliniKapat();
    _kaldirilanlar.add(kalem);
    _degisiklikDenetle();
    _mesajGoster(
      Metinler.kaldirildi(kalem.pigment.kod),
      eylem: SnackBarAction(
        label: Metinler.geriAl,
        onPressed: () => _geriKoy(kalem, yer),
      ),
    );
  }

  /// Kaldırılan kalemi aynı yerine, aynı oranla geri koyar.
  void _geriKoy(_Kalem kalem, int yer) {
    if (!mounted || _isleniyor) return;
    // Bu arada aynı pigment yeniden eklendiyse iki kez olmasın.
    if (_kalemler.any((k) => k.pigment.id == kalem.pigment.id)) return;
    if (!_kaldirilanlar.remove(kalem)) return;
    setState(() {
      _kalemler.insert(yer.clamp(0, _kalemler.length), kalem);
    });
    _degisiklikDenetle();
  }

  // Kaydetme (TASARIM 9.5.4).

  Future<void> _kaydet() async {
    if (_isleniyor) return;
    final form = _formAnahtari.currentState;
    if (form == null) return;
    // Parti önce uygulanır (14.0 karar 3).
    _partiyiUygula();
    setState(() => _dogrulama = AutovalidateMode.onUserInteraction);
    if (!form.validate()) {
      _ilkHatayaOdaklan();
      return;
    }
    // Dokunulmamış kayıtlı ölçüm yeniden yazılmaz.
    final olcumYaz = _olcum.yeni ? !_olcum.bos : _olcum.degisti;
    if (olcumYaz) {
      final hatali = _olcum.dogrula(zorunlu: !_olcum.yeni);
      if (hatali != null) {
        if (_olcum.bos) _mesajGoster(Metinler.olcumSilinemez);
        olcumAlaninaOdaklan(hatali);
        return;
      }
    }

    final girdi = ReceteGirdisi(
      kod: _kod.text,
      renkAdi: _renkAdi.text,
      renkAilesi: _aile!,
      bazMalzemeId: _bazId!,
      numuneKalinligiMm: fiyatCoz(_kalinlik.text),
      durum: _durum,
      musteri: _musteri.text,
      tarih: _tarih,
      notlar: _notlar.text,
      partiMiktariKg: _uygulananParti,
      kalemler: [for (final k in _kalemler) _kalemGirdisi(k)],
      olcum: olcumYaz
          ? _olcum.girdi(
              yeniId: _olcumId,
              kalinlikMm: fiyatCoz(_kalinlik.text),
            )
          : null,
      hedef: widget.deneme?.hedef,
    );
    final depo = ref.read(receteDeposuProvider);
    final duzenlenen = widget.baslangic;

    setState(() => _isleniyor = true);
    try {
      final detay = duzenlenen == null
          ? await depo.ekle(girdi, id: _yeniId)
          : await depo.guncelle(
              duzenlenen.recete.id,
              girdi,
              beklenen: duzenlenen.recete.guncellemeZamani,
            );
      // Hedef fotoğrafı yalnız görsel kayıttır: yüklenemezse deneme durur.
      final fotograf = widget.deneme?.hedefFotografi;
      var fotografYuklenemedi = false;
      if (duzenlenen == null && fotograf != null) {
        final hedefler = ref.read(hedefDeposuProvider);
        final hedefId = widget.deneme!.hedef.id;
        try {
          // Yükleme yinelenebilir: kısa kopmada bir kez daha denenir.
          await hedefler
              .fotografYukle(hedefId, fotograf)
              .onError((_, __) => hedefler.fotografYukle(hedefId, fotograf));
        } catch (_) {
          fotografYuklenemedi = true;
        }
      }
      if (!mounted) return;
      _cikisSerbest = true;
      // Form kapanınca alttaki sayfada (kök mesajcı) gösterilir.
      final kokMesajci = ScaffoldMessenger.maybeOf(context);
      final kod = detay.recete.kod;
      if (duzenlenen == null) {
        bilgiGoster(
          kokMesajci,
          context,
          fotografYuklenemedi
              ? Metinler.hedefFotografiYuklenemedi
              : Metinler.eklendi(kod),
        );
        // Önerili form bir kez kaydedilir: kaydet adresi yeniden
        // açılırsa form öneriyle dolmaz (UI-4).
        if (widget.oneri != null) {
          ref.read(oneriFormuProvider.notifier).temizle();
        }
        if (widget.deneme != null) {
          ref.read(denemeFormuProvider.notifier).temizle();
        }
        // Form yeni reçetenin detayıyla değişir; geri listeye döner.
        context.go(Yollar.receteDetay(detay.recete.id));
      } else {
        bilgiGoster(kokMesajci, context, Metinler.kaydedildi(kod));
        Navigator.of(context).pop();
      }
    } on KodZatenVarHatasi catch (hata) {
      if (!mounted) return;
      setState(() {
        _isleniyor = false;
        _kodHatasi = Metinler.kodZatenVar(hata.kod);
      });
      // Alanlar yeniden etkinleşince hata gösterilir ve odak Kod'a gider.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _formAnahtari.currentState?.validate();
        _odakla(_kodOdak);
      });
    } on CakismaHatasi {
      if (!mounted) return;
      _cakismaGoster();
    } on KalemTekrarHatasi {
      // Arayüz engellediği için beklenmez (TASARIM 9.5.3).
      _kayitHatasi(Metinler.kalemTekrarFormu);
    } on ArsivliPigmentHatasi catch (hata) {
      // Pigment başka sekmede arşivlendi.
      _kayitHatasi(Metinler.kalemArsivli(hata.pigmentKod));
    } on VeriHatasi catch (hata) {
      // Form denetiminden kaçan depo kuralı (kalem tekrarı, başka sekmede
      // arşivlenen pigment/baz): mesaj olduğu gibi gösterilir.
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.kaydetmeHatasi(hata));
    } catch (_) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      _mesajGoster(Metinler.receteKaydedilemedi);
    }
  }

  void _kayitHatasi(String mesaj) {
    if (!mounted) return;
    setState(() => _isleniyor = false);
    _mesajGoster(mesaj);
  }

  /// Formu kayıt yapmadan kapatır; `onExit` yeniden sormaz.
  void _kapat() {
    _cikisSerbest = true;
    Navigator.of(context).pop();
  }

  /// Uygulama içi geri (AppBar geri oku, iOS kaydırma): `PopScope`.
  Future<void> _geriIstendi(bool cikildi, Object? sonuc) async {
    if (cikildi || _cikisSerbest || !_degisti) return;
    if (_isleniyor || _soruAcik) return;
    _soruAcik = true;
    final cik = await cikisOnayiSor(context);
    _soruAcik = false;
    if (!cik || !mounted) return;
    _kapat();
  }

  /// Web'de tarayıcı geri tuşu / adres değişikliği: `GoRoute.onExit`.
  Future<bool> _cikisSor() async {
    if (_cikisSerbest || !mounted) return true;
    if (_isleniyor || _soruAcik) return false;
    if (!_degisti) return true;
    _soruAcik = true;
    final cik = await cikisOnayiSor(context);
    _soruAcik = false;
    if (cik) _cikisSerbest = true;
    return cik;
  }

  Future<void> _tarihSec() async {
    if (_isleniyor) return;
    final bugun = DateTime.now();
    final ilk = DateTime(2000);
    final son = DateTime(bugun.year + 5, 12, 31);
    var baslangic = _tarih ?? DateTime(bugun.year, bugun.month, bugun.day);
    if (baslangic.isBefore(ilk)) baslangic = ilk;
    if (baslangic.isAfter(son)) baslangic = son;
    final secilen = await showDatePicker(
      context: context,
      initialDate: baslangic,
      firstDate: ilk,
      lastDate: son,
    );
    if (secilen == null || !mounted) return;
    _tarihDegistir(DateTime(secilen.year, secilen.month, secilen.day));
  }

  void _tarihDegistir(DateTime? tarih) {
    setState(() {
      _tarih = tarih;
      _tarihMetni.text = _tarihYaz(tarih);
    });
    _degisiklikDenetle();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(olcumVarsayilaniProvider, (_, yeni) {
      if (yeni.value case final v?) _olcum.varsayilanGeldi(v);
    });
    final baslik = _duzenleme ? Metinler.receteyiDuzenle : Metinler.yeniRecete;
    return PopScope<Object?>(
      canPop: !_degisti && !_isleniyor,
      onPopInvokedWithResult: _geriIstendi,
      child: ScaffoldMessenger(
        key: _mesajci,
        child: KlavyeDuzeni(
          builder: (context, kisa) => Scaffold(
            resizeToAvoidBottomInset: true,
            appBar: AppBar(
              leading: UstSayfaGeriButonu(ustYol: widget.ustYol),
              title: EkranBasligi(baslik),
              titleSpacing: IcerikAlani.baslikBoslugu(context),
            ),
            body: Form(
              key: _formAnahtari,
              autovalidateMode: _dogrulama,
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  top: Bosluk.b4,
                  bottom: Bosluk.b6,
                ),
                child: IcerikAlani(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Bosluk.b4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_cakisma) ...[
                          CakismaKarti(
                            key: _cakismaAnahtari,
                            guncelHaliniYukle:
                                _isleniyor ? null : _guncelHaliniYukle,
                          ),
                          const SizedBox(height: Bosluk.b4),
                        ],
                        if (widget.oneri != null) ...[
                          const ArsivBilgiKutusu(
                            Metinler.oneriFormBilgi,
                            ikon: Icons.science_outlined,
                          ),
                          const SizedBox(height: Bosluk.b4),
                        ],
                        if (widget.deneme != null) ...[
                          ArsivBilgiKutusu(
                            [
                              widget.deneme!.bilgi ?? Metinler.denemeFormBilgi,
                              if (_kopyalanmayan.isNotEmpty)
                                Metinler.eklenmeyen(_kopyalanmayan),
                            ].join(' '),
                            ikon: Icons.science_outlined,
                          ),
                          const SizedBox(height: Bosluk.b4),
                        ],
                        if (widget.kopya && widget.kaynak != null) ...[
                          ArsivBilgiKutusu(
                            [
                              Metinler.kopyaBilgi(widget.kaynak!.recete.kod),
                              if (_kopyalanmayan.isNotEmpty)
                                Metinler.kopyalanmayan(_kopyalanmayan),
                            ].join(' '),
                            ikon: Icons.copy_outlined,
                          ),
                          const SizedBox(height: Bosluk.b4),
                        ],
                        ..._baslikAlanlari(context),
                        const SizedBox(height: Bosluk.b6),
                        ..._kalemAlanlari(context),
                        const SizedBox(height: Bosluk.b6),
                        ..._olcumAlanlari(context),
                        const SizedBox(height: Bosluk.b6),
                        ..._digerAlanlar(context),
                        if (kisa)
                          KaydetCubugu(
                            kaydediliyor: _isleniyor,
                            onPressed: _kaydet,
                            govdede: true,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottomNavigationBar: kisa
                ? null
                : KaydetCubugu(kaydediliyor: _isleniyor, onPressed: _kaydet),
          ),
        ),
      ),
    );
  }

  /// Bölüm başlığı ("Pigmentler", "Diğer bilgiler").
  Widget _bolumBasligi(BuildContext context, String metin) {
    final tema = Theme.of(context);
    return Semantics(
      header: true,
      child: Text(
        metin,
        style: tema.textTheme.titleMedium?.copyWith(
          color: tema.colorScheme.onSurface,
        ),
      ),
    );
  }

  /// Seçilebilecek baz malzemeler: etkinler, ayrıca reçetenin kayıtlı bazı
  /// ve şu an seçili olan (arşivlenmiş olsalar da, "(arşivde)" ekiyle).
  List<BazMalzeme> _bazSecenekleri() {
    final kayitli = widget.baslangic?.recete.bazMalzemeId;
    return [
      for (final b in widget.bazlar)
        if (!b.arsivlendi || b.id == kayitli || b.id == _bazId) b,
    ];
  }

  List<Widget> _baslikAlanlari(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final etkin = !_isleniyor;
    final menuYuksekligi = MediaQuery.sizeOf(context).height / 2;
    final secinStili =
        tema.textTheme.bodyLarge?.copyWith(color: renkler.onSurfaceVariant);
    final bazlar = _bazSecenekleri();
    final bazYok = bazlar.isEmpty;

    return [
      // 1 Kod
      TextFormField(
        controller: _kod,
        focusNode: _kodOdak,
        enabled: etkin,
        autofocus: !_duzenleme,
        maxLength: GirdiSinirlari.kodEnCok,
        buildCounter: sayacGosterme,
        textCapitalization: TextCapitalization.characters,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.kod,
          hintText: Metinler.receteKodOrnek,
        ),
        validator: _kodDogrula,
        onChanged: (_) {
          if (_kodHatasi != null) setState(() => _kodHatasi = null);
        },
      ),
      const SizedBox(height: Bosluk.b4),
      // 2 Renk adı
      TextFormField(
        controller: _renkAdi,
        focusNode: _renkAdiOdak,
        enabled: etkin,
        maxLength: GirdiSinirlari.renkAdiEnCok,
        buildCounter: sayacGosterme,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.renkAdi,
          hintText: Metinler.renkAdiOrnek,
        ),
        validator: _renkAdiDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 3 Renk ailesi
      DropdownButtonFormField<RenkAilesi>(
        initialValue: _aile,
        focusNode: _aileOdak,
        isExpanded: true,
        menuMaxHeight: menuYuksekligi,
        hint: Text(Metinler.secin, style: secinStili),
        decoration: const InputDecoration(labelText: Metinler.renkAilesi),
        items: [
          for (final aile in RenkAilesi.values)
            DropdownMenuItem(
              value: aile,
              child: Row(
                children: [
                  // Renk yalnız yardımcı; ad hep yazılı (TASARIM 9.5.1).
                  ExcludeSemantics(
                    child: RenkKutucugu.aile(
                      aile,
                      boyut: Olculer.ikon,
                      kose: Kose.kXs,
                      ikonBoyutu: 16,
                    ),
                  ),
                  const SizedBox(width: Bosluk.b3),
                  Expanded(
                    child: Text(
                      Metinler.renkAilesiAdi(aile),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
        validator: _aileDogrula,
        onChanged: etkin
            ? (deger) {
                setState(() => _aile = deger);
                _degisiklikDenetle();
              }
            : null,
      ),
      const SizedBox(height: Bosluk.b4),
      // 4 Baz malzeme
      DropdownButtonFormField<String>(
        initialValue: bazlar.any((b) => b.id == _bazId) ? _bazId : null,
        focusNode: _bazOdak,
        isExpanded: true,
        menuMaxHeight: menuYuksekligi,
        hint: Text(Metinler.secin, style: secinStili),
        decoration: InputDecoration(
          labelText: Metinler.bazMalzeme,
          helperText: bazYok ? Metinler.bazYokYardim : null,
          helperMaxLines: 3,
        ),
        items: [
          for (final b in bazlar)
            DropdownMenuItem(
              value: b.id,
              child: Text(
                b.arsivlendi ? Metinler.arsivdeEki(b.ad) : b.ad,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        validator: _bazDogrula,
        onChanged: etkin && !bazYok
            ? (deger) {
                setState(() => _bazId = deger);
                _degisiklikDenetle();
              }
            : null,
      ),
      const SizedBox(height: Bosluk.b4),
      // 5 Durum. Görünen başlık ekran okuyucuya ayrıca okunmaz; grup
      // etiketi "Durum" yeterli (UI-304).
      ExcludeSemantics(
        child: Text(
          Metinler.durum,
          style: tema.textTheme.bodySmall?.copyWith(
            color: renkler.onSurfaceVariant,
          ),
        ),
      ),
      const SizedBox(height: Bosluk.b2),
      Semantics(
        container: true,
        label: Metinler.durum,
        // UI-301: onay ikonu yok, yatay boşluk 8 px; küçük iPhone'da ve
        // 1,3× yazıda "Deneme" tek satıra sığar. Seçili bölüm zemin rengi
        // ve kalın yazıyla ayrılır (renk tek başına kalmaz). Yine de
        // sığmazsa metin küçülür; kelime ortasından bölünmez.
        child: SegmentedButton<ReceteDurumu>(
          segments: [
            for (final durum in ReceteDurumu.values)
              ButtonSegment(
                value: durum,
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    Metinler.receteDurumuAdi(durum),
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
          ],
          selected: {_durum},
          showSelectedIcon: false,
          style: ButtonStyle(
            minimumSize: const WidgetStatePropertyAll(
              Size(0, Olculer.butonYuksekligi),
            ),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: Bosluk.b2),
            ),
            textStyle: WidgetStateProperty.resolveWith(
              (durumlar) => tema.textTheme.labelLarge?.copyWith(
                fontWeight: durumlar.contains(WidgetState.selected)
                    ? FontWeight.w700
                    : null,
              ),
            ),
          ),
          onSelectionChanged: etkin
              ? (secim) {
                  setState(() => _durum = secim.single);
                  _degisiklikDenetle();
                }
              : null,
        ),
      ),
    ];
  }

  List<Widget> _kalemAlanlari(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final etkin = !_isleniyor;
    final parti = _uygulananParti;
    final ikincil = tema.textTheme.bodySmall?.copyWith(
      color: renkler.onSurfaceVariant,
    );
    return [
      _bolumBasligi(context, Metinler.pigmentlerBaslik),
      Text(Metinler.phrAciklama, style: ikincil),
      const SizedBox(height: Bosluk.b3),
      // Parti miktarı (14.3.1): odaktan çıkınca / "Bitti" ile uygulanır.
      TextFormField(
        controller: _parti,
        focusNode: _partiOdak,
        enabled: etkin,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.done,
        inputFormatters: [LengthLimitingTextInputFormatter(15)],
        // iOS ondalık klavyede "Bitti" yok (UI-3): dışarı dokununca odak
        // kalkar, parti uygulanır.
        onTapOutside: (_) => _partiOdak.unfocus(),
        decoration: const InputDecoration(
          label: Text(
            Metinler.partiMiktari,
            semanticsLabel: '${Metinler.partiMiktari}, kilogram',
          ),
          hintText: Metinler.partiMiktariOrnek,
          // `helper` widget'ı: satır sınırı yok, kesilmez (14.7).
          helper: Text(Metinler.partiMiktariYardim),
          errorMaxLines: 3,
          suffixText: Metinler.kg,
        ),
        validator: _partiDogrula,
        onFieldSubmitted: (_) => _partiyiUygula(),
      ),
      const SizedBox(height: Bosluk.b3),
      if (_kalemler.isEmpty)
        Text(
          Metinler.henuzPigmentYok,
          style: tema.textTheme.bodyLarge?.copyWith(
            color: renkler.onSurfaceVariant,
          ),
        ),
      for (final (sira, kalem) in _kalemler.indexed) ...[
        if (sira > 0) const SizedBox(height: Bosluk.b2),
        _KalemKarti(
          key: ValueKey(kalem.pigment.id),
          pigment: _guncel(kalem.pigment),
          kalem: kalem,
          partili: parti != null,
          etkin: etkin,
          dogrula: (deger) => parti == null
              ? _oranDogrula(deger, kalem)
              : _miktarDogrula(deger, kalem),
          yardim: () => _miktarYardimi(kalem),
          birimDegisti: (birim) {
            setState(() {
              kalem.birim = birim;
              _sonBirim = birim;
            });
            _degisiklikDenetle();
          },
          kaldir: () => _kalemiKaldir(kalem),
        ),
      ],
      const SizedBox(height: Bosluk.b3),
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          onPressed: etkin ? _pigmentEkle : null,
          icon: const Icon(Icons.add),
          label: const Text(Metinler.pigmentEkle),
        ),
      ),
      if (_kalemler.isNotEmpty) ...[
        const SizedBox(height: Bosluk.b3),
        // Yazdıkça güncellenir; ekran okuyucuya her tuşta okunmaz.
        ListenableBuilder(
          listenable: Listenable.merge([
            for (final k in _kalemler) ...[k.oran, k.miktar],
          ]),
          builder: (context, _) => _toplamSatirlari(context),
        ),
      ],
    ];
  }

  /// Toplam satırı (9.5.2) ya da partili iki satır (14.3.4).
  Widget _toplamSatirlari(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final stil = tema.textTheme.bodyLarge?.copyWith(
      color: renkler.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final toplamPhr = _toplamPhr();
    final parti = _uygulananParti;
    if (parti == null) {
      return Text(
        Metinler.formToplam(phrYaz(toplamPhr), _kalemler.length),
        style: stil,
      );
    }
    final kg = toplamPhr * parti / 100;
    final m = uygunMiktar(kg);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          Metinler.formToplamMiktar(
            miktarYaz(m.miktar, m.birim),
            ondalikYaz(toplamPhr, 4),
          ),
          style: stil,
        ),
        Text(
          Metinler.formToplamKarisim(_kalemler.length, kgYaz(parti + kg)),
          style: stil?.copyWith(color: renkler.onSurfaceVariant),
        ),
      ],
    );
  }

  /// Miktar alanının canlı yardım metni (14.3.3): "`<phr> phr`" ve varsa
  /// uyarı; boş/hatalıysa `null`.
  String? _miktarYardimi(_Kalem k) {
    if (_uygulananParti == null) return null;
    if (_miktarDogrula(k.miktar.text, k) != null) return null;
    final phr = _kalemPhr(k);
    if (phr == null) return null;
    final uyari = switch (miktarUyarisi(phr)) {
      MiktarUyarisi.cokFazla => Metinler.miktarCokFazlaUyari,
      MiktarUyarisi.cokAz => Metinler.miktarCokAzUyari,
      null => null,
    };
    final metin = hesaplananPhrYaz(phr);
    return uyari == null ? metin : '$metin · $uyari';
  }

  /// Geçerli kalemlerin phr toplamı; boş/geçersiz olan 0 sayılır.
  double _toplamPhr() {
    var toplam = 0.0;
    for (final k in _kalemler) {
      final phr = _kalemPhr(k);
      if (phr != null && oranPhrDenetle(phr) == null) toplam += phr;
    }
    return toplam;
  }

  /// Cihaz ölçümü (TASARIM 17.1). Fotoğraftan çıkan renkle ilgisi yoktur.
  List<Widget> _olcumAlanlari(BuildContext context) {
    final tema = Theme.of(context);
    final baz = widget.bazlar.where((b) => b.id == _bazId).firstOrNull;
    return [
      _bolumBasligi(context, Metinler.cihazOlcumu),
      Text(
        Metinler.cihazOlcumuYardim,
        style: tema.textTheme.bodySmall?.copyWith(
          color: tema.colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: Bosluk.b3),
      OlcumAlanlari(
        form: _olcum,
        yogunlukOnemli: baz?.tip.yogunlukOnemli ?? false,
        etkin: !_isleniyor,
      ),
    ];
  }

  List<Widget> _digerAlanlar(BuildContext context) {
    final etkin = !_isleniyor;
    final tarihMetni = _tarihYaz(_tarih);
    return [
      _bolumBasligi(context, Metinler.digerBilgiler),
      const SizedBox(height: Bosluk.b2),
      // 6 Müşteri
      TextFormField(
        controller: _musteri,
        focusNode: _musteriOdak,
        enabled: etkin,
        maxLength: GirdiSinirlari.musteriEnCok,
        buildCounter: sayacGosterme,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(
          labelText: Metinler.musteri,
          helperText: Metinler.istegeBagli,
        ),
        validator: _musteriDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 7 Tarih (UI-303). Ekran okuyucuya tek düğüm: "Tarih, 06.12.2026",
      // dokunulabilir, ipucu "Tarih seç"; alanın kendi etiketi ve değeri
      // okunmaz (tarih bir kez okunur). "×" bu düğümde "Tarihi temizle"
      // eylemidir. Klavyede (web) alan odaklanır, Enter/Boşluk seçiciyi açar.
      Semantics(
        container: true,
        textField: true,
        readOnly: true,
        enabled: etkin,
        label: Metinler.tarihEtiketi(tarihMetni),
        onTapHint: Metinler.tarihSec,
        onTap: etkin ? _tarihSec : null,
        customSemanticsActions: etkin && _tarih != null
            ? {
                const CustomSemanticsAction(label: Metinler.tarihiTemizle):
                    () => _tarihDegistir(null),
              }
            : null,
        child: InkWell(
          focusNode: _tarihOdak,
          canRequestFocus: etkin,
          excludeFromSemantics: true,
          borderRadius: BorderRadius.circular(Kose.kMd),
          onTap: etkin ? _tarihSec : null,
          child: ExcludeSemantics(
            child: TextFormField(
              controller: _tarihMetni,
              enabled: etkin,
              readOnly: true,
              canRequestFocus: false,
              onTap: _tarihSec,
              decoration: InputDecoration(
                labelText: Metinler.tarih,
                helperText: Metinler.istegeBagli,
                suffixIcon: _tarih == null
                    ? null
                    : IconButton(
                        tooltip: Metinler.tarihiTemizle,
                        icon: const Icon(Icons.close),
                        onPressed: etkin ? () => _tarihDegistir(null) : null,
                      ),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: Bosluk.b4),
      // 8 Numune kalınlığı
      TextFormField(
        controller: _kalinlik,
        focusNode: _kalinlikOdak,
        enabled: etkin,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        // Aşırı uzun rakam dizisi girilmesin (G-201).
        inputFormatters: [LengthLimitingTextInputFormatter(15)],
        decoration: const InputDecoration(
          labelText: Metinler.numuneKalinligi,
          helperText: Metinler.istegeBagli,
          suffixText: Metinler.mm,
        ),
        validator: _kalinlikDogrula,
      ),
      const SizedBox(height: Bosluk.b4),
      // 9 Notlar
      TextFormField(
        controller: _notlar,
        focusNode: _notlarOdak,
        enabled: etkin,
        maxLength: GirdiSinirlari.notlarEnCok,
        buildCounter: sayacGosterme,
        minLines: 3,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: Metinler.notlar,
          helperText: Metinler.istegeBagli,
          alignLabelWithHint: true,
        ),
        validator: _notlarDogrula,
      ),
    ];
  }
}

/// Kalem kartı (TASARIM 9.5.2, 14.3.3): pigment adı, "Kaldır", gerekiyorsa
/// durum notu ve oran (phr) ya da miktar + birim alanı.
class _KalemKarti extends StatelessWidget {
  const _KalemKarti({
    super.key,
    required this.pigment,
    required this.kalem,
    required this.partili,
    required this.etkin,
    required this.dogrula,
    required this.yardim,
    required this.birimDegisti,
    required this.kaldir,
  });

  final Pigment pigment;
  final _Kalem kalem;
  final bool partili;
  final bool etkin;
  final FormFieldValidator<String> dogrula;
  final String? Function() yardim;
  final ValueChanged<MiktarBirimi> birimDegisti;
  final VoidCallback kaldir;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final String? not = pigment.arsivlendi
        ? Metinler.kalemArsivNotu
        : (pigment.stokta ? null : Metinler.stoktaYok);
    final String? etiketNotu = pigment.arsivlendi
        ? Metinler.arsivde
        : (pigment.stokta ? null : Metinler.stoktaYok.toLowerCase());

    // Ad kartın etiketinde zaten var (UI-304).
    final ad = ExcludeSemantics(
      child: Text(
        '${pigment.kod} · ${pigment.ad}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: tema.textTheme.titleSmall?.copyWith(color: renkler.onSurface),
      ),
    );
    final kaldirButonu = TextButton.icon(
      style: TextButton.styleFrom(
        minimumSize: const Size(
          Olculer.butonYuksekligi,
          Olculer.butonYuksekligi,
        ),
      ),
      onPressed: etkin ? kaldir : null,
      icon: const Icon(Icons.close),
      label: Text(
        Metinler.kaldir,
        semanticsLabel: Metinler.kalemiKaldirEtiketi(pigment.kod),
      ),
    );
    // Büyük yazıda (≥ 1,5×) "Kaldır" adın altına iner; dar ekranda taşmaz
    // (TASARIM 12.6, önerili form).
    final buyukYazi = MediaQuery.textScalerOf(context).scale(1) >= 1.5;

    return Semantics(
      container: true,
      label: Metinler.kalemKartiEtiketi(pigment.kod, pigment.ad, etiketNotu),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: renkler.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Kose.kMd),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Bosluk.b4,
            vertical: Bosluk.b3,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (buyukYazi)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ad,
                    Align(
                        alignment: Alignment.centerRight, child: kaldirButonu),
                  ],
                )
              else
                Row(
                  children: [
                    Expanded(child: ad),
                    const SizedBox(width: Bosluk.b2),
                    kaldirButonu,
                  ],
                ),
              if (not != null)
                Text(
                  not,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: renkler.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: Bosluk.b2),
              if (partili) _miktarAlanlari(context) else _oranAlani(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _oranAlani() {
    return TextFormField(
      key: const ValueKey('oran'),
      controller: kalem.oran,
      focusNode: kalem.odak,
      enabled: etkin,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      inputFormatters: [LengthLimitingTextInputFormatter(15)],
      // Ekran okuyucu "Oran, phr" okur; birim ayrı düğüm değil
      // (TASARIM 9.7, UI-304).
      decoration: const InputDecoration(
        label: Text(
          Metinler.oran,
          semanticsLabel: Metinler.oranEtiketi,
        ),
        suffix: ExcludeSemantics(child: Text(Metinler.phr)),
      ),
      validator: dogrula,
    );
  }

  /// Miktar alanı + birim seçici (14.3.3); 320 px ya da yazı ≥ 1,5× ise
  /// seçici alanın altına iner (14.7).
  Widget _miktarAlanlari(BuildContext context) {
    final dar = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(1) >= 1.5;
    final miktarAlani = ListenableBuilder(
      listenable: kalem.miktar,
      builder: (context, _) => TextFormField(
        key: const ValueKey('miktar'),
        controller: kalem.miktar,
        focusNode: kalem.odak,
        enabled: etkin,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: [LengthLimitingTextInputFormatter(15)],
        decoration: InputDecoration(
          label: Text(
            Metinler.miktar,
            semanticsLabel: Metinler.miktarAlaniEtiketi(kalem.birim),
          ),
          helperText: yardim(),
          helperMaxLines: 3,
          errorMaxLines: 3,
          helperStyle: const TextStyle(
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        validator: dogrula,
      ),
    );
    final birimSecici = DropdownButtonFormField<MiktarBirimi>(
      key: ValueKey('birim-${kalem.birimSurumu}'),
      initialValue: kalem.birim,
      isExpanded: true,
      decoration: InputDecoration(
        label: Text(
          Metinler.birim,
          semanticsLabel: Metinler.birimSeciciEtiketi(kalem.birim),
        ),
      ),
      items: [
        for (final b in MiktarBirimi.values)
          DropdownMenuItem(
            value: b,
            child: Text(
              Metinler.birimKisa(b),
              semanticsLabel: Metinler.birimAdi(b),
            ),
          ),
      ],
      onChanged: etkin
          ? (b) {
              if (b != null && b != kalem.birim) birimDegisti(b);
            }
          : null,
    );
    if (dar) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          miktarAlani,
          const SizedBox(height: Bosluk.b2),
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(width: 120, child: birimSecici),
          ),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: miktarAlani),
        const SizedBox(width: Bosluk.b2),
        SizedBox(width: 104, child: birimSecici),
      ],
    );
  }
}

/// "Pigment seçin" alt sayfasını açar; seçilen pigmenti ya da `null`
/// döndürür. [secilebilir] yalnız etkin (arşivsiz) pigmentlerdir (B5);
/// [recetedekiler] pasif gösterilir.
Future<Pigment?> _pigmentSec(
  BuildContext context,
  List<Pigment> secilebilir,
  Set<String> recetedekiler,
) {
  final renkler = Theme.of(context).colorScheme;
  return showModalBottomSheet<Pigment>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useRootNavigator: true,
    backgroundColor: renkler.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Kose.kLg)),
    ),
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.85,
    ),
    builder: (context) => _PigmentSecimi(
      pigmentler: secilebilir,
      recetedekiler: recetedekiler,
    ),
  );
}

class _PigmentSecimi extends StatefulWidget {
  const _PigmentSecimi({
    required this.pigmentler,
    required this.recetedekiler,
  });

  final List<Pigment> pigmentler;
  final Set<String> recetedekiler;

  @override
  State<_PigmentSecimi> createState() => _PigmentSecimiState();
}

class _PigmentSecimiState extends State<_PigmentSecimi> {
  final _arama = TextEditingController();

  /// Arama kutusu yalnız 8'den çok seçenek varsa (TASARIM 9.5.2).
  static const int _aramaEsigi = 8;

  @override
  void dispose() {
    _arama.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final renkler = tema.colorScheme;
    final baslik = Padding(
      padding: const EdgeInsets.fromLTRB(Bosluk.b4, 0, Bosluk.b4, Bosluk.b2),
      child: Semantics(
        header: true,
        child: Text(
          Metinler.pigmentSecin,
          style: tema.textTheme.titleMedium?.copyWith(
            color: renkler.onSurface,
          ),
        ),
      ),
    );

    if (widget.pigmentler.isEmpty) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            baslik,
            const BosDurum(
              ikon: Icons.palette_outlined,
              baslik: Metinler.secilebilirPigmentYokBaslik,
              aciklama: Metinler.secilebilirPigmentYokAciklama,
            ),
          ],
        ),
      );
    }

    final aranan = _arama.text.trim();
    final anahtar = turkceKucukHarf(aranan);
    final suzulen = aranan.isEmpty
        ? widget.pigmentler
        : [
            for (final p in widget.pigmentler)
              if (turkceKucukHarf('${p.kod} ${p.ad}').contains(anahtar)) p,
          ];

    return Padding(
      // Klavye açılınca sayfa klavyenin üstüne çıkar.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: Bosluk.b4),
          children: [
            baslik,
            if (widget.pigmentler.length > _aramaEsigi) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: Bosluk.b4,
                  vertical: Bosluk.b2,
                ),
                child: SearchBar(
                  controller: _arama,
                  hintText: Metinler.pigmentAra,
                  leading: const Icon(Icons.search),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: Bosluk.b4),
                  ),
                  onChanged: (_) => setState(() {}),
                  trailing: [
                    if (_arama.text.isNotEmpty)
                      IconButton(
                        tooltip: Metinler.temizle,
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_arama.clear),
                      ),
                  ],
                ),
              ),
            ],
            if (suzulen.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Bosluk.b4,
                  Bosluk.b4,
                  Bosluk.b4,
                  0,
                ),
                child: Text(
                  Metinler.pigmentAramaSonucYok(aranan),
                  style: tema.textTheme.bodyLarge?.copyWith(
                    color: renkler.onSurfaceVariant,
                  ),
                ),
              ),
            for (final p in suzulen) _secenek(context, p),
          ],
        ),
      ),
    );
  }

  Widget _secenek(BuildContext context, Pigment p) {
    final tema = Theme.of(context);
    final recetede = widget.recetedekiler.contains(p.id);
    final tile = ListTile(
      minTileHeight: 56,
      enabled: !recetede,
      title: Text('${p.kod} · ${p.ad}'),
      subtitle: p.stokta ? null : const Text(Metinler.stoktaYok),
      trailing: recetede
          ? Text(Metinler.recetedeVar, style: tema.textTheme.labelMedium)
          : null,
      onTap: recetede ? null : () => Navigator.of(context).pop(p),
    );
    if (!recetede) return tile;
    return Semantics(
      label: Metinler.recetedeVarEtiketi(p.kod, p.ad),
      excludeSemantics: true,
      enabled: false,
      child: tile,
    );
  }
}
