/// Data denah blok (belum dari Firebase).
/// Prediksi 3 hari dan cuaca sekarang dibaca dari Firestore (lihat prediction_repository.dart).

/// Selisih nilai debu tiap blok A-T terhadap nilai harian (untuk heatmap dummy)
const blockOffsets = <int>[
  -220, -80, 0, 140, -140, 40, 180, 260, -100, 100,
  300, 220, 60, -200, 140, 400, -260, -120, 80, 160,
];

const blockCodes = ['A','B','C','D','E','F','G','H','I','J','K','L','M','N','O','P','Q','R','S','T'];
