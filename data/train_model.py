"""
Train the Scam Shield model from data/scam_shield_dataset_v3.csv and export
it to assets/model.json (loaded by lib/engine.dart in the app).

Model: character n-gram (2-4, word-bounded) TF-IDF + logistic regression.
Run from the repo root:  python data/train_model.py
"""
import json
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression

d = pd.read_csv('data/scam_shield_dataset_v3.csv')
y = (d.label == 'scam').astype(int)
vec = TfidfVectorizer(analyzer='char_wb', ngram_range=(2, 4), min_df=2, max_features=15000, sublinear_tf=True)
clf = LogisticRegression(max_iter=5000, C=4, class_weight='balanced').fit(vec.fit_transform(d.text), y)

features = {t: [round(float(vec.idf_[j]), 5), round(float(clf.coef_[0][j]), 5)] for t, j in vec.vocabulary_.items()}
model = {"type": "char_wb_tfidf_logreg", "version": 4, "ngram_min": 2, "ngram_max": 4, "sublinear_tf": True,
         "intercept": round(float(clf.intercept_[0]), 6), "features": features}
json.dump(model, open('assets/model.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print(f'Trained on {len(d)} messages, exported {len(features)} features to assets/model.json')
