import 'dart:typed_data';

/// Pembaca model XGBoost yang diekspor skrip `export_model_app.py`.
/// Hanya inferensi: menelusuri pohon keputusan dan menjumlahkan nilai daun,
/// sama seperti XGBoost asli (nilai fitur dibulatkan ke float32 seperti di XGBoost).
class XgbModel {
  XgbModel._(this.classes, this.numClass, this.base, this.treeClass, this._trees, this.akurasi);

  final List<String> classes;
  final int numClass; // 0 = biner
  final List<double> base;
  final List<int> treeClass;
  final List<_Tree> _trees;
  final double akurasi;

  factory XgbModel.fromJson(Map<String, dynamic> j) {
    return XgbModel._(
      (j['classes'] as List).cast<String>(),
      (j['num_class'] as num).toInt(),
      (j['base'] as List).map((e) => (e as num).toDouble()).toList(),
      (j['tree_class'] as List).map((e) => (e as num).toInt()).toList(),
      (j['trees'] as List).map((t) => _Tree.fromJson(t as Map<String, dynamic>)).toList(),
      (j['akurasi'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Mengembalikan nama kelas hasil prediksi untuk satu baris fitur.
  String predict(List<double> fitur) {
    final x = Float32List.fromList(fitur);
    final k = numClass <= 1 ? 1 : numClass;
    final skor = List<double>.from(base.length == k ? base : List.filled(k, 0.0));
    for (var i = 0; i < _trees.length; i++) {
      skor[treeClass[i]] += _trees[i].eval(x);
    }
    if (numClass <= 1) return classes[skor[0] > 0 ? 1 : 0];
    var best = 0;
    for (var c = 1; c < k; c++) {
      if (skor[c] > skor[best]) best = c;
    }
    return classes[best];
  }
}

class _Tree {
  _Tree(this.f, this.t, this.l, this.r, this.d);
  final List<int> f; // indeks fitur, -1 = daun
  final Float32List t; // ambang (split) atau nilai daun
  final List<int> l;
  final List<int> r;
  final List<int> d; // 1 = nilai hilang ke kiri

  factory _Tree.fromJson(Map<String, dynamic> j) => _Tree(
        (j['f'] as List).map((e) => (e as num).toInt()).toList(),
        Float32List.fromList((j['t'] as List).map((e) => (e as num).toDouble()).toList()),
        (j['l'] as List).map((e) => (e as num).toInt()).toList(),
        (j['r'] as List).map((e) => (e as num).toInt()).toList(),
        (j['d'] as List).map((e) => (e as num).toInt()).toList(),
      );

  double eval(Float32List x) {
    var i = 0;
    while (f[i] != -1) {
      final v = x[f[i]];
      if (v.isNaN) {
        i = d[i] == 1 ? l[i] : r[i];
      } else {
        i = v < t[i] ? l[i] : r[i];
      }
    }
    return t[i];
  }
}
