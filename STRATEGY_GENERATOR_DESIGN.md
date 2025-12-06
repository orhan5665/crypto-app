# 🤖 AI Destekli Strateji Üretim Aracı - Tasarım Dokümanı

## 🎯 Proje Özeti

Web tabanlı, AI destekli otomatik trading stratejisi üretim platformu. Seçilen coin ve zaman dilimindeki geçmiş verileri analiz ederek yükseliş/düşüş pattern'lerini tespit eder ve otomatik strateji önerir.

---

## 🏗️ Teknik Stack

### Frontend
- **Framework:** Next.js 14+ (React)
  - SSR desteği
  - API routes
  - Hızlı geliştirme

- **UI Library:**
  - Tailwind CSS (styling)
  - shadcn/ui (komponetler)
  - Recharts veya Lightweight Charts (grafikler)

- **State Management:**
  - Zustand (basit ve hızlı)

### Backend
- **Framework:** Python FastAPI
  - Async desteği
  - Otomatik API documentation
  - WebSocket desteği

- **Data Analysis:**
  - pandas (veri manipülasyonu)
  - numpy (sayısal işlemler)
  - ta-lib (teknik göstergeler)
  - scipy (istatistiksel analiz)
  - scikit-learn (ML modelleri)

- **AI Integration:**
  - Google Gemini 2.5 Flash API
  - OpenAI GPT-4 (alternatif)

### Database
- **PostgreSQL**
  - Strateji kayıtları
  - Analiz geçmişi
  - Kullanıcı verileri

- **Redis**
  - Cache (mum verileri)
  - Rate limiting
  - Session management

### Infrastructure
- **Docker** (containerization)
- **Vercel** (frontend deploy)
- **Railway/Render** (backend deploy)

---

## 📐 Sistem Mimarisi

```
┌─────────────────────────────────────────────────────────────┐
│                     FRONTEND (Next.js)                       │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │ Coin/Time   │  │  Pattern    │  │  Strategy   │        │
│  │  Selector   │  │  Viewer     │  │  Generator  │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
└───────────────────────────┬─────────────────────────────────┘
                            │ HTTP/WebSocket
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                   BACKEND (FastAPI)                          │
│  ┌──────────────────────────────────────────────────────┐  │
│  │              API ROUTES                               │  │
│  │  /analyze  /generate  /backtest  /export            │  │
│  └──────────────────────────────────────────────────────┘  │
│                            │                                 │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐        │
│  │   Data      │  │   Pattern   │  │   Strategy  │        │
│  │  Collector  │  │  Detector   │  │  Generator  │        │
│  └─────────────┘  └─────────────┘  └─────────────┘        │
└───────────────────────────┬─────────────────────────────────┘
                            │
        ┌───────────────────┼───────────────────┐
        │                   │                   │
        ▼                   ▼                   ▼
┌──────────────┐    ┌──────────────┐    ┌──────────────┐
│   Binance    │    │   Gemini     │    │  PostgreSQL  │
│     API      │    │     AI       │    │   Database   │
└──────────────┘    └──────────────┘    └──────────────┘
```

---

## 🔄 İş Akışı

### 1️⃣ Veri Toplama (Data Collection)

```python
# Pseudo-code
def collect_historical_data(symbol, timeframe, start_date, end_date):
    """
    Binance'den geçmiş mum verilerini topla

    Args:
        symbol: BTCUSDT, ETHUSDT, etc.
        timeframe: 1m, 5m, 15m, 1h, 4h, 1d
        start_date: Başlangıç tarihi
        end_date: Bitiş tarihi

    Returns:
        DataFrame: OHLCV + indicators
    """

    # 1. Binance API'den veri çek
    candles = fetch_binance_klines(symbol, timeframe, start_date, end_date)

    # 2. DataFrame'e dönüştür
    df = pd.DataFrame(candles, columns=['timestamp', 'open', 'high', 'low', 'close', 'volume'])

    # 3. Teknik göstergeleri hesapla
    df = calculate_all_indicators(df)

    # 4. Redis'e cache'le
    cache_data(f"{symbol}_{timeframe}", df)

    return df
```

### 2️⃣ Pattern Tespiti (Pattern Detection)

```python
def detect_patterns(df):
    """
    Yükseliş ve düşüş dönemlerini tespit et

    Returns:
        dict: {
            'bullish_periods': [(start, end, gain%)],
            'bearish_periods': [(start, end, loss%)],
            'sideways_periods': [(start, end)],
        }
    """

    patterns = {
        'bullish': [],
        'bearish': [],
        'sideways': []
    }

    # 1. Swing High/Low tespiti
    swings = detect_swing_points(df)

    # 2. Trend tespiti (ADX, EMA)
    trends = detect_trends(df)

    # 3. Yükseliş dönemleri
    for period in trends:
        if period['type'] == 'bullish':
            gain = calculate_gain(period)
            patterns['bullish'].append({
                'start': period['start'],
                'end': period['end'],
                'gain': gain,
                'duration': period['duration']
            })

    # 4. Düşüş dönemleri
    # ...

    return patterns
```

### 3️⃣ Ortak Nokta Analizi (Common Pattern Analysis)

```python
def analyze_common_patterns(df, patterns):
    """
    Yükseliş/düşüş öncesi ortak göstergeleri tespit et

    Returns:
        dict: Ortak özellikler ve güvenilirlik skorları
    """

    common_features = {
        'before_bullish': [],
        'before_bearish': []
    }

    # Yükseliş öncesi ortak noktalar
    for bull_period in patterns['bullish']:
        # Yükselişten 10-20 mum önce ne oldu?
        lookback = df[bull_period['start'] - 20 : bull_period['start']]

        features = {
            'rsi': lookback['rsi'].mean(),
            'macd_histogram': lookback['macd_histogram'].mean(),
            'volume': lookback['volume'].mean(),
            'ema_cross': check_ema_cross(lookback),
            'divergence': check_divergence(lookback),
            # ... daha fazla
        }

        common_features['before_bullish'].append(features)

    # İstatistiksel analiz - hangi göstergeler en tutarlı?
    stats = calculate_statistics(common_features)

    return stats
```

### 4️⃣ AI Analizi (AI Analysis)

```python
async def ai_analyze_patterns(patterns, common_features, df):
    """
    Gemini AI ile derin analiz

    Returns:
        dict: AI önerileri ve stratejiler
    """

    prompt = f"""
    # Trading Strategy Analysis Request

    ## Market Data Summary
    - Symbol: {df['symbol']}
    - Timeframe: {df['timeframe']}
    - Period: {df['start']} to {df['end']}
    - Total Candles: {len(df)}

    ## Detected Patterns

    ### Bullish Periods: {len(patterns['bullish'])}
    Average Gain: {calculate_avg(patterns['bullish'])}%

    Common indicators BEFORE bullish periods:
    {json.dumps(common_features['before_bullish'], indent=2)}

    ### Bearish Periods: {len(patterns['bearish'])}
    Average Loss: {calculate_avg(patterns['bearish'])}%

    Common indicators BEFORE bearish periods:
    {json.dumps(common_features['before_bearish'], indent=2)}

    ## Task

    Based on this historical data analysis:

    1. Identify the TOP 3 most reliable indicators that predict price movements
    2. Suggest optimal parameter values for each indicator
    3. Design a complete trading strategy with:
       - Entry conditions (long and short)
       - Exit conditions (take profit and stop loss)
       - Position sizing rules
    4. Provide expected win rate and profit factor estimates

    ## Output Format

    Return a JSON object with this structure:
    {{
        "top_indicators": [
            {{"name": "RSI", "reliability": 0.75, "optimal_params": {{"period": 14, "oversold": 30}}}},
            ...
        ],
        "strategy": {{
            "name": "...",
            "description": "...",
            "entry_long": ["condition1", "condition2"],
            "entry_short": ["condition1", "condition2"],
            "exit_long": {{"take_profit": "%", "stop_loss": "%"}},
            "exit_short": {{"take_profit": "%", "stop_loss": "%"}},
            "position_size": "..."
        }},
        "expected_performance": {{
            "win_rate": 0.60,
            "profit_factor": 1.5,
            "max_drawdown": 0.15
        }},
        "explanation": "..."
    }}
    """

    # Gemini API çağrısı
    response = await gemini_client.generate_content(prompt)

    # JSON parse
    strategy = json.loads(response.text)

    return strategy
```

### 5️⃣ Strateji Üretimi (Strategy Generation)

```python
def generate_strategy_code(ai_strategy):
    """
    AI önerisini Dart koduna dönüştür (Flutter app için)

    Returns:
        str: Dart strategy kodu
    """

    template = """
/// 🤖 AI Generated Strategy: {name}
/// Generated: {timestamp}
/// Expected Win Rate: {win_rate}%
/// Expected Profit Factor: {profit_factor}
///
/// Description: {description}

static List<StrategySignal> _{strategy_id}Strategy(
  List<CandleData> candles,
  Map<String, dynamic> params,
) {{
  final signals = <StrategySignal>[];

  // Parametreler
  {parameters}

  // İndikatörler
  {indicators}

  // Sinyal üretimi
  for (int i = startIndex; i < candles.length; i++) {{
    {signal_logic}
  }}

  return signals;
}}
"""

    # Template'i doldur
    code = template.format(
        name=ai_strategy['strategy']['name'],
        timestamp=datetime.now(),
        win_rate=ai_strategy['expected_performance']['win_rate'] * 100,
        profit_factor=ai_strategy['expected_performance']['profit_factor'],
        description=ai_strategy['strategy']['description'],
        strategy_id=generate_id(ai_strategy['strategy']['name']),
        parameters=generate_parameters(ai_strategy),
        indicators=generate_indicators(ai_strategy),
        signal_logic=generate_signal_logic(ai_strategy)
    )

    return code
```

---

## 🎨 UI/UX Tasarımı

### Ana Ekran (Dashboard)

```
┌────────────────────────────────────────────────────────────┐
│  🤖 AI Strategy Generator                     [User] [⚙️]  │
├────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  1️⃣ Data Selection                                   │ │
│  │                                                        │ │
│  │  Coin:     [BTCUSDT  ▼]    Timeframe:  [1h  ▼]      │ │
│  │  Period:   [Last 30 Days ▼]  or Custom [📅 ─ 📅]    │ │
│  │                                                        │ │
│  │                    [🔍 Analyze Data]                  │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  2️⃣ Pattern Analysis  (Loading: 45% ⏳)             │ │
│  │                                                        │ │
│  │  📈 Bullish Periods: 12 found                        │ │
│  │     Avg Gain: +8.5%  |  Avg Duration: 3.2 days      │ │
│  │                                                        │ │
│  │  📉 Bearish Periods: 8 found                         │ │
│  │     Avg Loss: -5.2%  |  Avg Duration: 2.1 days      │ │
│  │                                                        │ │
│  │  [View Pattern Details]                               │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  3️⃣ Common Indicators                               │ │
│  │                                                        │ │
│  │  Before Bullish Moves:                                │ │
│  │  • RSI: 35-45 (80% reliability)  ⭐⭐⭐⭐            │ │
│  │  • MACD Cross: Positive (75% reliability) ⭐⭐⭐     │ │
│  │  • Volume: +40% spike (65% reliability) ⭐⭐⭐       │ │
│  │                                                        │ │
│  │  [View Full Analysis]                                 │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  4️⃣ AI Strategy Generation                          │ │
│  │                                                        │ │
│  │  🤖 AI is analyzing patterns and generating          │ │
│  │     optimal strategy...                               │ │
│  │                                                        │ │
│  │     [████████████░░░░░░░░] 65%                       │ │
│  │                                                        │ │
│  │  Current Step: Calculating optimal parameters        │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

### Strateji Sonuç Ekranı

```
┌────────────────────────────────────────────────────────────┐
│  ✨ Generated Strategy: "AI Momentum Rider"                │
├────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  📊 Expected Performance                              │ │
│  │                                                        │ │
│  │  Win Rate:        65%  ⭐⭐⭐⭐                      │ │
│  │  Profit Factor:   1.8                                 │ │
│  │  Max Drawdown:    12%                                 │ │
│  │  Avg Trade:       +2.3%                               │ │
│  │                                                        │ │
│  │  Confidence Level: HIGH  🟢                           │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  🎯 Strategy Details                                  │ │
│  │                                                        │ │
│  │  Entry Long:                                          │ │
│  │  ✓ RSI crosses above 40                              │ │
│  │  ✓ MACD histogram turns positive                     │ │
│  │  ✓ EMA 9 > EMA 21                                    │ │
│  │                                                        │ │
│  │  Exit Long:                                           │ │
│  │  • Take Profit: +3.5%                                │ │
│  │  • Stop Loss: -1.5%                                  │ │
│  │                                                        │ │
│  │  [Show Full Details]                                  │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  📈 Backtest Results                                  │ │
│  │                                                        │ │
│  │  [Interactive Chart Here - TradingView Style]        │ │
│  │                                                        │ │
│  │  Total Trades: 45                                     │ │
│  │  Winning: 29 (64.4%)  |  Losing: 16 (35.6%)         │ │
│  │  Total Profit: +156.8 USDT                           │ │
│  │                                                        │ │
│  │  [Download Report]  [Backtest Again]                 │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
│  ┌──────────────────────────────────────────────────────┐ │
│  │  💾 Export Strategy                                   │ │
│  │                                                        │ │
│  │  [📱 Export to Flutter App]                          │ │
│  │  [💻 Download Dart Code]                             │ │
│  │  [📄 Download JSON]                                  │ │
│  │  [📊 Download Full Report (PDF)]                     │ │
│  │                                                        │ │
│  └──────────────────────────────────────────────────────┘ │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

---

## 🚀 API Endpoints

### 1. Data Analysis
```
POST /api/analyze
Body: {
  "symbol": "BTCUSDT",
  "timeframe": "1h",
  "start_date": "2024-01-01",
  "end_date": "2024-12-31"
}

Response: {
  "data_points": 8760,
  "patterns": {
    "bullish": [...],
    "bearish": [...],
    "sideways": [...]
  },
  "common_features": {...},
  "analysis_id": "uuid"
}
```

### 2. Generate Strategy
```
POST /api/generate-strategy
Body: {
  "analysis_id": "uuid",
  "preferences": {
    "risk_level": "medium",
    "trade_frequency": "medium",
    "position_size": "conservative"
  }
}

Response: {
  "strategy_id": "uuid",
  "strategy": {...},
  "expected_performance": {...},
  "code": "dart_code_here"
}
```

### 3. Backtest Strategy
```
POST /api/backtest
Body: {
  "strategy_id": "uuid",
  "test_data": {
    "symbol": "ETHUSDT",
    "timeframe": "1h",
    "start_date": "2024-01-01",
    "end_date": "2024-06-30"
  }
}

Response: {
  "backtest_id": "uuid",
  "results": {
    "total_trades": 45,
    "win_rate": 0.65,
    "profit_factor": 1.8,
    "total_profit": 156.8,
    "max_drawdown": 12.5,
    "trades": [...]
  }
}
```

### 4. Export Strategy
```
GET /api/export/{strategy_id}?format=dart

Response: {
  "format": "dart",
  "filename": "ai_momentum_rider_strategy.dart",
  "content": "// Dart code..."
}
```

---

## 🧮 Analiz Algoritmaları

### Pattern Detection Algorithms

#### 1. Swing Point Detection
```python
def detect_swing_points(df, lookback=5):
    """
    Swing high/low noktalarını tespit et
    """
    swing_highs = []
    swing_lows = []

    for i in range(lookback, len(df) - lookback):
        # Swing High: Ortadaki mum, etrafındakilerin hepsinden yüksek
        is_swing_high = all(
            df['high'].iloc[i] > df['high'].iloc[i-j] and
            df['high'].iloc[i] > df['high'].iloc[i+j]
            for j in range(1, lookback + 1)
        )

        if is_swing_high:
            swing_highs.append((i, df['high'].iloc[i]))

        # Swing Low: Ortadaki mum, etrafındakilerin hepsinden düşük
        is_swing_low = all(
            df['low'].iloc[i] < df['low'].iloc[i-j] and
            df['low'].iloc[i] < df['low'].iloc[i+j]
            for j in range(1, lookback + 1)
        )

        if is_swing_low:
            swing_lows.append((i, df['low'].iloc[i]))

    return swing_highs, swing_lows
```

#### 2. Trend Detection
```python
def detect_trends(df, adx_threshold=25):
    """
    ADX ve EMA kullanarak trend dönemlerini tespit et
    """
    trends = []
    in_trend = False
    trend_start = None
    trend_type = None

    for i in range(50, len(df)):
        adx = df['adx'].iloc[i]
        ema_9 = df['ema_9'].iloc[i]
        ema_21 = df['ema_21'].iloc[i]

        # Trend başlangıcı
        if not in_trend and adx > adx_threshold:
            in_trend = True
            trend_start = i
            trend_type = 'bullish' if ema_9 > ema_21 else 'bearish'

        # Trend bitişi
        elif in_trend and adx < adx_threshold:
            trends.append({
                'start': trend_start,
                'end': i,
                'type': trend_type,
                'duration': i - trend_start,
                'strength': df['adx'].iloc[trend_start:i].mean()
            })
            in_trend = False

    return trends
```

#### 3. Divergence Detection
```python
def detect_divergence(df, indicator='rsi', lookback=14):
    """
    Fiyat ve gösterge arasındaki uyumsuzluğu tespit et
    """
    divergences = []

    swing_highs_price, swing_lows_price = detect_swing_points(df)

    for i in range(1, len(swing_highs_price)):
        curr_high = swing_highs_price[i]
        prev_high = swing_highs_price[i-1]

        # Fiyat daha yüksek ama RSI daha düşük = Bearish Divergence
        if (curr_high[1] > prev_high[1] and
            df[indicator].iloc[curr_high[0]] < df[indicator].iloc[prev_high[0]]):
            divergences.append({
                'type': 'bearish',
                'index': curr_high[0],
                'reliability': calculate_reliability(df, curr_high[0])
            })

    return divergences
```

### Statistical Analysis

```python
def calculate_pattern_reliability(patterns, outcomes):
    """
    Pattern'lerin güvenilirliğini istatistiksel olarak hesapla
    """
    reliability_scores = {}

    for indicator in ['rsi', 'macd', 'volume', 'ema_cross']:
        # Her pattern için indicator değerlerini topla
        values = [p[indicator] for p in patterns]

        # Başarılı pattern'ler
        successful = [v for v, o in zip(values, outcomes) if o['success']]

        # Güvenilirlik skoru = başarı oranı * tutarlılık
        success_rate = len(successful) / len(values) if values else 0
        consistency = 1 - (np.std(successful) / np.mean(successful)) if successful else 0

        reliability_scores[indicator] = {
            'success_rate': success_rate,
            'consistency': consistency,
            'score': (success_rate + consistency) / 2
        }

    # Skorlara göre sırala
    sorted_indicators = sorted(
        reliability_scores.items(),
        key=lambda x: x[1]['score'],
        reverse=True
    )

    return sorted_indicators
```

---

## 📦 Proje Yapısı

```
strategy-generator/
├── frontend/                  # Next.js app
│   ├── app/
│   │   ├── page.tsx          # Ana sayfa
│   │   ├── analyze/
│   │   │   └── page.tsx      # Analiz ekranı
│   │   ├── strategy/
│   │   │   └── [id]/
│   │   │       └── page.tsx  # Strateji detay
│   │   └── api/              # API routes
│   ├── components/
│   │   ├── CoinSelector.tsx
│   │   ├── PatternViewer.tsx
│   │   ├── StrategyCard.tsx
│   │   └── BacktestChart.tsx
│   ├── lib/
│   │   ├── api.ts            # API client
│   │   └── utils.ts
│   └── package.json
│
├── backend/                   # Python FastAPI
│   ├── app/
│   │   ├── main.py           # FastAPI app
│   │   ├── routers/
│   │   │   ├── analyze.py
│   │   │   ├── generate.py
│   │   │   └── backtest.py
│   │   ├── services/
│   │   │   ├── data_collector.py
│   │   │   ├── pattern_detector.py
│   │   │   ├── ai_analyzer.py
│   │   │   └── strategy_generator.py
│   │   ├── models/
│   │   │   ├── strategy.py
│   │   │   └── analysis.py
│   │   └── utils/
│   │       ├── indicators.py
│   │       └── helpers.py
│   ├── requirements.txt
│   └── Dockerfile
│
├── database/
│   └── migrations/
│
├── docker-compose.yml
└── README.md
```

---

## 🎯 Geliştirme Roadmap

### Phase 1: MVP (4 hafta)
- ✅ Temel veri toplama (Binance API)
- ✅ Basit pattern tespiti (swing points, trends)
- ✅ Gemini AI entegrasyonu
- ✅ Basit strateji üretimi
- ✅ Web UI (Next.js)
- ✅ Export to Dart code

### Phase 2: Advanced Features (4 hafta)
- ✅ Gelişmiş pattern tespiti (divergence, chart patterns)
- ✅ İstatistiksel analiz
- ✅ Backtest engine
- ✅ Kullanıcı hesapları
- ✅ Strateji kaydetme/paylaşma

### Phase 3: AI Enhancement (3 hafta)
- ✅ Machine learning modelleri
- ✅ Multi-timeframe analizi
- ✅ Auto-optimization
- ✅ Real-time monitoring

### Phase 4: Production (2 hafta)
- ✅ Performance optimization
- ✅ Security hardening
- ✅ Documentation
- ✅ Deploy

---

## 💰 Maliyet Tahmini

### AI API Costs (Gemini)
- 1M input tokens: $0.075
- 1M output tokens: $0.30
- Tahmini aylık: ~$50-100 (1000 analiz için)

### Infrastructure
- Vercel (Frontend): $0 (Hobby plan)
- Railway (Backend): $5-20/ay
- PostgreSQL: $0-15/ay
- Redis: $0-10/ay

**Toplam Aylık: ~$70-150**

---

## 🔐 Güvenlik

- API rate limiting
- Input validation
- SQL injection koruması
- XSS koruması
- CORS yapılandırması
- API key encryption
- User authentication (JWT)

---

## 📊 Başarı Metrikleri

- Üretilen strateji sayısı
- Ortalama güvenilirlik skoru
- Kullanıcı memnuniyeti
- Backtest başarı oranı
- API response time
- Uptime %99.9+

---

## 🎁 BONUS: Örnek Kullanım

```bash
# 1. Veri analizi başlat
curl -X POST http://localhost:8000/api/analyze \
  -d '{"symbol": "BTCUSDT", "timeframe": "1h", "period": "30d"}'

# 2. Strateji üret
curl -X POST http://localhost:8000/api/generate-strategy \
  -d '{"analysis_id": "uuid", "risk_level": "medium"}'

# 3. Backtest yap
curl -X POST http://localhost:8000/api/backtest \
  -d '{"strategy_id": "uuid", "test_period": "3m"}'

# 4. Export
curl http://localhost:8000/api/export/uuid?format=dart > strategy.dart
```

---

**Oluşturulma:** 2025-01-09
**Versiyon:** 1.0
**Durum:** Design Phase
