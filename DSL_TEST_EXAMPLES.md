# DSL Test Kodları - Her Mumda Sinyal Üretimi

## 1. Her Mumda BUY Sinyali (Basit)

```
IF PRICE > 0 THEN BUY 100% TP 3.0 SL 1.5
```

**Açıklama:** PRICE her zaman 0'dan büyük olduğu için bu koşul her mumda true olur ve BUY sinyali üretir.

---

## 2. Her Mumda Sırayla BUY/SELL (Alternatif)

```
IF PRICE > 0 THEN BUY 100% TP 3.0 SL 1.5
IF PRICE < 999999 THEN SELL 100% TP 3.0 SL 1.5
```

**Açıklama:** Her iki koşul da her zaman true olduğu için her mumda hem BUY hem SELL sinyali üretir. Backtest engine ilkini kullanır.

---

## 3. Her Mumda BUY (Daha Açık)

```
IF CLOSE > 0 THEN BUY 100% TP 5.0 SL 2.0
```

**Açıklama:** CLOSE fiyatı her zaman 0'dan büyük olduğu için her mumda BUY sinyali üretir.

---

## 4. Her Mumda SELL Sinyali

```
IF CLOSE >= 0 THEN SELL 100% TP 3.0 SL 1.5
```

**Açıklama:** CLOSE her zaman 0'a eşit veya büyük olduğu için her mumda SELL sinyali üretir.

---

## 5. Her Mumda Sinyal (Matematiksel Garanti)

```
IF 1 == 1 THEN BUY 100% TP 3.0 SL 1.5
```

**Açıklama:** 1 her zaman 1'e eşit olduğu için bu koşul her zaman true olur.

---

## 6. Her Mumda Sinyal (RSI ile - Test İçin)

```
IF RSI(14) >= 0 OR RSI(14) <= 100 THEN BUY 100% TP 3.0 SL 1.5
```

**Açıklama:** RSI her zaman 0-100 arasında olduğu için bu koşul her zaman true olur. İndikatör hesaplamasını da test eder.

---

## 7. Her Mumda Sinyal (EMA ile - Test İçin)

```
IF EMA(20) > 0 OR EMA(20) <= 0 THEN BUY 100% TP 3.0 SL 1.5
```

**Açıklama:** EMA değeri ya 0'dan büyüktür ya da eşit/küçüktür, bu yüzden bu koşul her zaman true olur. EMA hesaplamasını da test eder.

---

## Önerilen Test Kodu

En basit ve garantili test için **1. örnek** kullanılabilir:

```
IF PRICE > 0 THEN BUY 100% TP 3.0 SL 1.5
```

Bu kod:
- ✅ Her mumda sinyal üretir
- ✅ Syntax hatası yok
- ✅ İndikatör gerektirmez (hızlı çalışır)
- ✅ TP/SL test edilir
- ✅ Backtest engine'in tüm özelliklerini test eder

---

## Kullanım

1. Strateji Editörü'nde yeni strateji oluşturun
2. Yukarıdaki kodlardan birini yapıştırın
3. Kaydedin
4. Backtest çalıştırın
5. Sonuçta tüm mumlarda sinyal görmelisiniz

