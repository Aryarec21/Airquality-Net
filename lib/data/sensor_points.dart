/// 7 titik sensor dalam satu blok.
/// [id] HARUS sama dengan nilai `lokasi` yang dikirim ESP32 dan nama dokumen
/// di Firestore (hasil_prediksi/titik_1, dst). Format: huruf kecil + garis bawah.
/// [name] adalah nama yang tampil di aplikasi (bebas diubah, mis. 'Kantin').
/// [x], [y] adalah posisi titik di area blok (0..1).
class SensorPoint {
  final String id;
  final String name;
  final double x;
  final double y;
  const SensorPoint(this.id, this.name, this.x, this.y);
}

const sensorPoints = <SensorPoint>[
  SensorPoint('titik_1', 'Titik 1', 0.289, 0.159), // kiri atas
  SensorPoint('titik_2', 'Titik 2', 0.680, 0.147), // kanan atas
  SensorPoint('titik_3', 'Titik 3', 0.147, 0.427), // kiri
  SensorPoint('titik_4', 'Titik 4', 0.501, 0.477), // tengah
  SensorPoint('titik_5', 'Titik 5', 0.892, 0.437), // kanan
  SensorPoint('titik_6', 'Titik 6', 0.250, 0.831), // kiri bawah
  SensorPoint('titik_7', 'Titik 7', 0.910, 0.783), // kanan bawah
];

final sensorPointIds = sensorPoints.map((p) => p.id).toSet();
