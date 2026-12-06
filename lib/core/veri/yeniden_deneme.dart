/// Riverpod 3, hata veren sağlayıcıları kendiliğinden yeniden dener.
/// Bu uygulamada hatalar yerel veritabanından gelir ve kendiliğinden
/// düzelmez; ekranlarda zaten "Tekrar dene" düğmesi var. Bu yüzden
/// otomatik yeniden deneme kapalıdır (`ProviderScope(retry: ...)`).
Duration? yenidenDenemeYok(int denemeSayisi, Object hata) => null;
