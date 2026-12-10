"""
Ekspor model XGBoost (skrip teman) ke satu file JSON untuk dipakai langsung di aplikasi.
Pelatihan SAMA PERSIS dengan trainmodel teman: fitur, label, imputer, XGBClassifier(100, 0.1, depth 6).
Skrip ini TIDAK menulis prediksi ke Firestore. Hasilnya: model_sc.json

Cara pakai (cukup sekali, atau saat ingin melatih ulang):
    python export_model_app.py
lalu salin model_sc.json ke  <proyek flutter>/assets/model/model_sc.json
"""
import glob, json, os, re
import numpy as np
import pandas as pd
from sklearn.impute import SimpleImputer
from sklearn.metrics import accuracy_score
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder
from xgboost import XGBClassifier

FITUR = ['lokasi_kode', 'suhu', 'kelembaban', 'mq135_raw', 'gp2y_raw', 'gp2y_volt', 'jam', 'menit']


def norm(s):
    t = str(s).strip().lower()
    m = re.fullmatch(r'titik[\s_-]*(\d+)', t)
    if m:
        return f'titik_{m.group(1)}'
    return re.sub(r'\s+', '_', t)


def label_polusi(v):
    return 'Aman (Hijau)' if v <= 400 else ('Sedang (Kuning)' if v <= 900 else 'Bahaya (Merah)')


def label_cuaca(r):
    if r['kelembaban'] >= 81.0 and r['suhu'] <= 31.5:
        return 'Mendung / Lembap Tinggi'
    if r['suhu'] >= 32.5:
        return 'Cerah Terik'
    return 'Cerah Berawan'


def compact_trees(clf):
    """Ambil pohon dari model XGBoost jadi bentuk ringkas, plus offset (base) per kelas."""
    booster = clf.get_booster()
    tmp = '_tmp_model.json'
    booster.save_model(tmp)
    raw = json.load(open(tmp, encoding='utf-8'))
    os.remove(tmp)
    gb = raw['learner']['gradient_booster']['model']
    trees = []
    for t in gb['trees']:
        left, right = t['left_children'], t['right_children']
        feat = t['split_indices']
        cond = t['split_conditions']
        dl = t['default_left']
        n = len(left)
        trees.append({
            'f': [-1 if left[i] == -1 else int(feat[i]) for i in range(n)],
            't': [float(cond[i]) for i in range(n)],   # ambang (split) atau nilai daun
            'l': [int(x) for x in left],
            'r': [int(x) for x in right],
            'd': [int(x) for x in dl],
        })
    tree_info = [int(x) for x in gb['tree_info']]
    num_class = int(raw['learner']['learner_model_param']['num_class'])
    return trees, tree_info, num_class


def eval_tree(tr, x):
    i = 0
    while tr['f'][i] != -1:
        v = x[tr['f'][i]]
        if np.isnan(v):
            i = tr['l'][i] if tr['d'][i] else tr['r'][i]
        elif np.float32(v) < np.float32(tr['t'][i]):
            i = tr['l'][i]
        else:
            i = tr['r'][i]
    return tr['t'][i]


def raw_sum(trees, tree_info, k, x):
    s = np.zeros(k)
    for tr, c in zip(trees, tree_info):
        s[c] += eval_tree(tr, x)
    return s


def export_clf(clf, classes, X_sample):
    trees, tree_info, num_class = compact_trees(clf)
    k = max(num_class, 1)
    # offset (base score) dihitung dari selisih margin asli XGBoost - jumlah pohon (aman lintas versi)
    margin = clf.get_booster().predict(__import__('xgboost').DMatrix(X_sample), output_margin=True)
    margin = margin.reshape(len(X_sample), -1)
    offs = np.array([margin[i] - raw_sum(trees, tree_info, k, X_sample[i]) for i in range(min(20, len(X_sample)))])
    base = offs.mean(axis=0)
    assert np.abs(offs - base).max() < 1e-3, 'offset tidak konstan'
    return {
        'classes': list(classes),
        'num_class': num_class,   # 0 = biner
        'base': [float(b) for b in base],
        'tree_class': tree_info,
        'trees': trees,
    }


def build(df, kolom_lokasi):
    """df: kolom timestamp(tz Asia/Makassar), suhu, kelembaban, mq135_raw, gp2y_raw, gp2y_volt, + lokasi"""
    df = df.copy()
    df['jam'] = df['timestamp'].dt.hour
    df['menit'] = df['timestamp'].dt.minute
    le_lok = LabelEncoder()
    df['lokasi_kode'] = le_lok.fit_transform(df[kolom_lokasi].astype(str))
    df['target_polusi'] = df['gp2y_raw'].apply(label_polusi)
    df['target_cuaca'] = df.apply(label_cuaca, axis=1)

    imputer = SimpleImputer(strategy='median')
    X = imputer.fit_transform(df[FITUR])

    out = {}
    for nama, kol in [('polusi', 'target_polusi'), ('cuaca', 'target_cuaca')]:
        le = LabelEncoder()
        y = le.fit_transform(df[kol])
        strat = y if pd.Series(y).value_counts().min() >= 2 else None
        Xtr, Xte, ytr, yte = train_test_split(X, y, test_size=0.2, random_state=42, stratify=strat)
        clf = XGBClassifier(n_estimators=100, learning_rate=0.1, max_depth=6, random_state=42, n_jobs=-1)
        clf.fit(Xtr, ytr)
        akurasi = round(accuracy_score(yte, clf.predict(Xte)) * 100, 2)
        print(f'Akurasi model {nama}: {akurasi}%  (kelas: {list(le.classes_)})')
        m = export_clf(clf, le.classes_, X[:50])
        m['akurasi'] = float(akurasi)
        out[nama] = m, clf, le

    lokasi_map = {}
    for kode, nama in enumerate(le_lok.classes_):
        lokasi_map.setdefault(norm(nama), kode)
    paket = {
        'fitur': FITUR,
        'imputer_median': [float(v) for v in imputer.statistics_],
        'lokasi': lokasi_map,
        'total_data_latih': int(len(df)),
        'polusi': out['polusi'][0],
        'cuaca': out['cuaca'][0],
    }
    return paket, out, X, le_lok


def main():
    import firebase_admin
    from firebase_admin import credentials, firestore
    base_dir = os.path.dirname(os.path.abspath(__file__))
    kunci = glob.glob(os.path.join(base_dir, 'serviceAccountKey*'))
    if not kunci:
        raise FileNotFoundError(f'serviceAccountKey tidak ada di {base_dir}')
    if not firebase_admin._apps:
        firebase_admin.initialize_app(credentials.Certificate(kunci[0]))
    db = firestore.client()
    print("Mengunduh 'sensor_data' ...")
    df = pd.DataFrame([d.to_dict() for d in db.collection('sensor_data').stream()])
    if df.empty:
        raise SystemExit("sensor_data kosong")
    df['timestamp'] = pd.to_datetime(df['timestamp'], utc=True).dt.tz_convert('Asia/Makassar')
    df = df.sort_values('timestamp').reset_index(drop=True)
    kol = 'lokasi' if 'lokasi' in df.columns else ('node_id' if 'node_id' in df.columns else None)
    if kol is None:
        df['node_id'] = 'lokasi_default'
        kol = 'node_id'
    print(f'{len(df)} baris, lokasi: {sorted(df[kol].astype(str).unique())}')
    paket, *_ = build(df, kol)
    with open('model_sc.json', 'w', encoding='utf-8') as f:
        json.dump(paket, f, separators=(',', ':'))
    print(f"Selesai: model_sc.json ({os.path.getsize('model_sc.json')/1024:.0f} KB). Salin ke assets/model/model_sc.json")


if __name__ == '__main__':
    main()
