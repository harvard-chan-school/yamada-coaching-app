# 究極のフロントエンド UI/UX 設計・デザイン仕様（SSOT / v3.0）

**目的**: 2026年以降のAI Agent体験で「持続的行動変容」と「感動体験」を同時に実現する。
**核心思想**: 山田さんの栄養指導が生む「褒められて頑張れる感動」をiPhoneアプリで再現する。
**設計原則**: ユーザージャーニー・ファースト。技術構造ではなく、人間の体験フローで設計する。
**PDCA原則**: UI/UX設計 → 仮想ユーザー体験 → 評価 → バックエンド要求 → 実装。
**対象**: 英語ユーザー（US/UK/EU）向けカロリートラッキング＋AIコーチングアプリ。

---

## 0) v2.6 → v3.0 差分要約

### 根本的な再設計
- **構造変更**: Spine中心 → ユーザージャーニー中心に再編。Spineは「実現手段」として残存
- **新設**: Onboarding Flow / Chat Experience / Habit Design / Setback Recovery / Wow Moments / App-External Experience
- **改善**: Home画面の認知負荷を8→3要素に低減、Progressive Disclosureの徹底
- **深化**: 山田さんコーチングの6原則をUI上の具体的な体験に落とし込み
- **最新研究反映**: Agentic UX Mixed-Initiative / Trust Calibration / Micro-Interactions / Memory Transparency

### v3.0リサーチ強化（20+回のWebリサーチに基づく追加）
- **Identity-Based Habit Formation**: 行動→アイデンティティのフレーミング変換（§1.3）
- **Peak-End Rule**: セッションのピークとエンドの意図的設計（§1.4）
- **Dark Pattern Avoidance**: 明示的禁止リスト + 代替設計（§1.5）
- **Morning/Evening Bookends**: WHOOP式 Daily Outlook/Review パターン（§4.3）
- **Celebration 3-Tier System**: Subtle Nod / Warm / Grand の段階設計（§4.4）
- **Compassionate Streak + Emergency Skip Days**: 思いやりストリーク + 週2スキップ枠（§7.4）
- **Live Activity**: iOS ロックスクリーンのリアルタイム体験（§10.3）
- **Push Notification RL Optimization**: 2-Model RL + Permission Priming + MRT（§10.5）
- **Accessibility / WCAG 2.2**: Reduced Motion / Dynamic Type / VoiceOver / Dark Mode（§10A）
- **Anticipatory Design**: Proactive AI の3パターン + 制約原則（§10B）
- **Trust Calibration Progression**: 4段階の信頼構築モデル + 確信度インジケーター（§10C）
- **Research Evidence追加**: 17件の新エビデンス→設計要件→KPI対応（§15）
- **Evidence Credibility & Authority Design**: エビデンス3層Progressive Disclosure + 権威的ソース管理アーキテクチャ（§1.7, §10D）
- **Competitor Analysis統合**: Noom/WHOOP/Oura/Headspace/Lark/MyFitnessPal/Flo/ChatGPT Health/BitePal の知見反映

### v2.6からの継承（変更なし）
- 10 Spine の概念定義（§A 付録に移動）
- Progressive Response（skeleton state + polling）
- 3つのフィードバックループ（RULE_HIGH_SUPPRESSION / RULE_LOW_EXPLAIN_ENGAGEMENT / RULE_HIGH_BURDEN）
- KPI定義の大部分（§12 に再編）
- /state /events /exposures のAPI構造（§11 に再編）

---

## 1) 設計思想: 「コーチが隣にいる」体験

### 1.1 山田さんコーチングの核心原則（UI実装対応表）

| # | 原則 | yamada_rawからの根拠 | UI上の体現 |
|---|------|---------------------|-----------|
| 1 | **Praise First** | 「脂が多かったかな？という振り返り素晴らしいです！」 | ログ直後の即時ACK。何か1つ良い点を見つけて言語化 |
| 2 | **Guilt Avoidance** | 「フライを食べる日があってもよいと思いますよ(^^)」 | setback時にジャッジなしの共感メッセージ。絶対に叱らない |
| 3 | **Science-Backed** | 「セカンドミール効果といって…」 | 提案に必ず1文の「なぜ」を添える。Explain Liteで詳細展開可能 |
| 4 | **Specific Behavior** | 「スタバならラップ系がおすすめ」「バーミヤンなら麻婆豆腐」 | 抽象目標ではなく「今日のこの1つ」を提案。食材/メニュー名レベル |
| 5 | **Personal Adaptation** | 「外食の仕方などいつも工夫されているので」 | ユーザーの文脈（時間帯/場所/習慣）を参照した個別化 |
| 6 | **Companion Posture** | 「しっかりサポートさせていただく中で定着していく方が多くいらっしゃいました」 | 「一緒にやりましょう」のトーン。指示ではなく伴走 |

### 1.2 感動設計の3原則

**原則A: 小さな勝ちの即時認識**
- ユーザーが行動するたびに「できた」を可視化する
- 「体重が減った」だけでなく「自分で調整できるようになった」「3日連続でバランスの良い食事」等のスキル成長を言語化
- 根拠: yamada_rawの「夕食の組み立て方がマスターできて来たら、もうエキスパートです✨」

**原則B: 物語としての蓄積**
- 日々の行動を「あなたの物語」として時系列で紡ぐ
- setbackも物語の一部（「挫折→回復」は物語の最も感動的なアーク）
- 根拠: 2026年Narrative UX研究「フィットネスアプリはステップを追跡するだけでなく、健康への旅の物語を語るべき」

**原則C: 大人が褒められる喜びの再発見**
- yamada_rawのユーザー: 「年を重ねると褒められる喜びを忘れかけてたのか、こんなにも頑張れてしまうのかと感動モノです」
- AIコーチは「具体的な観察に基づく本気の承認」を行う。汎用的な「Great job!」は禁止

### 1.3 Identity-Based Behavior Change（アイデンティティ変容設計）

2026年の習慣形成研究で最も注目される概念。行動を「する」ではなく「である」にフレーミングする:

| 従来のフレーミング | Identity-Based フレーミング |
|---|---|
| "Log your meals" | "You're becoming someone who pays attention to what they eat" |
| "Eat more vegetables" | "You're a person who nourishes their body" |
| "Exercise 3 times a week" | "You're building an active lifestyle" |

- LLMプロンプトに `identity_reinforcement` を追加し、Growth/Plateau フェーズで自然にアイデンティティ言語を使用
- Milestone達成時に「行動の達成」ではなく「あなたが変わった」と伝える
- 根拠: 重要な自己アイデンティティに結びつけられた行動は、持続率が飛躍的に向上（BCT研究）

### 1.4 Peak-End Rule（感動体験のタイミング設計）

Daniel Kahnemanの研究に基づき、ユーザーは「最も感情が高まった瞬間（Peak）」と「体験の終わり（End）」で全体の印象を判断する:

- **Peak の設計**: Milestone Celebration / 予期せぬ AI の洞察（Unexpected Insight）/ キラーフレーズ
- **End の設計**: 毎セッション終了時にポジティブな振り返り + 次回への期待（Evening Review）
- **Anti-Peak の回避**: setback通知 / 目標未達成の表示は「ピーク」にしない（トーンで緩和）

### 1.5 Dark Pattern Avoidance（回避すべき設計パターン）

ヘルスアプリは全カテゴリ中最もダークパターン使用率が高い（平均8.8個/アプリ）。本アプリでは以下を明示的に禁止:

| 禁止パターン | 具体例 | 代替設計 |
|---|---|---|
| **Confirmshaming** | "No thanks, I don't care about my health" | "Not now" / "Skip" |
| **Streak Guilt** | 悲しいマスコット + "You broke your streak!" | "Welcome back! Ready to pick up?" |
| **False Urgency** | "Only 2 spots left!" / カウントダウン | 時間的プレッシャーなしの選択 |
| **Food Moralizing** | 食品を「良い」「悪い」にカテゴリ化 | 栄養密度に基づくニュートラルな情報 |
| **Excessive Gamification** | ポイント・バッジ・リーダーボードの乱用 | 意味のあるマイルストーンの祝福 |
| **Privacy Zuckering** | プライバシー設定を見つけにくくする | Settings画面のトップレベルに配置 |

### 1.6 Progressive Coaching Maturity（指導→伴走→自立）

ユーザーとの関係性は時間とともに進化する。UIもそれに合わせて変化する:

| Phase | 期間目安 | AIの役割 | UI特徴 |
|-------|---------|---------|--------|
| **Onboarding** | Day 1-3 | 導き手 | 具体的指示が中心。「まずこれを試して」 |
| **Growth** | Week 1-4 | メンター | 選択肢提示。「AとBどちらが合いそう？」 |
| **Plateau** | Month 2+ | 伴走者 | ユーザーの判断を承認。「いい調整ですね！」 |
| **Recovery** | setback時 | 安全基地 | ジャッジなし共感。「大変でしたね。次はこれだけ」 |

### 1.7 Evidence Credibility & Scientific Authority Design（エビデンス信頼性設計）

ヘルスアプリにおいて、**科学的権威の引用は信頼構築と行動変容の2つを同時に実現する**。BitePal（月50k DL、MRR $350k）の成功要因分析、ShapeofAI引用パターン研究、2026年ヘルス情報信頼性研究に基づく。

#### 1.7.1 なぜエビデンス引用が必要か

X上でのBitePal分析スレッド（230万+ impressions）から抽出された核心インサイト:

| インサイト | 根拠 | 本アプリへの示唆 |
|---|---|---|
| **Authority + Specificity = Trust + Conversion** | 「Harvard cite + 4.2x faster claim = credibility-clean onboarding」 | 権威的ソース名 + 具体的数値で信頼を構築 |
| **エビデンス引用の2重効果** | 「For health apps it does two jobs: builds trust AND makes the outcome feel possible」 | 信頼だけでなく「実現可能感」の醸成にも使う |
| **Visual Design → Credibility** | 「the visual design is quite good which creates trust」/ 研究: ビジュアル品質が信頼性判断に直接影響 | クリーンなタイポグラフィ+権威ロゴが信頼の土台 |
| **リテンションの本質** | 「Installs don't make $350k, habits do. Retention is doing the heavy lifting.」 | エビデンスは初回信頼だけでなく継続的な意味づけに使う |
| **大多数が省略する差別化ポイント** | 「Most apps skip citing sources because it feels like extra work」 | 競合との差別化になる。ただし「さりげなさ」が鍵 |

#### 1.7.2 エビデンス3層Progressive Disclosure

エビデンスの表示は**ユーザーの関心レベルに応じて3層で段階的に開示**する。興味がないユーザーにはほぼ見えず、深く知りたいユーザーには信頼できる詳細が見える:

**Layer 1: Subtle Authority Hint（すべてのコーチメッセージ）**
- Coach Feedback やチャットの提案に、さりげない1語の権威タグを付与
- 例: "Fiber helps you stay full longer. `Based on nutrition research`"
- 実装: メッセージ末尾に薄いグレーの小さなテキスト。タップでLayer 2展開
- **禁止**: 過度なロゴ表示や「HARVARD SAYS」のような押し付け。さりげなさが信頼を生む

**Layer 2: Evidence Card（"Why this?" タップ時）**
- Coach Feedback Cardの "Why this?" ボタンをタップすると、科学的根拠の要約が展開される
- 表示内容: ソース機関名 + 研究要約（1-2文）+ 信頼度
```
┌─────────────────────────────┐
│ 📖 Why this advice?          │
│                              │
│ 🏛 Harvard School of Public  │
│   Health: "Dietary fiber      │
│   increases satiety and       │
│   reduces overall calorie     │
│   intake."                    │
│                              │
│ [Learn more ↗]  [Got it]     │
└──────────────────────────────┘
```
- "Learn more ↗" タップでLayer 3（アプリ内ブラウザまたは専用ページ）へ遷移
- **重要**: 研究を直接引用するのではなく、LLMが咀嚼した平易な1-2文 + 「どの機関の知見に基づくか」の明示

**Layer 3: Science Library（Journey画面内 or Settings内）**
- 本アプリが参照するエビデンスの全体像を閲覧できる専用セクション
- カテゴリ別整理: Nutrition Science / Behavioral Science / Exercise Science / Sleep & Recovery
- 各エントリ: ソース機関 + 要約 + 信頼度タグ + 「この知見がアプリでどう使われるか」の説明
- ユーザーが能動的にアクセスしたい場合のみ利用（Home画面からの自動誘導はしない）

#### 1.7.3 権威的ソースの扱い原則

| 原則 | 説明 | 禁止パターン |
|---|---|---|
| **さりげなさ優先** | 権威を「押し付け」ではなく「安心感」として使う | 全メッセージにハーバードロゴ表示 |
| **具体性** | 「研究による」ではなく「ハーバード公衆衛生大学院の研究」 | 「Scientists say...」のような曖昧な引用 |
| **正確性** | LLMが参照するエビデンスは定期的にバックエンドで更新・検証 | 古い/撤回された研究の放置 |
| **非商業性** | エビデンスは純粋に信頼構築のため。有料機能への誘導に使わない | 「Harvard-backed premium plan」 |
| **アクセシビリティ** | VoiceOver/Dynamic Type対応。ソース名は `accessibility_label` 付き | アイコンだけの表示 |

#### 1.7.4 バックエンドのエビデンスソース管理アーキテクチャ

エビデンスは**コンテンツとして管理**し、開発者やドメイン専門家が容易に追加・更新・非推奨化できる設計:

**データ構造**: `datasets/authoritative_sources.jsonl`
```json
{
  "source_id": "SRC-001",
  "institution": "Harvard T.H. Chan School of Public Health",
  "institution_short": "Harvard",
  "domain": "nutrition",
  "category": "macronutrients",
  "claim_summary": "Dietary fiber increases satiety and reduces overall calorie intake",
  "claim_detail": "The Nutrition Source recommends 20-30g of fiber daily for optimal health outcomes.",
  "evidence_level": "strong",
  "source_url": "https://www.hsph.harvard.edu/nutritionsource/carbohydrates/fiber/",
  "last_verified_at": "2026-01-15",
  "status": "active",
  "tags": ["fiber", "satiety", "calorie_reduction"],
  "applicable_contexts": ["MEAL_LOGGED", "COACH_TIP"],
  "display_priority": 1
}
```

**ソース管理の運用ルール**:
- **追加**: ドメイン専門家が新ソースをJSONLに追加 → validation scriptで形式チェック → review → merge
- **更新**: `last_verified_at` を定期的に更新。6ヶ月以上未検証のソースは `needs_review` フラグ
- **非推奨化**: 研究が撤回/更新された場合、`status: "deprecated"` + `deprecated_reason` を設定
- **LLM連携**: orchestrator.py がコンテキストに適したソースを `authoritative_sources.jsonl` から選択し、LLMプロンプトに注入
- **エビデンスレベル**: `strong`（メタ分析/RCT/主要機関公式）/ `moderate`（コホート研究/専門家コンセンサス）/ `emerging`（予備研究/新知見）

**初期ソースカテゴリ**:
| カテゴリ | 主要機関例 | 用途 |
|---|---|---|
| Nutrition Science | Harvard Nutrition Source, USDA FoodData Central, WHO | 食事提案の根拠 |
| Behavioral Science | APA, Stanford Behavior Design Lab | 習慣化/動機づけの根拠 |
| Exercise Science | ACSM, WHO Physical Activity Guidelines | 運動提案の根拠 |
| Sleep & Recovery | NIH National Sleep Foundation, Matthew Walker Lab | 睡眠/回復の根拠 |

---

## 2) ユーザージャーニー全体像

ユーザーはOnboarding → Growth → Plateauの3フェーズを辿り、随時Recoveryフェーズへ遷移しうる。各フェーズは**期間＋定量的条件**の組み合わせで判定する。

### 2.0 フェーズ遷移条件（Maturity Phase Detection）

| 遷移 | 期間条件 | 定量的条件（いずれか満たせば遷移） |
|------|---------|--------------------------------|
| Onboarding → Growth | Day 3+ | onboarding全7ステップ完了 AND 初回ログ記録済み |
| Growth → Plateau | Day 56+ (8週) | habit_graduation_count >= 2 AND consistency_rate_30d >= 0.7 |
| Any → Recovery | 即時 | days_since_last_log >= 2 OR weight_spike_detected OR negative_sentiment_detected |
| Recovery → 元のPhase | 即時 | 復帰ログ記録 AND setback未検出 |

**Trust Stage** は並行して進行する4段階（Exploring → Building → Established → Mature）。
- Exploring → Building: interaction_count >= 10 AND positive_feedback_rate >= 0.6
- Building → Established: interaction_count >= 30 AND consistency_rate_7d >= 0.5
- Established → Mature: interaction_count >= 100 AND days_active >= 30

### 2.1 Day 0: ダウンロード → 初回起動（Onboarding）
- **目標**: 5分以内に初回コーチングFBを受け取る
- **体験**: Welcome → 名前入力 → 目標設定 → AI開示 → 通知許可 → 初回ログ → 初回FB
- **フェーズ特性**: 高ガイド、低自律性、explicit next step
- **KPI**: onboarding_completion_rate >= 0.7, time_to_first_coaching <= 300s

### 2.2 Day 1-3: 最初の習慣形成（First Loop）
- **目標**: 1つ目のhabitを3日連続で実行
- **体験**: morning bookend → ログ促進 → 称賛FB → 進捗可視化 → evening bookend
- **フェーズ特性**: 具体的なimplementation intention提示、高頻度の称賛
- **KPI**: first_day_return_rate >= 0.5, habit_adoption_rate >= 0.6

### 2.3 Week 1-2: コーチングリズムの確立（Rhythm）
- **目標**: ログ + コーチFBのループが日常に定着
- **体験**: Focus Card → ログ → FB → Habit提案 → Evidence表示（Layer 1-2）
- **フェーズ特性**: choice offeringで自律性向上、Trust Building
- **KPI**: retention_rate_7d >= 0.1, habit_completion_7d >= 0.7

### 2.4 Week 3+: 自立と深化（Mastery）
- **目標**: ユーザーが自走でき、コーチは伴走者になる
- **体験**: 簡潔なFB → 自律的な選択 → 深いEvidence（Layer 3） → 物語的振り返り
- **フェーズ特性**: autonomy acknowledgment、minimal intervention
- **KPI**: trust_progression_rate >= 0.5, habit_graduation_rate >= 0.3

### 2.5 Any Time: setback → 回復（Recovery）
- **目標**: 罪悪感なしで安全に復帰できる
- **体験**: compassionate welcome back → 小さな成功の再確認 → 簡易ログ → 低負荷habit
- **フェーズ特性**: guilt-free、minimal ask、compassionate tone
- **KPI**: recovery_return_rate >= 0.4, guilt_free_rate >= 0.95

---

## 3) Onboarding Flow（Day 0 / 5分以内）

### 3.1 設計原則
- **5分以内**に初回のコーチングメッセージを受け取る体験を提供
- **期待値設定**: AIコーチの能力と限界を明確にする
- **Trust Building**: EU AI Act Art.50準拠のAI開示 + 「一緒にやりましょう」のトーン
- **Progressive Profile**: 最低限の情報で開始し、使いながら情報を蓄積
- **Value Before Effort**: 質問の前に価値を提示（「あなたに合ったプランを作ります」）

### 3.2 具体的フロー（7ステップ）

**Step 1: Welcome Screen（10秒）**
- ビジュアル: 温かみのあるイラスト + シンプルなタグライン
- コピー例: "Your personal nutrition coach, powered by AI"
- CTA: "Let's get started" (1タップ)
- AI開示: 画面下部に小さく "Powered by AI. Not a substitute for medical advice."

**Step 2: Quick Profile（60秒）**
- 聞くこと: 性別 / 年齢帯 / 身長 / 体重 / 活動量
- UI: カード形式の1問1答。スワイプまたはタップで進む
- 各質問の上に「なぜ聞くのか」を1行で表示: "This helps us calculate your daily needs"
- **禁止**: 一括フォーム。必ず1問ずつ

**Step 3: Goal Setting（30秒）**
- 3択から選ぶ: "Lose weight" / "Eat healthier" / "Build muscle"
- 選択後に具体化: "How much change are you aiming for?" (スライダーまたは選択肢)
- AI生成のフィードバック: "Based on your info, here's what a healthy pace looks like: ~1 lb per week"
- **Evidence-Backed Outcome Visualization**（BitePalパターン応用）:
  - 選択した目標に対する視覚的タイムラインを表示（例: 12週間の予測曲線）
  - 権威的ソースの小さなタグ: "Pace recommended by nutrition science" （タップでLayer 2展開）
  - 目標を具体化・現実的に感じさせる効果（「Authority + Specificity = Trust + Conversion」原則）
  - **禁止**: "4.2x faster" のような検証不能な比較表現。あくまでエビデンスに基づくペースを提示

**Step 4: AI Coach Introduction（20秒）**
- コーチのペルソナ紹介（名前なし。"Your AI nutrition coach"）
- 明確なAI開示: "I'm an AI coach. I learn from nutrition science and your personal data to give you tailored advice. I'm not a doctor — for medical questions, please consult a healthcare professional."
- トーン設定: "I'm here to support you, not judge you. Think of me as a friendly expert who's always in your corner."
- ユーザーの同意: "Sounds good!" / "Tell me more"

**Step 5: First Meal Log（90秒）**
- プロンプト: "What did you eat most recently? Let's start with that."
- 入力方法: 写真 / テキスト / 音声 の3択を提示
- 入力後、即座にAIコーチの初回フィードバックを生成:
  - Praise First: 「Great choice on the protein!」（何か1つ具体的に褒める）
  - One Small Step: 「One tip for next time: try adding a handful of greens.」
  - Why: 「Fiber helps you stay full longer.」

**Step 6: First Habit Suggestion（30秒）**
- AIが1つだけ提案: "Based on what I see, here's your first small goal:"
- 例: "Log your meals for 3 days straight"
- Implementation Intention形式: "When: after each meal / What: take a photo and send it here"
- ユーザーの選択: "I'll try this!" / "Suggest something else"

**Step 7: Notification Permission（15秒）**
- 通知許可の前にwhy を説明: "I'll send you a gentle nudge at mealtimes — no spam, promise"
- デフォルトは「1日2回まで」
- "You can change this anytime in Settings"

### 3.3 Onboarding KPI
- onboarding_completion_rate >= 0.7
- time_to_first_coaching_message <= 300s (5分)
- first_day_return_rate >= 0.5
- notification_opt_in_rate >= 0.6

---

## 4) Home Screen Design（メイン画面）

### 4.1 設計原則
- **3つ以下のフォーカス**: 認知負荷を最小化。1画面で伝える情報は最大3要素
- **最重要情報はスクロールなしで見える**: Above the fold に核心を配置
- **文脈適応**: 時間帯・直近のアクション・ユーザーの状態で表示を動的に変更
- **Thumb Zone最適化**: 主要操作は画面下半分（片手操作可能エリア）に配置

### 4.2 画面構成（3層構造）

```
┌─────────────────────────────┐
│  Layer 1: Greeting + Status │  ← Above the fold
│  (固定ヘッダー)              │
├─────────────────────────────┤
│  Layer 2: Today's Focus     │  ← Primary interaction zone
│  (1つの核心カード)           │
├─────────────────────────────┤
│  Layer 3: Quick Actions     │  ← Bottom tab area
│  (ログ・チャット・履歴)       │
└─────────────────────────────┘
```

### 4.3 Layer 1: Greeting + Status Bar

**Greeting（時間帯適応）**
- Morning: "Good morning, [Name]! Ready for a great day?"
- Afternoon: "How's your day going, [Name]?"
- Evening: "Nice work today, [Name]."
- 特殊: setback後は "Welcome back. No judgment here."

**Status Bar（3指標以内）**
- 現在のstreak: "🔥 Day 7" （Consistency Rate表示。途切れてもリセットせず "7 of last 8 days" と表示）
- 本日のログ状況: "2/3 meals logged" （簡潔なプログレス）
- 週間トレンド: 矢印アイコン1つ（↗improving / →stable / ↘needs attention）

**Morning/Evening Bookend Pattern（WHOOP式 Daily Outlook/Review）**
- **Morning Outlook（朝 / アプリ初回起動時）**: 今日の1つのフォーカス + 昨日のハイライト
  - 例: "Yesterday you nailed your protein target. Today's focus: try a veggie with lunch."
- **Evening Review（夜 / 最終ログ後）**: 今日の要約 + 明日への橋渡し
  - 例: "Today: 3/3 meals logged, great balance! Tomorrow tip: prep a healthy snack."
- ユーザーの生活パターンから自動的に Morning/Evening を判定
- Peak-End Rule の「End」をEvening Reviewで最適化

**Outcome Progress（条件付き表示）**
- outcome設定済みの場合: ミニ進捗バー + "On track" / "Needs a nudge"
- outcome未設定の場合: Layer 2でSetup CTAを最優先表示

### 4.4 Layer 2: Today's Focus Card（動的1枚カード）

Layer 2は**文脈に応じて1枚のカードを表示**する。表示ロジック:

**優先順位（上から判定、最初にマッチしたものを表示）**:

| 優先度 | 条件 | 表示カード |
|--------|------|-----------|
| P0 | AI Disclosure未表示 | AI Disclosure Card |
| P0 | Outcome未設定 | Outcome Setup Card |
| P1 | setbackシグナルあり | Recovery Card |
| P1 | 直近にログあり（30分以内） | Coach Feedback Card |
| P2 | マイルストーン達成 | Celebration Card |
| P2 | 未完了Habitあり | Today's Habit Card |
| P3 | Narrative更新あり | Story Update Card |
| P3 | デフォルト | Proactive Suggestion Card |

**各カードの詳細設計**:

#### Coach Feedback Card（最頻出）
```
┌─────────────────────────────┐
│ 🎯 Great protein choice!    │  ← Praise First (1行)
│                             │
│ That grilled chicken hits   │  ← 具体的観察 (2行以内)
│ your protein target.        │
│                             │
│ 💡 One tip: add some leafy │  ← Next Step (1つだけ)
│ greens for fiber.           │
│                             │
│ [Why this?]  [Got it ✓]    │  ← Explain Lite + ACK
└─────────────────────────────┘
```
- "Why this?" タップで Explain Lite + Evidence Card が展開（inline accordion / §1.7 Layer 2準拠）
  - 展開内容: 科学的根拠の要約（1-2文）+ ソース機関名（例: "Based on Harvard Nutrition Source"）
  - "Learn more ↗" で Science Library（§10D Layer 3）へ遷移
  - エビデンスがない一般的提案の場合は、AIの観察根拠のみ表示（無理にソースを付けない）
- "Got it ✓" タップでACKイベント記録 + haptic feedback
- カード全体をスワイプで次のカードに切替可能

#### Today's Habit Card
```
┌─────────────────────────────┐
│ 📋 Your focus for today     │
│                             │
│ ☐ Log all 3 meals          │  ← シンプルな1タスク
│   (When: after each meal)   │  ← Implementation Intention
│                             │
│ Progress: ●●○ (2/3 done)   │  ← ミニ進捗
│                             │
│ [Complete ✓]  [Skip today] │  ← 完了 or スキップ（自律性尊重）
└─────────────────────────────┘
```

#### Celebration Card（マイルストーン時 / 3段階設計）

セレブレーションは「本物の達成を祝い、些細なアクションは祝わない」原則に基づく3段階:

**Tier 1: Subtle Nod（日常の小さな達成）**
- トリガー: ToDo完了、1食ログ完了
- 表現: チェックマークのバウンスアニメーション + `UINotificationFeedbackGenerator.success`
- テキスト: なし（アニメーションのみ）

**Tier 2: Warm Celebration（中程度の達成）**
- トリガー: 3-day streak、habit完了、25%/50% progress
- 表現: カード内アニメーション + サウンド + haptic
```
┌─────────────────────────────┐
│ 🎯 3-Day Streak!            │
│ "That's the hardest part    │
│  done. You're building      │
│  momentum."                 │
│ [Keep going →]              │
└─────────────────────────────┘
```

**Tier 3: Grand Celebration（大きな達成 / Peak Moment設計）**
- トリガー: 7-day streak、habit卒業、100% progress、30-day consistency
- 表現: フルスクリーン confetti + Core Haptics カスタムパターン（徐々に強くなる3連パルス）+ キラーフレーズ
```
┌─────────────────────────────┐
│         🎉                  │
│   7-Day Streak!             │  ← 大きく目立つ
│                             │
│ "You've logged every day    │
│  this week. That's not      │
│  luck — that's who you're   │
│  becoming."                 │  ← Identity-Based承認
│                             │
│ [See your journey →]        │  ← Timeline画面へ導線
└─────────────────────────────┘
```
- 3秒後に自動でフェードダウン（邪魔にならない）
- Reduced Motion有効時: confetti → 色のグラデーション変化（fade）

#### Recovery Card（setback時）
```
┌─────────────────────────────┐
│ 🤗 Welcome back             │
│                             │
│ "Everyone has off days.     │
│  What matters is you're     │
│  here now."                 │  ← ジャッジフリーの共感
│                             │
│ 💡 One easy win today:      │
│ "Just log one meal."        │  ← ハードルを極限まで下げる
│                             │
│ [I'm ready]  [Not today]   │
└─────────────────────────────┘
```

### 4.5 Layer 3: Bottom Navigation Bar

4タブの固定ナビゲーション:

| アイコン | ラベル | 機能 |
|---------|--------|------|
| 🏠 | Home | 現在地。Today's Focus |
| ➕ | Log | 食事ログ（写真/テキスト/音声）。中央に大きく配置 |
| 💬 | Coach | AIコーチとのチャット画面 |
| 📊 | Journey | タイムライン・進捗・物語 |

- "+" ボタンは他のタブより大きく、thumb zoneの中央に配置
- "Coach" タブに未読バッジ（AIからの新メッセージがある場合）

---

## 5) Chat Experience Design（AIコーチとの対話）

### 5.1 設計原則
- **山田さんパターンの再現**: ACK → Praise → Observation → One Tip → One Question
- **1ターン1問**: 1回のAI発話に質問は最大1つ
- **消化可能な分量**: 1メッセージ150文字以内。長い場合は分割送信（タイピングインジケータ付き）
- **沈黙の活用**: 深い質問の後は2秒待ってから次のメッセージを送信
- **Mixed-Initiative**: AIが先に話しかけることも、ユーザーが先に質問することも自然にできる

### 5.2 AIコーチの発話パターン

#### パターンA: ログ後のフィードバック
```
Coach: "Nice! I see you had grilled salmon for dinner. 🐟"      ← 観察
Coach: "That's a great omega-3 source — your body loves that."  ← Praise + Science
       "Based on nutrition research"                             ← Layer 1 Authority Hint（薄いグレー小テキスト）
Coach: "One thing I noticed: dinner was at 10pm.                 ← Gentle observation
        Any chance you could eat a little earlier tomorrow?"      ← One question
```
（3メッセージに分割。各メッセージ間に0.8秒のタイピングインジケータ）
- Authority Hintはタップ可能 → Evidence Card展開（§1.7 Layer 2）
- 全メッセージにHintを付ける必要はない。科学的根拠がある提案のみ（過剰表示は信頼を逆に損なう）

#### パターンB: プロアクティブチェックイン
```
Coach: "Hey! It's almost lunchtime. 🍽"              ← Context-aware timing
Coach: "Yesterday's lunch was a salad wrap — great   ← 過去の参照
        choice. Planning something similar today?"    ← Soft question
```

#### パターンC: setback後の復帰
```
Coach: "I noticed you haven't logged in a few days.  ← ジャッジなし観察
        Totally fine — life happens."
Coach: "When you're ready, just send me a photo of   ← ハードル下げ
        whatever you eat next. No pressure. 🤗"
```

#### パターンD: マイルストーン祝い
```
Coach: "Wait — did you see this? 🎉"
Coach: "You've been consistently choosing protein-rich ← 具体的スキル承認
        lunches for 2 weeks straight."
Coach: "That's not luck — that's a habit forming.     ← 成長の言語化
        You're becoming an expert at this. 💪"
```

### 5.3 ユーザー発話への応答ルール

| ユーザー発話タイプ | AIの応答 | 禁止事項 |
|------------------|---------|---------|
| 食事ログ | Praise + 1 observation + 1 tip | 批判・ジャッジ |
| 質問 | 科学的根拠を含む回答 + 「なぜ」 | 曖昧な回答 |
| 困難の相談 | 共感 + 具体的代替案 | 「頑張って」だけ |
| 成果報告 | 大きく祝う + 具体的に何が良かったか | 汎用的な「Great!」 |
| 離脱意思 | 受容 + 「いつでも戻れるよ」 | 引き止め・罪悪感誘導 |

### 5.4 Voice & Tone Guidelines

**基本トーン**: 温かい友人であり、栄養学に詳しい。押し付けない。
- 「You should」→「You might want to try」
- 「Don't eat」→「Instead of X, how about Y?」
- 「You failed」→ 使用禁止。代わりに「That's a normal part of the process」

**Phase別トーン調整**:
- Onboarding: 少し積極的。「I'd suggest...」「Here's a great first step...」
- Growth: 選択を提示。「Option A or B — what feels right?」
- Plateau: 承認中心。「You're really getting the hang of this.」
- Recovery: 最大限の柔らかさ。「Take your time. I'm here when you're ready.」

### 5.5 Chat KPI
- response_time_p95 <= 2000ms
- message_length_avg <= 150chars
- question_per_turn <= 1.0
- user_reply_rate >= 0.4
- conversation_satisfaction (CSAT) >= 4.0/5.0

---

## 5A) Voice Experience Design（音声体験設計）

音声入力は §5 Chat / §6 Meal Logging の**入力モダリティの1つ**であり、テキスト・写真と並ぶ3択の1つ。
独立機能ではなく、既存パイプラインへの入力チャネル拡張として位置づける。

### 5A.1 設計原則

1. **Say-it-then-confirm**: 発話→テキスト化→視覚確認→commit。ハンズフリーでも誤記録を防ぐ（参考: MyFitnessPal Voice Log 2024）
2. **Jumpstart Prompts**: 空白マイク画面を避け、文脈付きの開始フレーズを提示（参考: Headspace Ebb Voice Mode 2025/12）
3. **Context-Aware切り替え**: 移動中は音声メイン、静止中はテキスト+音声のハイブリッドUI
4. **オンデバイス処理優先**: 健康データはプライバシー最重要。iOS 26 SpeechAnalyzer（オンデバイスSTT）を第一選択とし、サーバー送信は明示的同意が必要
5. **Barge-in（割り込み許可）**: AIの読み上げ中にユーザーが話しかけて中断できること
6. **エラー時はシステム責任**: 「I didn't catch that — could you say it once more?」。2回失敗でテキスト入力へ自動フォールバック
7. **Memory-based応答**: 前回の発話コンテキストを引用した応答で感動体験を生む（参考: Ebb Enhanced Memory）

### 5A.2 音声入力フロー（STT → 既存Chat Pipeline）

```
[User taps mic] → [Jumpstart Prompt表示]
                → [User speaks]
                → [iOS SpeechAnalyzer / SFSpeechRecognizer (on-device STT)]
                → [Transcribed text表示 + 確認UI]
                → [User confirms / edits]
                → [既存 /chat/send pipeline（message_type: "voice"）]
                → [Text response表示]
```

- STTプロバイダ: iOS 26+は`SpeechAnalyzer`（完全オンデバイス）、iOS 18-19は`SFSpeechRecognizer`にフォールバック
- サーバー側は通常のテキストメッセージと同一パイプラインで処理（`message_type`フィールドでログ区別）
- 音声原データはデバイスに一時保存のみ、サーバーには転写テキストのみ送信

### 5A.3 音声食事ログ（ハンズフリーユースケース）

料理中・歩行中に食事を記録する体験:
1. Widget / Live Activity / 通知から「Log a meal」タップ
2. Jumpstart Prompt: 「What did you have? For example: "A bowl of oatmeal with blueberries for breakfast"」
3. 発話 → STT → 食品DB照合 → 確認カード表示:「Oatmeal with blueberries — 280 cal. Log this?」
4. 「Yes」発話 or タップで記録完了
5. Coach feedback: 通常Chatパイプライン経由で非同期応答

### 5A.4 音声出力（TTS / 将来設計）

**Phase 1（現在スコープ外）**: 読み上げなし。テキスト表示のみ。
**Phase 2（将来）**: コーチフィードバックのオプション読み上げ。
- TTS候補: Apple AVSpeechSynthesizer（オンデバイス）/ ElevenLabs（自然な声質）
- 読み上げ中のBarge-in対応必須
- ユーザー設定で読み上げON/OFFを制御

### 5A.5 Phase別 Voice Mode適応

| Phase | Voice解放度 | 理由 |
|-------|-----------|------|
| Onboarding | テキスト推奨（音声はオプション表示） | 初回はUI学習が優先。音声の誤認識リスクを避ける |
| Growth | 音声積極提示（Jumpstart Prompts表示） | 習慣形成期。フリクション除去が最優先 |
| Plateau | 音声+テキスト均等 | ユーザーの好みが確立済み |
| Recovery | 音声優先提示 | 最小労力でログ継続を促す。テキスト入力の心理的障壁を下げる |

### 5A.6 Voice KPI

| KPI ID | 定義 | 閾値 |
|--------|------|------|
| voice_input_adoption_rate | 音声入力を1回以上使ったユーザー割合 | >= 0.20 |
| voice_stt_accuracy | STT転写の正確度（ユーザー修正なし率） | >= 0.85 |
| voice_confirm_rate | 発話→確認→commit完了率 | >= 0.75 |
| voice_log_time_p50_sec | 音声食事ログの完了時間（中央値） | <= 15 |
| voice_fallback_to_text_rate | 音声失敗→テキストフォールバック率 | <= 0.15 |
| voice_e2e_latency_p95_ms | 発話終了→転写テキスト表示の遅延 | <= 500 |

### 5A.7 競合分析（Voice in Health Apps, 2026）

| アプリ | Voice実装 | 学べる点 |
|--------|----------|---------|
| Headspace Ebb | Voice Mode（2025/12）: Jumpstart Prompts + Enhanced Memory + MI対話 | 開始フリクション除去、Memory-based感動 |
| MyFitnessPal | Voice Log（2024）: 自然文発話→食品DB照合→一括ログ | Say-it-log-itの最小ステップ設計 |
| ChatGPT Health | 医療記録統合+Voice対話（2026/01） | マルチソース統合の参考 |
| Withings Omnia | スマートミラー型AIボイスアシスタント | ハンズフリー健康フィードバック |

### 5A.8 実装フェーズ

- **Phase 1（MVP）**: STT入力のみ（iOS SpeechAnalyzer / SFSpeechRecognizer）。Chat / Meal Log の入力モダリティとして統合
- **Phase 2**: TTS出力（オプション読み上げ）。Morning/Evening Bookendの音声配信
- **Phase 3**: Full Voice Conversation（音声のみでコーチングセッション完結）

---

## 6) Meal Logging Experience（食事記録）

### 6.1 設計原則
- **最短2タップでログ完了**: 写真を撮って送信。それだけ。
- **AIが補完**: 写真からメニュー名/カロリー/PFCを自動推定
- **完璧を求めない**: 「だいたい合ってればOK」のトーンで精度不安を軽減
- **即時フィードバック**: ログ完了から3秒以内にCoach Feedback Cardを表示

### 6.2 ログフロー

**Standard Flow（写真）**:
1. "+" タップ → カメラ起動（またはカメラロール選択）
2. 写真撮影 → AIが自動認識（「Grilled chicken, rice, salad — does this look right?」）
3. ユーザー確認: "Looks good!" / 修正
4. 時間帯の自動推定（手動修正可能）
5. 即座にCoach Feedback表示

**Quick Flow（テキスト）**:
1. "+" タップ → テキスト入力
2. 自然言語で入力: 「had a sandwich and coffee for lunch」
3. AI解析 → 確認 → フィードバック

**Voice Flow（音声）**:
1. "+" 長押し → 音声入力開始
2. 「ランチにサンドイッチとコーヒー」
3. AI解析 → 確認 → フィードバック

### 6.2.1 Dynamic Meal Time Estimation

食事記録のStep 4（時間帯の自動推定）を、ユーザーの実際のパターンで改善する:

- **データソース**: 過去14日間の `meal_time_samples_by_type` から中央値を計算
- **利用**: `/state/home` の `meal_context.typical_*_time` で iOS 側の初期選択を動的に設定
- **フォールバック**: サンプル数 < 3 の場合は static clock-based 推定を使用
  - breakfast: 07:00-10:00 → lunch: 11:00-14:00 → dinner: 17:00-21:00
- **更新頻度**: `/state/home` リクエスト時に最新の signals rollup から自動反映

### 6.3 外食・コンビニ対応（山田さんパターン）
- ユーザーが「eating out tonight」と伝えた場合、AIがレストランの種類を質問
- 「McDonald's」→ 「Here are some balanced options: grilled chicken wrap, side salad...」
- 「convenience store」→ 「Try: onigiri + grilled chicken + salad combo」
- yamada_rawの「コンビニの写真でお送りします！」パターンを再現

### 6.3.1 Contextual Food Search

テキスト検索の結果をユーザーの食事パターンでパーソナライズする:

- **リランキング**: `meal_context.most_common_foods` に一致する検索結果のスコアを 1.5x にブースト
- **API**: `/nutrition/search` に `boost_foods` クエリパラメータ追加（カンマ区切り）
  - 例: `GET /nutrition/search?q=chi&user_id=test-user-001&boost_foods=chicken,rice`
- **ロジック**: 検索結果の food name に boost_foods のいずれかが部分一致する場合、ソート順位を上げる
- **フォールバック**: `boost_foods` 未指定時は従来の検索順序を維持

### 6.4 ログ KPI
- log_time_to_complete_p95 <= 30s
- photo_recognition_accuracy >= 0.8
- daily_log_frequency >= 2.0
- log_feedback_satisfaction >= 4.0/5.0

---

## 7) Habit Design（習慣化 ToDO）

### 7.1 設計原則
- **1-2個に絞る**: 同時に3個以上のhabitを提示しない（decision fatigue防止）
- **共同設計**: AIが提案し、ユーザーが合意する（一方的な割り当てではない）
- **Implementation Intention**: 「いつ・どこで・何を」を具体化する
- **最小実行可能行動（MVA）**: 「できなかった」にならない最小単位で設計
- **完了の即時フィードバック**: チェック時にhaptic + micro-animation
- **ストリーク保護**: 1日サボっても完全リセットしない

### 7.2 Habit Lifecycle

```
[提案] → [合意] → [実行] → [完了FB] → [定着判定] → [卒業/次のhabit]
```

#### Phase 1: 提案（AIから or ユーザーから）
```
Coach: "I have a suggestion for your first habit.
        How about logging all your meals for the next 3 days?

        When: after each meal
        What: take a photo and send it here
        Why: it helps us both understand your patterns

        [Sounds good!] [Suggest something else]"
```

#### Phase 2: 実行期間中
- Home画面のToday's Habit Cardに表示
- 通知（設定されたタイミングで）: 「Lunchtime! Ready to log? 📸」
- 完了時: チェックマークアニメーション + "Nice! 2/3 today ✓"

#### Phase 3: 定着判定
- 7日間で80%以上実行 → 「定着」と判定
- Coach: "This is becoming second nature for you!
          Ready for the next step, or want to keep this going?"

#### Phase 4: 卒業 → 次のHabit
- 定着したhabitは「Completed Habits」セクションに移動（削除しない）
- 次のhabitを提案（前のhabitを基盤にした段階的発展）:
  - Level 1: 「Log all meals」
  - Level 2: 「Include a vegetable in every meal」
  - Level 3: 「Eat dinner before 9pm, 5 days a week」

### 7.3 Habit表示のUI

**Active Habit（1-2個）**: Home画面のToday's Habit Cardに表示

**Completed Habits**: Journey画面にタイムラインで表示
```
🏅 Week 1: "Log all meals" — Mastered!
🏅 Week 3: "Add vegetables" — Mastered!
📋 Current: "Eat dinner before 9pm"
```

### 7.4 Compassionate Streak Design（思いやりストリーク）

Duolingo研究: ストリーク保護機構で離脱率を21%削減。ストリーク完全リセットは離脱の主因。

**Guilt-Free ストリーク原則:**
- ストリークが途切れても「リセット」しない
- 代わりに: 「7 out of the last 8 days — that's 87.5%!」
- 「Perfect streak」ではなく「Consistency rate」で表現

**Emergency Skip Days（緊急スキップ日）:**
- 週7日の目標に**2日のスキップ枠**を自動付与（ユーザーが有効化不要）
- スキップした日も「計画的な休息」として扱う
- 「Rest is part of the process, not a failure.」
- 根拠: 7日間目標+2スキップの参加者は、5日/7日通常目標よりも動機づけが高い

**Grace Period（猶予期間）:**
- ストリーク断絶前に**24時間の自動保護期間**
- 保護期間内にアプリを開けば「Did you eat? Just tap to log one thing.」の最小アクションで回復
- ストリーク断絶後も「Earn-Back Micro-Task」: 小さなタスク1つで以前の進捗を回復可能

**Recovery Card テンプレート:**
- 「Missing a day doesn't erase your progress. Your body remembers every good meal.」
- 「You've been consistent 87% of the time. That's impressive.」
- 「A new chapter starts whenever you're ready.」（Narrative Identity framing）

### 7.5 Habit KPI
- habit_adoption_rate >= 0.6（提案に合意する率）
- habit_completion_rate_7d >= 0.7
- habit_graduation_rate >= 0.5
- habit_streak_max_avg >= 5.0

---

## 8) Journey Screen（タイムライン・物語・進捗）

### 8.1 設計原則
- **個人の成長物語として表示**: 数字の羅列ではなく、ストーリーとして
- **3つの時間軸**: 今日 / 今週 / 全期間
- **Setbackも物語に含める**: 「挫折→回復」は最も感動的なアーク
- **スキル成長の可視化**: 体重だけでなく「何ができるようになったか」

### 8.2 画面構成

**タブ切替**: Today / This Week / My Story

#### Today Tab
```
┌─────────────────────────────┐
│ 📊 Today's Snapshot          │
│                              │
│ Meals: ●●○ (2/3 logged)     │
│ Habit: ☐ Eat dinner early   │
│ Coach note: "Great protein   │
│  choices today!"             │
│                              │
│ Calories: 1,450 / 1,800     │
│ ▓▓▓▓▓▓▓▓░░ 80%              │
└──────────────────────────────┘
```

#### This Week Tab
```
┌─────────────────────────────┐
│ 📈 Weekly Trends             │
│                              │
│ Mon ● Tue ● Wed ● Thu ○ Fri │
│ ✓    ✓    ✓    -    (today) │
│                              │
│ 🏆 Win: 3-day veggie streak │
│ 💡 Tip: Fish hasn't appeared │
│    this week — try it once?  │
│                              │
│ Weight trend: ↗ -0.5 lbs    │
└──────────────────────────────┘
```

#### My Story Tab
```
┌─────────────────────────────┐
│ 📖 Your Journey              │
│                              │
│ Week 4: "The Breakthrough"   │ ← AI生成のチャプター名
│ "You started planning your   │
│  dinners in advance — a sign │
│  of real mastery."           │
│                              │
│ 🏅 Milestones:               │
│ ✓ First week completed       │
│ ✓ Logged 50 meals            │
│ ✓ 7-day streak               │
│ ○ 30-day consistency (Day 22)│
│                              │
│ [📊 Detailed stats]          │
└──────────────────────────────┘
```

### 8.3 Milestone Design

| マイルストーン | トリガー | お祝い方法 |
|-------------|---------|-----------|
| First Log | 初回ログ完了 | Coach message + subtle animation |
| 3-Day Streak | 3日連続ログ | "You made it past the hardest part!" |
| 7-Day Streak | 7日連続ログ | Celebration Card + confetti |
| First Habit Mastered | habit卒業 | 🏅 badge + story chapter |
| 25% Progress | outcome 25%達成 | Progress update + encouragement |
| 50% Progress | outcome 50%達成 | Major celebration + story summary |
| 30-Day Consistency | 30日中24日以上 | "You've built a real habit." |

### 8.4 Journey KPI
- timeline_view_rate >= 0.3（週1回以上Journeyを見る率）
- milestone_celebration_viewed_rate >= 0.8
- story_engagement_rate >= 0.4

---

## 9) Settings & Control（設定・制御）

### 9.1 設計原則
- **ユーザーが常に主導権を持つ**: AIの行動はすべてユーザーが制御可能
- **Memory Transparency**: AIが何を覚えているか確認・編集・削除できる
- **通知の完全制御**: 頻度・時間帯・内容を細かく調整可能
- **データポータビリティ**: エクスポート/削除のワンタップ導線

### 9.2 設定画面の構成

```
Profile
  ├── Basic Info (height, weight, age, activity)
  ├── Goals (current goal, target, pace)
  └── Dietary Preferences (allergies, restrictions)

AI Coach
  ├── Coach Memory (view/edit/delete what AI remembers)
  ├── Coaching Style (supportive / direct / minimal)
  ├── Narrative Mode (on / light / off)
  └── AI Disclosure (view full AI information)

Notifications
  ├── Frequency (1x / 2x / 3x per day)
  ├── Quiet Hours (e.g., 10pm - 8am)
  ├── Meal Reminders (on/off + times)
  └── Coach Check-ins (on/off)

Privacy & Data
  ├── Data Export
  ├── Voice Data (voice input / metadata control)
  ├── Delete Account
  └── Privacy Policy / AI Disclosure
```

### 9.2.1 Voice Data Controls（Privacy-by-default）
- 配置: `Settings > Privacy & Data > Voice Data`
- `Enable Voice Input`:
  - OFF時は `message_type: "voice"` をサーバー側で拒否（`403`）
  - ON時は既存のVoiceフローを許可
- `Store Voice Metadata`:
  - OFF時は `voice_meta`（provider/confidence/duration 等）を保存しない
  - ON時は Exposure `agent_meta` へ記録
- API契約:
  - `GET /account/voice-settings` → `{ voice_data_enabled, voice_meta_enabled }`
  - `PUT /account/voice-settings` → 上記2値を更新
- 初期値: `voice_data_enabled=true`, `voice_meta_enabled=true`。更新は即時反映。

### 9.3 Coach Memory（Memory Transparency）
```
┌─────────────────────────────┐
│ 🧠 What I Know About You    │
│                              │
│ Preferences:                 │
│  • You prefer grilled over   │
│    fried foods                │
│  • You often eat at Starbucks│
│  • Dinner is usually late    │
│                              │
│ Observations:                │
│  • Great at protein choices  │
│  • Vegetables improving      │
│  • Weekend meals need work   │
│                              │
│ [Edit] [Clear specific items]│
│ [Clear all memory]           │
└──────────────────────────────┘
```
- ユーザーは各項目を削除可能
- 「Clear all memory」は確認ダイアログ付き
- メモリの追加はユーザーからも可能: 「I'm vegetarian on weekdays」

---

## 10) App-External Experiences（アプリ外体験）

### 10.1 iOS Widget Design

**Small Widget（2x2）**:
```
┌─────────────┐
│ 🔥 Day 7     │
│ 2/3 meals    │
│ logged       │
└──────────────┘
```

**Medium Widget（4x2）**:
```
┌───────────────────────────┐
│ 🔥 Day 7  │ Today's Focus │
│ 2/3 meals  │ "Add greens  │
│ logged     │  to dinner"  │
└────────────────────────────┘
```

### 10.2 Push Notification Design

**原則**:
- 1日最大3通（デフォルト2通）
- 食事の30分前にタイミング（ユーザーの食事パターンから学習）
- 内容は常にパーソナライズ。汎用的な「Don't forget to log!」は禁止
- Quiet Hours 厳守

**通知コピー例**:
- Morning: "Good morning! Yesterday's dinner choice was spot-on. Keep it up today 🌟"
- Lunch: "Lunchtime! Last time you went for a wrap — another great choice today?"
- Recovery: "Hey, no worries about yesterday. Ready for a fresh start? 🤗"
- Milestone: "You just hit a 7-day streak! Open the app to celebrate 🎉"

### 10.3 Live Activity（リアルタイム体験 / iOS 17+）

**Daily Coaching Live Activity（朝開始→夕方終了）:**
- ロックスクリーン + Dynamic Island にリアルタイム表示
- 朝: "Good morning! 3 things today" + 進捗リング
- 昼: "2/3 done — keep going!" + 更新された進捗
- 夕: "All done! 🎉" or "1 left — you got this"
- Dynamic Island (compact): 進捗リング（0-100%）
- 最大8時間で自動終了

**Milestone Countdown Live Activity（マイルストーン接近時）:**
- 「2 more days for 7-day streak!」→ 達成時にセレブレーション
- マイルストーン達成後に自動終了

**バックエンドAPI:**
- `POST /live-activity/register` → `user_id + activity_type` で冪等upsert（token rotation時は同一registration更新）
- `PATCH /live-activity/update` → content_state の更新（ActivityKit push）
- 更新頻度: 5-15秒のウィンドウで最新データ反映

### 10.4 Apple Watch / Wearable（将来拡張）
- 食事リマインダーのhaptic通知
- 簡易ログ: 「Did you eat? [Yes/No]」
- ストリーク表示のComplication
- HealthKit連携: 歩数/心拍/睡眠データをtailoring variableとして活用

### 10.5 Push Notification Optimization（通知最適化 / RL対応）

**2-Model アーキテクチャ（将来拡張）:**
- **Model A: Intervention Selection（何を送るか）**: user_state + narrative_phase + outcome_lifecycle から最適な通知タイプを選択
- **Model B: Opportune Moment（いつ送るか）**: time_of_day + last_app_open + historical_response_times から最適タイミングを判定
- 初期は固定ルール（§B フィードバックループ）でベースライン。データ蓄積後にRL最適化

**Permission Priming（通知許可の段階的取得）:**
- 初回起動時に即座に求めない
- **Step 1**: Onboarding Step 7で価値説明付きカスタムUI表示
- **Step 2**: ユーザー同意 → iOSネイティブ許可ダイアログ
- **Step 3**: 拒否した場合 → 3日後、意味のある行動（初回habit完了等）の直後に再提案
- 根拠: 自らトリガーした場合のopt-in率は89%（アップフロント求めた場合は40-45%）

**Micro-Randomized Trial (MRT) 対応:**
- 各decision_pointで通知の送信/非送信を確率的にランダム化
- proximal outcome（3時間以内のアプリ復帰+アクション実行）で効果測定
- exposure_logに記録（audit対応）

---

## 10A) Accessibility & Inclusive Design（アクセシビリティ）

### 10A.1 WCAG 2.2 準拠要件（2026年コンプライアンス期限）

| 基準 | 要件 | 本アプリでの実装 |
|---|---|---|
| 2.5.7 Dragging Movements | ドラッグ操作に代替タップ操作 | カードの並び替えはドラッグ+タップ両対応 |
| 2.5.8 Target Size (Min) | 最小タッチターゲット 24x24 CSS px | 全操作要素は44x44pt以上（Apple HIG準拠） |
| 3.2.6 Consistent Help | ヘルプの配置を全画面統一 | Settings > Help を全画面から常にアクセス可能 |
| 3.3.7 Redundant Entry | 同じ情報の再入力を求めない | Onboarding情報は/stateから自動取得 |

### 10A.2 Reduced Motion 対応

- `UIAccessibility.isReduceMotionEnabled` 時の代替表現:
  - confetti → 色のグラデーション変化（fade）
  - スライドイン → クロスフェード
  - pulse → 静的ハイライト
  - skeleton shimmer → 静的な灰色プレースホルダー
- アニメーションが意味を持つ場合（ステータス変化等）は完全除去せずdissolve/highlight fadeに代替

### 10A.3 Dynamic Type 対応

- 全テキストが Dynamic Type に対応（xxxLarge まで）
- `xxxLarge` 設定時は1カードのテキスト量を50%削減
- /state にユーザーの `preferred_content_size` を保存し、LLMプロンプトの `max_length` に反映

### 10A.4 VoiceOver 対応

- /state の全テキストフィールドに `accessibility_label` を併記
- citations には `source_title` を必ず含める（URLだけでは不十分）
- Celebration Card のアニメーションに音声説明を付与

### 10A.5 Dark Mode

- 全画面がシステムの Dark Mode 設定に追従
- カラーパレット: 暖色系アクセント + ニュートラルベース
- 赤/オレンジは警告表示のみに限定（食品カラーコーディングに使用しない）
- High Contrast モード時のテキスト/背景比率 >= 7:1

---

## 10B) Anticipatory Design & Proactive AI（先回り設計）

### 10B.1 Proactive Suggestion Patterns

AIがユーザーの行動前に提案する3パターン:

**Pattern 1: Context-Aware Suggestion**
- 時間帯 + 曜日 + 過去の行動パターンから自動提案
- 例: 「It's almost lunchtime. Yesterday's salad wrap was a great choice — planning something similar?」
- トリガー: decision_point の time-based check

**Pattern 2: Anticipatory Insight**
- ユーザーが気づいていないパターンをAIが発見し提示（Unexpected Insight = Peak Moment候補）
- 例: 「I noticed something: you've been consistently choosing high-protein lunches for 2 weeks. That's a pattern worth celebrating!」
- トリガー: 7日間の行動データ分析

**Pattern 3: Preventive Nudge（予防的ナッジ）**
- 「Quitter's Day」相当のモチベーション低下期に先手を打つ
- 例: Week 2開始時に「Most people hit a plateau around now. The fact that you're still here says a lot. 💪」
- トリガー: narrative_phase transition + research-based timing

### 10B.2 Proactive AI の制約原則

| 原則 | 説明 |
|---|---|
| **Confidence-Gated** | システムの確信度が高い場合のみ先回り。低い場合はユーザーの質問を待つ |
| **Explain Always** | 先回り提案には必ず「なぜ」を1行添付 |
| **Undo/Dismiss** | 全てのproactiveアクションにdismiss/snooze/act の3アクション |
| **Progressive Proactivity** | 初期は控えめ → 反応を学習 → 徐々に先回り度を上げる |
| **Anti-Dependency Guard** | 過度な利用パターンを検知し「今日はアプリから離れて」と提案 |

---

## 10C) Trust Calibration Progression（信頼較正プログレッション）

### 10C.1 段階的信頼構築モデル

Over-trust（過信）もUnder-trust（不信）も問題。「適切な信頼（Appropriate Reliance）」を段階的に構築:

| Stage | 期間 | AI の自律性 | UI表現 |
|---|---|---|---|
| **探索期** | Day 1-7 | 最低。全て「提案→承認」形式 | 「Here are 3 options. Which one feels right?」 |
| **構築期** | Week 2-4 | 中。推奨+理由を提示 | 「I'd suggest X because [reason]. OK?」 |
| **確立期** | Month 2+ | 高。デフォルト行動+オプトアウト | 「I've set X as today's focus. [Change]」 |
| **成熟期** | Month 3+ | 最高。自動行動+報告 | 「I adjusted your plan based on yesterday. [See why]」 |

### 10C.2 信頼度インジケーター

- AI推奨に確信度を暗示的に表示（数値ではなく表現で）:
  - 高確信: 「Based on your 30 days of data, I'm pretty sure...」
  - 中確信: 「I think this might work for you...」
  - 低確信: 「I'm not sure, but one option could be...」
- `agent_meta` に `confidence_level: high|medium|low` を含める

---

## 10D) Evidence & Source Transparency Design（エビデンス透明性設計）

### 10D.1 設計目的

ヘルスアプリにおけるAIの提案は「なぜこの提案をしているのか」の根拠が見える必要がある。しかし、エビデンスの過度な表示はUXを損なう。本セクションでは**信頼構築とUX品質の両立**を詳細に設計する。

### 10D.2 エビデンス表示の3層設計（詳細実装）

§1.7で定義した3層のUI実装詳細:

#### Layer 1: Subtle Authority Hint（日常体験に溶け込む）

**表示箇所と条件**:
| 表示箇所 | 条件 | 表示方法 |
|---|---|---|
| Coach Feedback Card の tip部分 | 科学的根拠がある提案のとき | メッセージ末尾に `Based on [source]` を薄いグレー小文字 |
| Chat メッセージの Science-Backed 発話 | §5.2 パターンAのScience部分 | メッセージバブル下部に小さなソースタグ |
| Today's Habit Card の "Why" 部分 | habit提案の根拠説明 | Implementation Intentionの下に1行 |
| Onboarding Step 3 のタイムライン | 目標ペースの根拠 | タイムライン下部に小さなタグ |

**デザイン仕様**:
- フォント: System caption2 / Dynamic Type対応
- カラー: `secondaryLabel` (iOS)。Dark Modeでは `tertiaryLabel`
- タップ可能領域: 44x44pt以上（アクセシビリティ準拠）
- タップ時: inline accordion で Layer 2 展開。`UIImpactFeedbackGenerator.light`
- **出現頻度ガード**: 1セッション内で Authority Hint が表示されるのは最大3回まで。過剰表示は「売り込み」感を生む

#### Layer 2: Evidence Card（関心を持ったユーザーへ）

**展開トリガー**: Layer 1 のタップ / Coach Feedback の "Why this?" タップ

**カードレイアウト**:
```
┌─────────────────────────────┐
│ 📖 The science behind this   │
│                              │
│ 🏛 [Institution Logo/Icon]   │
│   [Institution Name]         │
│                              │
│ "[Claim summary in plain     │  ← LLMが咀嚼した平易な表現
│   language, 1-2 sentences]"  │
│                              │
│ Evidence strength: ●●●○      │  ← Strong/Moderate/Emerging
│                              │
│ [See full source ↗] [Close] │
└──────────────────────────────┘
```

**Evidence Strength インジケーター**:
| レベル | 表示 | 意味 | ソースタイプ |
|---|---|---|---|
| Strong | ●●●● | 確立されたエビデンス | メタ分析、大規模RCT、主要機関の公式ガイドライン |
| Moderate | ●●●○ | 信頼性の高いエビデンス | コホート研究、専門家コンセンサス、系統的レビュー |
| Emerging | ●●○○ | 有望だが確立途上のエビデンス | 予備研究、新しい知見、小規模スタディ |

- Evidence Strengthは数値スコアではなく視覚インジケーター（ドット）で表現。数値は「偽の精密性」を暗示するため
- `emerging` レベルのソースにはテキスト追加: "This is emerging research — more studies are needed."

**バックエンドデータフロー**:
1. LLMが提案生成時に `authoritative_sources.jsonl` からコンテキスト適合ソースを検索
2. マッチしたソースの `source_id` と `claim_summary` を `agent_meta.evidence` に記録
3. フロントエンドは `agent_meta.evidence` を参照して Evidence Card を表示

#### Layer 3: Science Library（能動的な深掘り用）

**アクセス経路**: Journey > "Science" タブ / Settings > "About Our Science" / Evidence Card の "See full source ↗"

**画面構成**:
```
┌─────────────────────────────┐
│ 🔬 The Science We Use        │
│                              │
│ This app's advice is based   │
│ on peer-reviewed research    │
│ from trusted institutions.   │
│                              │
│ ┌── Categories ──────────┐   │
│ │ 🥗 Nutrition Science    │   │
│ │ 🧠 Behavioral Science  │   │
│ │ 🏃 Exercise Science     │   │
│ │ 😴 Sleep & Recovery     │   │
│ └─────────────────────────┘  │
│                              │
│ Tap a category to see our    │
│ sources and how they inform  │
│ your coaching.               │
└──────────────────────────────┘
```

**カテゴリ展開時**:
```
┌─────────────────────────────┐
│ 🥗 Nutrition Science (12)    │
│                              │
│ 🏛 Harvard Nutrition Source  │
│   "Whole grains, fiber, and  │
│   satiety research"          │
│   Strength: ●●●●             │
│   [View source ↗]            │
│                              │
│ 🏛 USDA FoodData Central    │
│   "Nutrient composition data │
│   for 300,000+ foods"        │
│   Strength: ●●●●             │
│   [View source ↗]            │
│                              │
│ 🏛 WHO Dietary Guidelines   │
│   "Global dietary intake     │
│   recommendations"           │
│   Strength: ●●●●             │
│   [View source ↗]            │
│                              │
│ ... more sources             │
└──────────────────────────────┘
```

### 10D.3 エビデンスの適用ルール

| ルール | 説明 |
|---|---|
| **選択的表示** | 全メッセージにエビデンスを付けない。科学的根拠がある提案のみ。一般的な観察（「dinner was late」）にはHintを付けない |
| **コンテキスト適合** | 食事ログへのフィードバック → Nutrition Science、習慣提案 → Behavioral Science、運動提案 → Exercise Science |
| **鮮度保証** | `last_verified_at` が6ヶ月以上前のソースは自動的に `needs_review` フラグ。`deprecated` ソースはLLMプロンプトから除外 |
| **LLM幻覚防止** | LLMが存在しないソースを捏造することを防ぐため、LLMプロンプトには「提供されたソースリスト内からのみ引用せよ」と明示。`source_id` を返却させ、`authoritative_sources.jsonl` と照合 |
| **Explain-Why連携** | v2.6の Explain/Audit 機構と統合。`agent_meta.evidence` に `source_ids[]` を記録し、exposure logでトレーサビリティを保証 |

### 10D.4 エビデンス表示のKPI

| KPI | 閾値 | 計測方法 |
|---|---|---|
| evidence_hint_exposure_rate | >= 0.3 | 科学的提案のうちHintが表示された割合 |
| evidence_card_open_rate | >= 0.1 | Hintタップ→Evidence Card展開の割合 |
| evidence_source_accuracy | >= 0.95 | LLMが引用したsource_idが`authoritative_sources.jsonl`に実在する割合 |
| science_library_visit_rate | >= 0.05 | 月1回以上Science Libraryを閲覧するユーザー割合 |
| evidence_freshness_rate | >= 0.9 | `last_verified_at` が6ヶ月以内のソースの割合 |
| evidence_hallucination_rate | <= 0.02 | LLMが存在しないソースを引用した割合 |

---

## 11) API/データ構造（バックエンド要件 / v2.6継承+拡張）

### 11.1 /state 必須フィールド（v3.0追加分）

v2.6の全フィールドを継承した上で、以下を追加:

```json
{
  "coaching_maturity_phase": "onboarding|growth|plateau|recovery",
  "today_focus_card": {
    "card_type": "coach_feedback|habit|celebration|recovery|disclosure|outcome_setup|narrative|suggestion",
    "priority": 0,
    "content": { ... },
    "actions": [{"label": "...", "event_type": "..."}]
  },
  "active_habits": [
    {
      "habit_id": "...",
      "description": "...",
      "implementation_intention": {"when": "...", "what": "...", "where": "..."},
      "progress": {"completed_today": false, "streak_days": 5, "consistency_rate_7d": 0.85},
      "lifecycle_status": "active|graduated|paused"
    }
  ],
  "coach_memory_summary": {
    "preferences_count": 5,
    "observations_count": 8,
    "last_updated_at": "..."
  },
  "greeting": {
    "text": "...",
    "time_context": "morning|afternoon|evening",
    "special_context": null | "recovery" | "milestone"
  },
  "widget_state": {
    "small": {"streak_days": 7, "meals_logged": 2, "meals_target": 3},
    "medium": {"streak_days": 7, "meals_logged": 2, "meals_target": 3, "today_focus_text": "..."}
  },
  "display_hints": {
    "celebration_tier": "none|subtle_nod|warm|grand",
    "haptic_hint": {"type": "success|warning|celebration|selection|none", "intensity": "light|medium|heavy"},
    "card_display_mode": "inline|bottom_sheet|bottom_sheet_modal|full_screen"
  },
  "bookend": {
    "type": "morning_outlook|evening_review|none",
    "highlight_text": "...",
    "tomorrow_tip": "..."
  },
  "trust_stage": "exploring|building|established|mature",
  "identity_reinforcement": {
    "enabled": true,
    "current_identity": "someone who makes thoughtful food choices",
    "phase": "growth"
  },
  "proactive_suggestion": {
    "type": "context_aware|anticipatory_insight|preventive_nudge|none",
    "confidence_level": "high|medium|low",
    "explanation": "..."
  },
  "evidence": {
    "source_ids": ["SRC-001"],
    "primary_source": {
      "source_id": "SRC-001",
      "institution_short": "Harvard",
      "claim_summary": "Dietary fiber increases satiety and reduces calorie intake",
      "evidence_level": "strong",
      "source_url": "https://..."
    },
    "evidence_hint_id": "evh_0123abcd4567ef89",
    "hint_text": "Based on Harvard nutrition research",
    "display_layer": "hint|card|none"
  },
  "meal_context": {
    "typical_breakfast_time": "07:30",
    "typical_lunch_time": "12:15",
    "typical_dinner_time": "19:00",
    "last_meal_time": "12:15",
    "most_common_foods": ["chicken", "rice", "salad"],
    "most_common_places": ["home", "office"],
    "meal_type_counts_7d": {"breakfast": 5, "lunch": 7, "dinner": 6, "snack": 3},
    "logging_streak_7d": 5,
    "breakfast_skips_7d": 2
  }
}
```

### 11.2 /events 追加イベント

v2.6の全イベントを継承した上で、以下を追加:

```
onboarding_step_completed (step_number, step_name, duration_ms)
onboarding_completed (total_duration_ms)
habit_proposed (habit_id, description)
habit_accepted (habit_id)
habit_rejected (habit_id, reason)
habit_completed_today (habit_id)
habit_skipped_today (habit_id)
habit_skip_day_used (habit_id, skip_days_remaining)
habit_graduated (habit_id, days_to_graduate)
chat_message_sent (message_length, message_type)
chat_message_received (message_length, response_time_ms)
coach_memory_viewed
coach_memory_item_deleted (item_id)
coach_memory_item_added (item_type)
celebration_viewed (milestone_type, celebration_tier: subtle_nod|warm|grand)
celebration_dismissed (milestone_type)
widget_tapped (widget_size)
live_activity_registered (activity_type)
live_activity_tapped
notification_tapped (notification_type, time_to_tap_ms)
notification_dismissed (notification_type)
notification_permission_granted
notification_permission_denied
notification_permission_reprompted (trigger_context)
meal_log_started (input_method: photo|text|voice)
meal_log_completed (input_method, duration_ms)
meal_log_abandoned (input_method, step)
proactive_suggestion_shown (suggestion_type, confidence_level)
proactive_suggestion_acted (suggestion_type)
proactive_suggestion_dismissed (suggestion_type)
trust_stage_progressed (from_stage, to_stage)
identity_phrase_shown (identity_text)
bookend_shown (bookend_type: morning_outlook|evening_review)
streak_grace_period_activated
streak_earn_back_completed
evidence_hint_shown (evidence_hint_id, source_id, context)
evidence_hint_tapped (evidence_hint_id, source_id)
evidence_card_viewed (evidence_hint_id, source_id, duration_ms)
evidence_card_learn_more_tapped (evidence_hint_id, source_id, source_url)
evidence_card_dismissed (evidence_hint_id, source_id)
science_library_opened (entry_point: journey|settings|evidence_card)
science_library_category_viewed (category)
science_library_source_viewed (source_id)
```

注: `evidence_hint_id` は `/state` の `evidence.evidence_hint_id` をそのまま用いる（Hint表示→タップ→Card閲覧の因果計測に必須）。

### 11.3 /exposures 追加フィールド

v2.6の全フィールドを継承した上で、以下を追加:

```
coaching_maturity_phase
today_focus_card_type
active_habit_ids
greeting_context
response_split_count (メッセージ分割数)
praise_content (具体的に何を褒めたか)
evidence_source_ids (引用したソースID配列)
evidence_display_layer (hint|card|none)
evidence_level (strong|moderate|emerging|none)
```

---

## 12) KPI設計（v3.0 / v2.6継承+新設）

### 12.1 v2.6から継承するKPI（変更なし）
- Personalization KPI (§6.1)
- Narrative KPI (§6.2)
- Transparency KPI (§6.3)
- Outcome KPI (§6.4)
- Anti-Repetition KPI (§6.5)
- Autonomy KPI (§6.6)
- Notification KPI (§6.7)
- Accessibility KPI (§6.8)
- Latency KPI (§6.9)

### 12.2 v3.0 新設KPI

#### Onboarding KPI
- onboarding_completion_rate >= 0.7
- time_to_first_coaching <= 300s
- first_day_return_rate >= 0.5
- notification_opt_in_rate >= 0.6

#### Retention KPI（最重要）
- day_1_retention >= 0.6
- day_7_retention >= 0.3
- day_30_retention >= 0.15（業界平均3%の5倍を目標）
- weekly_active_rate >= 0.4

#### Chat KPI
- chat_response_time_p95 <= 2000ms
- message_length_avg <= 150chars
- question_per_turn <= 1.0
- user_reply_rate >= 0.4
- praise_first_rate >= 0.95（95%以上のログ後FBがPraise Firstで始まる）

#### Habit KPI
- habit_adoption_rate >= 0.6
- habit_completion_rate_7d >= 0.7
- habit_graduation_rate >= 0.5
- active_habits_count_avg 1.0-2.0

#### Emotional Peak KPI
- celebration_trigger_rate >= 0.9（マイルストーン達成時に表示される率）
- celebration_engagement_rate >= 0.6（お祝いカードとの interaction率）
- recovery_card_guilt_free_rate >= 0.95（回復カードにジャッジ表現がない率）
- wow_moment_frequency >= 1/week（週1回以上の感動的瞬間）

#### Meal Logging KPI
- log_time_p95 <= 30s
- daily_log_count_avg >= 2.0
- photo_recognition_accuracy >= 0.8

#### Proactive AI KPI
- proactive_suggestion_relevance_rate >= 0.7（ユーザーがdismissしない率）
- proactive_suggestion_action_rate >= 0.3（提案に基づいて行動する率）
- anti_dependency_trigger_rate <= 0.05（過度利用検知頻度）

#### Trust Calibration KPI
- trust_stage_progression_rate >= 0.5（30日以内に exploring → building に進む率）
- confidence_calibration_accuracy >= 0.7（AI確信度と実際の正確性の一致率）

#### Accessibility KPI
- voiceover_task_completion_rate >= 0.9（VoiceOverでの主要タスク完了率）
- reduced_motion_degradation_rate <= 0.05（Reduced Motion時の体験劣化率）
- dynamic_type_overflow_rate <= 0.02（Dynamic Type時のレイアウト崩れ率）

#### Evidence Credibility KPI
- evidence_hint_exposure_rate >= 0.3（科学的提案のうちHintが表示された割合）
- evidence_card_open_rate >= 0.1（Hintタップ→Evidence Card展開の割合）
- evidence_source_accuracy >= 0.95（LLM引用source_idの実在率）
- science_library_visit_rate >= 0.05（月1回以上Science Library閲覧率）
- evidence_freshness_rate >= 0.9（last_verified_atが6ヶ月以内のソース割合）
- evidence_hallucination_rate <= 0.02（LLMが存在しないソースを引用した割合）

#### App-External KPI
- widget_daily_view_rate >= 0.3（Widgetを毎日見る率）
- live_activity_engagement_rate >= 0.4
- notification_opt_in_rate >= 0.55（Permission Priming込み）
- notification_open_rate_7d >= 0.3

---

## 13) コンテンツ生成ルール（v2.6継承+強化）

### 13.1 v2.6から継承するルール
- ACKポリシー（ACK率0.8）
- 1ターン1問
- Outcome Setup優先
- Narrative Recovery必須
- Personalization必須
- 透明性の必須性
- 反復抑制
- Action Guardrails

### 13.2 v3.0で強化するルール

#### Praise First ルール（新設）
- ログ後のフィードバックは**必ず**具体的な称賛で始める
- 「Great job!」のような汎用称賛は禁止。食材名/行動/タイミング等の具体的観察に基づく
- 称賛がない場合は生成エラーとしてリトライ
- KPI: praise_first_rate >= 0.95

#### Guilt-Free ルール（新設）
- setback / 離脱 / 目標未達成時にジャッジ表現を使用しない
- 禁止語: "failed", "wrong", "bad", "shouldn't have", "you need to"
- 代替: "That's normal", "It happens", "No worries", "When you're ready"
- KPI: guilt_free_violation_rate <= 0.01

#### Specific Alternative ルール（新設）
- 提案には必ず具体的なメニュー名/食材名/量を含める
- 「eat healthier」→ 「try adding a handful of spinach to your lunch」
- 「reduce fat」→ 「swap the fried chicken for grilled — same protein, less oil」
- KPI: specific_suggestion_rate >= 0.9

#### Message Length ルール（新設）
- 1メッセージあたり150文字以内
- 150文字を超える場合は分割送信
- 分割間にタイピングインジケータを表示（0.8秒）

---

## 14) Setback Recovery Design（回復体験設計）

### 14.1 setback検知条件
- 2日以上ログなし
- 3日連続でカロリー大幅超過（>150%）
- ユーザーからのネガティブ表明（「I give up」「this isn't working」等）
- 体重の急増（1週間で+2kg以上）

### 14.2 Recovery Flow

**Stage 1: 気づき（検知直後）**
- Notification: 「Hey, just checking in. No pressure at all. 🤗」（1通のみ。催促しない）

**Stage 2: 復帰時（アプリを開いた時）**
- Recovery Card をHome画面最上位に表示
- ストリークは「リセット」せず「休憩」と表示
- 「Your 12-day streak is paused. Pick up where you left off anytime.」

**Stage 3: 最初のアクション**
- ハードルを極限まで下げる
- 「Just log one thing today. That's it. 🍎」
- 完了時: 「You're back! That took courage. 💪」（大げさすぎない程度に承認）

**Stage 4: 正常化**
- 2-3日連続でログしたら通常モードに復帰
- Coach: 「Looks like you're finding your rhythm again. Welcome back to the journey. 🌟」

### 14.3 Recovery KPI
- recovery_return_rate >= 0.4（setback後7日以内に復帰する率）
- recovery_first_action_rate >= 0.6（復帰時に最初のアクションを完了する率）
- recovery_sustained_rate >= 0.3（復帰後7日間継続する率）

---

## 15) 研究エビデンス → 設計要件 → KPI 対応表（v3.0統合版）

v2.6の全エントリを継承した上で、以下を追加:

| Research Evidence | Key Finding | Design Requirement | KPI | Implementation |
|---|---|---|---|---|
| Health app retention 2026 | Day 30 retention = 3%. Onboarding quality が最重要 | 5分以内の初回体験設計 | onboarding_completion >= 0.7, day_30_retention >= 0.15 | Onboarding Flow §3 |
| Yamada coaching analysis | 「褒められる喜びを忘れていた」→ 感動 | Praise Firstの完全実施 | praise_first_rate >= 0.95 | Coach Feedback Card §4.4 |
| Agentic UX Mixed-Initiative 2026 | 人間とAIの主導権が文脈で切替わる設計 | Chat Experience + Today's Focus Card | user_initiative_rate 0.3-0.7 | Chat §5, Home §4 |
| Trust Calibration research | Over-trust/Under-trust両方を防ぐ | Memory Transparency + Coach Memory UI | coach_memory_view_rate >= 0.1 | Settings §9.3 |
| Micro-interaction research 2026 | Celebration animation → 90%ポジティブ認識 | Confetti + Haptic on milestone | celebration_engagement >= 0.6 | Celebration Card §4.4 |
| Implementation Intention research | 「いつ・どこで・何を」が最も効果的 | Habit に Implementation Intention形式を必須 | habit_completion_rate >= 0.7 | Habit Design §7 |
| Streak repair research | ストリーク完全リセットは離脱を促進 | Guilt-Free Streak（リセットしない） | streak_recovery_rate >= 0.5 | §7.4 |
| Progressive Disclosure 2026 | 一画面の情報は3つまで | Home画面3層構造 | home_cognitive_load <= 3 | Home §4.2 |
| Conversation Design 2026 | 1発話150文字以内、分割送信 | Message Length Rule | message_length_avg <= 150 | Chat §5.4 |
| EU AI Act Art.50 (Aug 2026) | AI開示が法的義務化 | Onboarding でAI開示必須 + Settings確認可 | ai_disclosure_rate = 1.0 | Onboarding §3.2 Step 4 |
| Identity-Based Habits (BCT 2026) | アイデンティティに結びついた行動は持続率飛躍的向上 | Identity framing in LLM prompts + celebration | identity_phrase_exposure >= 1/week | §1.3, §7, §4.4 |
| Peak-End Rule (Kahneman) | ピークとエンドで体験全体を判断 | Morning/Evening Bookends + Grand Celebration | bookend_engagement >= 0.4, wow_moment >= 1/week | §4.3, §1.4 |
| Emergency Skip Days (habit research) | スキップ枠付き目標は動機づけ向上 | 週2日の自動スキップ枠 | skip_day_usage_rate 0.1-0.3 | §7.4 |
| Duolingo Streak Freeze | Grace Periodで離脱率21%削減 | 24h自動保護 + Earn-Back | streak_recovery_rate >= 0.5 | §7.4 |
| Proactive AI patterns 2026 | Ambient Intelligence + Anticipatory Design | Context-aware / Anticipatory / Preventive nudge | suggestion_relevance >= 0.7 | §10B |
| Trust Calibration (PMC 2026) | Appropriate Reliance = over/under trust防止 | 段階的信頼構築 + 確信度インジケーター | trust_progression >= 0.5 | §10C |
| Dark Patterns in Health Apps | 平均8.8個のダークパターン/アプリ | 明示的禁止リスト | dark_pattern_violation = 0 | §1.5 |
| WCAG 2.2 (2026 deadline) | ヘルスアプリのアクセシビリティ義務化 | Reduced Motion/Dynamic Type/VoiceOver全対応 | a11y_task_completion >= 0.9 | §10A |
| Live Activity (iOS 17+) | ロックスクリーンでリアルタイム体験 | Daily Coaching + Milestone Countdown LA | la_engagement >= 0.4 | §10.3 |
| WHOOP Daily Outlook/Review | 朝夕のBookend型AIで1日を構造化 | Morning Outlook + Evening Review | bookend_shown_rate >= 0.5 | §4.3 |
| Parasocial AI Relationship | AI高品質リスニングでrelatedness充足 | Coach Memory + Callback + Personality一貫性 | working_alliance_score >= 4.0 | §5, §9.3 |
| Compassion Illusion (2025) | AI依存がself-soothing能力を弱体化 | Anti-Dependency Guard | anti_dependency_trigger <= 0.05 | §10B.2 |
| Oura "One Big Thing" principle | 情報過多を排し最重要1つに集中 | Today's Focus Card (動的1枚) | home_cognitive_load <= 3 | §4.4 |
| Noom Future Me | 将来の自分可視化で行動変容ナッジ | Journey画面のFuture Projection | future_self_view_rate >= 0.2 | §8 (将来拡張) |
| Permission Priming research | 自らトリガーしたopt-inは89%（vs 40-45%） | 意味あるアクション後に通知許可を求める | notification_opt_in >= 0.55 | §10.5 |
| Variable Reward Scheduling | 小さく変動する報酬が最も効果的 | フレーズ/メッセージのバリエーション + surprise moment | anti_repetition_score >= 0.85 | §13 |
| BitePal authority citation analysis | Harvard引用+具体的数値=信頼+コンバージョンの2重効果 | エビデンス3層Progressive Disclosure | evidence_hint_exposure >= 0.3, evidence_card_open >= 0.1 | §1.7, §10D |
| Visual Design & Credibility (HCI research) | ビジュアル品質が信頼性判断に直接影響。ロゴは権威シグナル | クリーンなタイポグラフィ + 機関ロゴ/名称の適切な表示 | evidence_source_accuracy >= 0.95 | §10D.2 Layer 2 |
| ShapeofAI Citation Patterns | AI UXの4つの引用パターン: inline highlight/direct quote/multi-source/lightweight link | "Why this?" + Evidence Card + Science Library の統合設計 | evidence_hallucination_rate <= 0.02 | §10D.2 |
| Health Information Trust (PMC 2026) | 医療専門家/機関への信頼がヘルスアプリ利用意向を予測 | 権威的ソース管理 + ソース鮮度保証 + LLM幻覚防止 | evidence_freshness >= 0.9 | §1.7.4, §10D.3 |
| BitePal Gamification (raccoon mascot) | 仮想ペット+BiteCoin報酬+non-judgmental tracking=50k DL/月 | 参考分析済み。マスコットは将来拡張候補。non-judgmental原則は§1.5で対応済み | - | §E Competitor |
| Lifesum Evidence-Based Design (Nature SR) | 査読論文で介入設計を科学的に検証するアプローチ | PDCA+KPI+研究エビデンス表の統合運用 | - | §15, §D |

---

## A) 付録: Spine定義（v2.6継承 / 実現手段として位置づけ）

v2.6で定義された10 Spineはバックエンドの「実現手段」として維持する:

1. Personalization Spine → Home Greeting / Coach Memory / Chat Personalization として体現
2. Outcome Spine → Outcome Setup Card / Journey Progress として体現
3. Narrative Spine → My Story Tab / Chapter Generation として体現
4. Transparency Spine → AI Disclosure / Explain Lite / Coach Memory として体現
5. Autonomy Spine → Habit共同設計 / Today's Focus "Skip" / Settings Control として体現
6. Anti-Repetition Spine → phrase fingerprint / BCT rotation（バックエンド処理）
7. Notification Spine → Push Notification Design / Quiet Hours として体現
8. Gamification Spine → Milestone / Celebration Card / Streak として体現
9. Action Spine → Habit Confirm / Undo として体現
10. Latency & Performance Spine → Progressive Response / Skeleton State（バックエンド処理）

各Spineの技術的詳細はv2.6 §2.1-2.10を参照。

---

## B) 付録: フィードバックループ（v2.6継承）

v2.6 §2.7.1-2.7.3のフィードバックループ定義をそのまま継承:
- §2.7.1 Adaptive Notification Rules（suppression_rate >= 0.7 → tone="light"）
- §2.7.2 Explain Engagement（explain_open_count_7d == 0 → explain_boost）
- §2.7.3 Intervention Burden（intervention_dismiss_rate_7d >= 0.5 → reduce_intervention）

---

## C) 付録: データセット要件（v2.6継承+拡張）

v2.6 §7の全要件を継承した上で、以下を追加:

- `datasets/habit_templates.jsonl`: 段階的habit提案のテンプレート
  - 各テンプレートは `{ habit_id, level, description, implementation_intention, graduation_criteria, next_habit_id }` 形式
- `datasets/celebration_templates.jsonl`: マイルストーンお祝いメッセージのテンプレート
  - 各テンプレートは `{ milestone_type, message_template, animation_type, phase_context, celebration_tier }` 形式
- `datasets/recovery_templates.jsonl`: setback回復メッセージのテンプレート
  - 各テンプレートは `{ setback_type, stage, empathy_message, easy_win_suggestion, guilt_free_variants }` 形式（stage=1..4）
- `datasets/greeting_templates.jsonl`: 時間帯別挨拶テンプレート
  - 各テンプレートは `{ time_slot, context, greeting, phase_context }` 形式
- `datasets/identity_phrases.jsonl`: Identity-Based フレーズのテンプレート
  - 各テンプレートは `{ phase, identity_text, trigger_context, linked_milestone }` 形式
- `datasets/bookend_templates.jsonl`: Morning Outlook / Evening Review テンプレート
  - 各テンプレートは `{ bookend_type, template_key, template, phase_context }` 形式
- `datasets/proactive_suggestion_templates.jsonl`: 先回り提案テンプレート
  - 各テンプレートは `{ suggestion_type, template_key, template, min_confidence, phase_context }` 形式（phase_contextには trust_stage を含めてもよい）
- `datasets/dark_pattern_blocklist.jsonl`: 禁止表現・パターンのブロックリスト
  - 各エントリは `{ pattern_type, blocked_phrases[], alternative_phrases[], severity }` 形式
- `datasets/authoritative_sources.jsonl`: 権威的エビデンスソースのマスターデータ
  - 各エントリは `{ source_id, institution, institution_short, domain, category, claim_summary, claim_detail, evidence_level, source_url, last_verified_at, status, tags[], applicable_contexts[], display_priority }` 形式
  - ソース管理運用: 追加→validation→review→merge / 6ヶ月未検証→needs_review / 撤回→deprecated
- `datasets/evidence_display_templates.jsonl`: エビデンス表示テンプレート
  - 各エントリは `{ template_id, display_layer, context, hint_text_template, card_title_template, evidence_level_variants }` 形式（display_layer=1..3）

---

## D) 付録: PDCA運用（v2.6継承+拡張）

v2.6 §8の全PDCA運用を継承した上で、以下のシナリオを追加:

### D.1 Onboarding検証シナリオ
- `onboarding_complete`: 全7ステップを完了するフロー
- `onboarding_abandon_step3`: Step 3で離脱するフロー
- `onboarding_skip_notification`: 通知許可をスキップするフロー

### D.2 Chat体験検証シナリオ
- `chat_log_feedback`: ログ後のフィードバック対話
- `chat_proactive_checkin`: AIからのプロアクティブチェックイン
- `chat_user_question`: ユーザーからの質問への応答
- `chat_setback_conversation`: setback時の対話

### D.3 Habit検証シナリオ
- `habit_full_lifecycle`: 提案→合意→実行→卒業の完全フロー
- `habit_rejection`: ユーザーがhabit提案を拒否するフロー
- `habit_streak_break`: ストリーク中断→復帰のフロー

### D.4 Recovery検証シナリオ
- `recovery_3day_absence`: 3日間不在→復帰フロー
- `recovery_weight_spike`: 体重急増時の対応フロー
- `recovery_user_frustration`: ユーザーがフラストレーションを表明するフロー
- `recovery_grace_period`: ストリークGrace Period → Earn-Back のフロー
- `recovery_emergency_skip`: Emergency Skip Day使用のフロー

### D.5 Proactive AI検証シナリオ
- `proactive_context_aware`: 昼食前のContext-Aware Suggestion
- `proactive_anticipatory_insight`: 2週間のパターン発見 → Unexpected Insight
- `proactive_preventive_nudge`: Week 2開始時のQuitter's Day対策ナッジ
- `proactive_anti_dependency`: 過度利用検知 → アプリ休憩提案

### D.6 Trust Calibration検証シナリオ
- `trust_exploring_to_building`: Day 1-7のexploratory UI → Day 8でbuilding遷移
- `trust_confidence_levels`: 高/中/低確信度の提案それぞれの表現

### D.7 Accessibility検証シナリオ
- `a11y_voiceover_home`: VoiceOverでHome画面の全要素アクセス
- `a11y_reduced_motion_celebration`: Reduced Motion時のGrand Celebrationの代替表現
- `a11y_dynamic_type_xxxlarge`: xxxLargeフォント時のレイアウト確認

### D.8 App-External検証シナリオ
- `widget_daily_update`: Widget表示内容の日次更新
- `live_activity_daily_coaching`: 朝→昼→夕のLive Activity進捗更新
- `notification_permission_priming`: Onboarding→拒否→3日後再提案のフロー
- `bookend_morning_evening`: Morning Outlook + Evening Reviewの生成品質

### D.9 Evidence Credibility検証シナリオ
- `evidence_hint_in_feedback`: ログ後のCoach Feedbackにエビデンスhintが表示されるフロー
- `evidence_card_expansion`: Authority Hintタップ→Evidence Card展開→Learn More遷移のフロー
- `evidence_source_accuracy`: LLMが返したsource_idがauthoritative_sources.jsonlに実在するか検証
- `evidence_hallucination_check`: LLMが存在しないソースを捏造しないか検証
- `science_library_browse`: Science Library画面のカテゴリ閲覧→ソース詳細表示のフロー
- `evidence_freshness_audit`: needs_review/deprecatedソースがLLMプロンプトから除外されているか検証

---

## E) 付録: リサーチソース索引（v3.0）

本仕様で参照した2026年リサーチの主要ソース:

### Agentic UX / AI Agent Design
- Secrets of Agentic UX (UX Magazine 2025)
- UX Design for Agents (Microsoft Design)
- State of Design 2026: When Interfaces Become Agents
- Top 10 Agentic AI Design Patterns (AufaitUX)

### Behavioral Economics / Nudging
- Nudging In Digital Environments: A Review (ACR Journal)
- Decision by Design: Choice Architecture in Healthcare
- Present Bias and Health (PMC)

### SDT / Motivation
- Designing for Sustained Motivation: SDT in BCTs (Oxford Academic)
- SDT Applied to BCTs (Frontiers in Psychology 2025)
- Autonomy, Relatedness, Competence in UX (NN/g)

### Gamification / Habits
- Gamification of Behavior Change: Mathematical Principle (PMC 2024)
- Designing Streaks for Long-Term User Growth (Nuance Behavior)
- Designing with Compassion: Beyond Streaks and Checklists

### Trust / Transparency
- Trust in AI: Designing for Appropriate Reliance (PMC)
- Adaptive Trust Calibration for Human-AI Collaboration (PMC)
- EU AI Act Article 50 Transparency Obligations

### JITAI / Notification
- JITAIs in Mobile Health: Key Components (PMC)
- Walking With JITAIs Study Protocol (JMIR 2026)
- RL-based Notification Optimization (PMC)

### Emotional Design / Micro-interactions
- Peak-End Rule (Laws of UX)
- 5 Micro-Interaction Design Rules 2026 (DEV Community)
- Headspace Emotion-Driven UI/UX

### Narrative / Storytelling
- Storytelling for Health Promotion: Scoping Review (PMC 2026)
- Narrative Identity Reconstruction (Frontiers in Psychology)
- Digital Storytelling RCT (npj Digital Medicine 2026)

### Evidence Credibility & Trust
- BitePal Authority Citation Analysis (X thread, 2.3M+ impressions, Jan 2026)
  - "Authority + Specificity = Trust + Conversion"
  - Harvard引用 + 具体的数値 = 信頼構築 + 実現可能感の醸成
  - 月50k DL, MRR $350k — リテンションが収益の本質
- ShapeofAI Citation Patterns in AI UX (2026)
  - 4パターン: inline highlight, direct quotation, multi-source reference, lightweight link
- Visual Design & Credibility Judgments (HCI research)
  - ビジュアル品質が信頼性判断に直接影響
  - ロゴは権威シグナルとして機能
- Health Information Trust in Diet Apps (PMC 2026)
  - Performance expectancy, social influence, trust in healthcare professionals が利用意向を予測
- Lifesum Scientific Reports (Nature, 2023)
  - 査読論文で介入設計を科学的に検証するアプローチ
- NutriBase Data Management Architecture
  - データ起源/ソース表示とトレーサビリティの設計参考

### Companion Character / Mascot Design（将来拡張参考）
- Duolingo Mascot Design (Duo Owl)
  - 感情的進行（happy→sad→distress）、parasocial bonds、guilt-softened-with-humor
  - Rive アニメーション、3D toon shaders、mid-lesson animations
- BitePal Raccoon Mascot
  - HP bar仮想ペット、ゴミ箱から飛び出すキャラクター、achievement badges
  - Refaceが開発（Andreessen Horowitz出資のウクライナAI企業）
- Finch (Virtual Bird + CBT)
  - 仮想ペットの感情的投資 > guilt-based motivation
- Woebot (Friendly Robot) / Wysa (Penguin)
  - ヘルスAIにおけるキャラクター活用の先行事例

### Competitor Analysis
- Noom AI Products / Welli / Future Me
- WHOOP Coach (OpenAI GPT-4) / Daily Outlook
- Oura Ring App Redesign / "One Big Thing"
- Headspace Ebb (AI Companion + Voice Mode)
- Lark Health AI Coach (CBT-based)
- MyFitnessPal MealScan / Voice Log
- Flo Health AI Assistant / Daily Insights
- ChatGPT Health (Apple Health integration)
- **BitePal (AI Calorie Tracker)**
  - **成功要因**: Harvard引用→権威性+信頼、Raccoonマスコット→感情的投資、BiteCoin報酬→ゲーミフィケーション、37ステップ長尺Onboarding→深いパーソナライズ
  - **MRR $350k / 月50k DL / ARPU ~$7**: 権威性+具体的アウトカム+クリーンデザインの三位一体
  - **本アプリへの示唆**: ①エビデンス引用のProgressive Disclosure設計（§1.7）②non-judgmental tracking原則は§1.5で対応済み ③マスコット/キャラクターは将来拡張候補として記録
  - **注意点**: 37ステップOnboardingは本アプリの5分以内原則とは異なるアプローチ。深いパーソナライズの価値は認めるが、離脱リスクとのバランスが必要

### Accessibility
- WCAG 2.2 Mobile Applications (W3C)
- Apple Reduced Motion Evaluation Criteria
- iOS 26 Liquid Glass Design System

---

## §14 Gain/Loss Framing Guidelines

コーチングメッセージのフレーミングは、ユーザーのcoaching_phaseに応じて切り替える。

### 14.1 Phase別フレーミング戦略

| Phase | 推奨フレーム | 根拠 | 例 |
|-------|-------------|------|-----|
| Onboarding | **Gain-Frame** (100%) | 新規ユーザーは成長可能性を見たい（Tversky & Kahneman, Prospect Theory） | "You're building a foundation that compounds" |
| Growth | **Gain-Frame** (80%) + Loss-Aversion Nudge (20%) | 成長期はゲインで動機付けしつつ、習慣の価値をロス回避で補強 | "That 5-day streak? That's real momentum worth protecting" |
| Plateau | **Autonomy-Frame** (70%) + Gain-Frame (30%) | 停滞期はSDT autonomyを前面に。ゲインは控えめに | "You get to decide the pace. What feels right today?" |
| Recovery | **Gain-Frame only** (100%) | ロスフレームは絶対禁止。guilt_freeルールと併用 | "Every return is a chance to build something stronger" |

### 14.2 禁止フレーミングパターン
- Recovery期の Loss-Frame: 「失った」「逃した」「遅れている」は全て guilt_free ルールでブロック
- 比較フレーム: 「他のユーザーは...」は常時禁止（dark_pattern_blocklist.jsonl参照）
- 脅しフレーム: 「このままだと...」「放置すると...」は常時禁止

### 14.3 KPI
- `framing_compliance_rate >= 0.95`: Phase適切なフレーミング使用率
- `loss_frame_in_recovery_rate == 0.0`: Recovery期のロスフレーム完全排除

---

## §15 SDT Relatedness & Social Dimensions

SDT (Self-Determination Theory) の3要素のうち、Relatedness（関係性）の実装戦略。
本アプリのRelatednessは「AIコーチとのparasocial relationship」を主軸とし、ユーザー間のソーシャル機能は段階的に導入。

### 15.1 Parasocial Relatedness (Phase 1 — 現在)
- **Coach Memory**: 「What I Know About You」画面で記憶の可視化 → AIが自分を理解している実感
- **Continuity Signals**: 前回の会話を参照（「Last time you mentioned...」）
- **Companion Warmth**: Kando D5で測定。温かみのあるトーンの一貫性
- **Working Alliance Score**: >= 4.0/5.0（ユーザーアンケートベース、production-only KPI）

### 15.2 Anonymized Social Proof (Phase 2 — 将来)
- **集約統計の表示**: 「73% of users in your phase found this habit helpful」
- **匿名化条件**: N >= 50 の集約データのみ。個人特定不可能な形式
- **表示タイミング**: Habit提案時、Recovery Card、Celebration Card
- **UIコンポーネント**: Social Proof Badge（小さなテキスト + アイコン）

### 15.3 Opt-in Community (Phase 3 — 将来)
- **共有型マイルストーン**: 匿名化された達成共有（opt-in制）
- **ピアサポート**: 類似フェーズのユーザー間のメッセージ機能（厳格なモデレーション付き）
- **設計原則**: プライバシー最優先。デフォルトはオフ。Health dataは共有対象外

### 15.4 KPI
- `working_alliance_score >= 4.0`: AIとの関係性品質
- `coach_memory_view_rate >= 0.1`: Coach Memory画面の閲覧率
- `social_proof_engagement_rate >= 0.15`: Phase 2指標（将来）

---

## §16 Kando Dimensions → UI Mapping

Kando Judgeの6次元が、ユーザーの体験のどこに反映されるかの対応表。

### 16.1 Dimension → UI Element → KPI Mapping

| Kando Dimension | Weight | 主な反映UI | Primary KPI (metrics_registry ID) | Secondary KPIs |
|----------------|--------|-----------|----------------------------------|---------------|
| D1: Praise Authenticity (0.20) | 最高 | Coach Feedback Card の称賛ブロック | `kando_d1_praise_authenticity` (>= 3.5) | `praise_first_rate` (>= 0.95), `praise_block_rate` (>= 0.6), `praise_before_suggestion_rate` (>= 0.7) |
| D2: Guilt Freedom (0.15) | 高 | Recovery Card, Setback後の応答 | `kando_d2_guilt_freedom` (>= 4.0) | `guilt_free_rate` (>= 0.95), `guilt_free_violation_rate` (<= 0.05), `recovery_card_guilt_free_rate` (>= 0.95), `chapter_guilt_free_rate` (>= 0.95) |
| D3: Evidence Warmth (0.15) | 高 | Evidence Hints, Science Card | `kando_d3_evidence_warmth` (>= 3.0) | `evidence_hint_exposure_rate` (>= 0.30), `evidence_card_open_rate` (>= 0.15), `source_accuracy` (>= 0.95), `hallucination_rate` (<= 0.02) |
| D4: Contextual Specificity (0.20) | 最高 | Coach Feedback全体, Next Step提案 | `kando_d4_contextual_specificity` (>= 3.5) | `why_this_now_presence_rate` (>= 0.90), `personalization_relevance_rate` (>= 0.70), `identity_anchor_consistency` (>= 0.80), `chapter_specificity_score` (>= 0.70) |
| D5: Companion Warmth (0.10) | 中 | Greeting, Bookend, 会話トーン全体 | `kando_d5_companion_warmth` (>= 3.5) | `working_alliance_score` (>= 4.0), `relatedness_signal_rate` (>= 0.30), `support_touch_rate` (>= 0.60), `coach_memory_view_rate` (>= 0.1) |
| D6: Kando Synthesis (0.20) | 最高 | Celebration Card, WOW Moment | `kando_d6_kando_synthesis` (>= 3.5) | `wow_frequency` (>= 1.0), `celebration_trigger_rate` (>= 0.90), `narrative_continuity_score` (>= 0.70), `celebration_fatigue_rate` (<= 0.1) |

**Composite**: `kando_composite` >= 3.5（加重平均）

### 16.2 ユーザーへのKando可視化（将来）
- Kando内部スコアは**ユーザーに直接表示しない**
- 代わりに結果として現れる指標を表示:
  - Journey画面の「My Growth」セクション: 成長実感の可視化
  - Weekly Review: 「This week's highlights」として感動的瞬間を振り返り
  - Coach Memory: 「Moments I remember」として特別な瞬間を記録

### 16.3 Kando Dimension → 改善アクション → KPI → PDCA判定（因果チェーン）

各Kando次元の閾値未達時に実行すべき具体的改善フローを定義する。

| Dimension | 閾値未達時のシグナル | 改善アクション（UI/Content側） | 改善アクション（Backend側） | PDCA判定KPI | 成功条件 |
|-----------|-------------------|------------------------------|---------------------------|------------|---------|
| D1: Praise | `praise_first_rate` < 0.95 or `kando_d1` < 3.5 | Praise-firstブロック順序の強制化。具体的食品名・行動の引用率向上 | PostCheckガードにpraise-first違反を追加。phrase_bankにpraise表現を追加 | `praise_first_rate`, `kando_d1_praise_authenticity` | praise_first_rate >= 0.95 AND kando_d1 >= 3.5 を2週連続達成 |
| D2: Guilt | `guilt_free_violation_rate` > 0.05 or `kando_d2` < 4.0 | Recovery応答からshould/must/fail語彙を排除。代替表現の拡充 | PostCheckにguilt語彙検出追加。recovery_templateの表現見直し | `guilt_free_violation_rate`, `kando_d2_guilt_freedom` | guilt_free_violation_rate <= 0.03 AND kando_d2 >= 4.0 |
| D3: Evidence | `evidence_hint_exposure_rate` < 0.30 or `kando_d3` < 3.0 | Evidence Hintの表示頻度調整。Science Cardの視認性向上 | evidence_display_templatesの拡充。hint_budget設定の見直し | `evidence_hint_exposure_rate`, `evidence_card_open_rate`, `kando_d3_evidence_warmth` | hint_exposure >= 0.30 AND card_open >= 0.15 AND kando_d3 >= 3.0 |
| D4: Specificity | `why_this_now_presence_rate` < 0.90 or `kando_d4` < 3.5 | 「Why this, why now」の必須化。ユーザー食事履歴の具体的引用率向上 | Orchestratorプロンプトにwhy_this_now必須制約追加。tailoring_variablesの拡充 | `why_this_now_presence_rate`, `personalization_relevance_rate`, `kando_d4_contextual_specificity` | why_this_now >= 0.90 AND kando_d4 >= 3.5 |
| D5: Warmth | `working_alliance_score` < 4.0 or `kando_d5` < 3.5 | Greeting/Bookendの多様性拡充。Coach Memory引用頻度の向上 | bookend_templatesの追加。memory_recallのtrigger閾値調整 | `working_alliance_score`, `greeting_variety_rate`, `bookend_engagement`, `kando_d5_companion_warmth` | working_alliance >= 4.0 AND kando_d5 >= 3.5 |
| D6: Synthesis | `wow_frequency` < 1.0 or `kando_d6` < 3.5 | Celebration Tier選択の精度向上。WOW Momentの検出条件拡張 | milestone検出ロジックの閾値調整。celebration_trigger条件の見直し | `wow_frequency`, `celebration_trigger_rate`, `narrative_continuity_score`, `kando_d6_kando_synthesis` | wow_frequency >= 1.0 AND kando_d6 >= 3.5 |

**PDCA運用**: 週次のKandoスコアリング結果から閾値未達の次元を特定し、上記の因果チェーンに従って改善を実施。改善後は次回PDCAサイクルで再測定。2週連続で全次元達成が目標。

---

## §17 Graceful Degradation UI Policy

LLMやネットワーク障害時のユーザー体験設計。

### 17.1 障害レベルと対応

| レベル | 条件 | UI対応 | ユーザーへの表示 |
|--------|------|--------|----------------|
| L0: 正常 | LLM応答成功 | 通常表示 | — |
| L0.5: Streaming | LLMストリーミング応答中 | トークンごとにテキスト表示（タイプライター効果） | — |
| L1: 遅延 | 応答 > 3秒 | タイピングアニメーション延長 + skeleton UI | — |
| L2: フォールバック | 全プロバイダ失敗 | テンプレート応答を表示 | 「I'm having a moment — here's something to keep you going」 |
| L3: オフライン | ネットワーク未接続 | キャッシュ済みデータ + オフラインログ入力 | 「You're offline. Here's your latest plan.」 |

### 17.2 L0.5 Streaming Response（部分レスポンス表示）

バックエンドは `OPENAI_STREAM=true` で OpenAI Responses API のストリーミングをサポート済み（`services/llm.py`）。
フロントエンドでの表示仕様:

- **表示方式**: トークン到着ごとにChat bubbleにテキストを追記（タイプライター効果）
- **最初のトークン到着まで**: タイピングインジケータ（3ドットアニメーション）を表示
- **KPI**: `token_stream_p95_ms <= 1000`（最初のトークン到着時間）、`first_feedback_p95_ms <= 1000`
- **構造化レスポンス**: LLMの出力はJSON構造（ack/insight/question/next_step）のため、パース完了後に各ブロックを順次表示
- **ストリーミング中のユーザー操作**: スクロール・画面遷移は許可。ストリーミングはバックグラウンドで継続
- **エラー時**: ストリーミング中断 → L2フォールバックに自動遷移

### 17.3 フォールバック応答のUXルール
- フォールバック応答は**ack（称賛/承認）ブロックのみ**で構成。insight/questionは含めない
- フォールバック時はask = "none"（質問なし）で認知負荷を最小化
- フォールバックフラグ `llm_fallback: true` をExposure記録に付与
- 次回正常応答時に「Sorry about earlier — let me give you a proper response now」の接続句を挿入

### 17.4 L3 オフライン体験（Offline-First Design）

ネットワーク未接続時もユーザーの行動を中断させない設計:

**オフライン時に利用可能な機能:**
- 食事ログ入力（ローカルキューに保存、再接続時に自動sync）
- 直近のコーチフィードバック閲覧（キャッシュ済み）
- Today's Focus Card（最終取得分を表示）
- Habit ToDOのチェック/完了記録（ローカルキューに保存）
- Journey画面の閲覧（キャッシュ済みチャプター）

**オフライン時に利用不可な機能:**
- AIコーチとの新規チャット
- 写真食事ログのAI解析
- Proactive Suggestion

**再接続時の同期フロー:**
1. ネットワーク復帰を検知
2. ローカルキューのイベントをタイムスタンプ順に`/events`へbatch送信
3. 同期完了後、最新の`/state`を取得してUIを更新
4. コーチからの接続復帰メッセージ:「Welcome back! I see you logged [N] meals while offline — great job staying on track!」
5. 同期失敗時はリトライ（exponential backoff、最大3回）→ 失敗通知

**オフラインインジケータ:**
- Status Barにオフラインバッジ表示（subtle、グレー）
- 「Your logs are saved and will sync when you're back online」メッセージ

### 17.5 KPI
- `llm_fallback_rate <= 0.02`: フォールバック発生率
- `fallback_user_retention_rate >= 0.8`: フォールバック後の次日復帰率
- `offline_sync_success_rate >= 0.95`: オフラインログの同期成功率
- `offline_log_retention_rate >= 0.90`: オフライン中のログ入力継続率

---

## §18 Story/Narrative Generation Design

Journey画面「My Story」タブのチャプター生成設計。

### 18.1 チャプター生成トリガー

| トリガー条件 | チャプタータイプ | narrative_arc_type | 例 |
|-------------|---------------|-------------------|-----|
| 初回ログ完了 | Origin Chapter | `origin` | "The Beginning: [User] starts tracking" |
| Habit graduation | Growth Chapter | `growth` | "Chapter 3: The Breakfast Routine" |
| 50% Progress milestone | Midpoint Chapter | `midpoint` | "Halfway There: A pattern emerges" |
| Recovery成功（3日以上離脱→復帰） | Recovery Arc | `recovery` | "The Comeback: stronger than before" |
| 30日継続達成 | Consistency Chapter | `consistency` | "One Month In: building something lasting" |
| 3/7/14/21日ストリーク | Streak Chapter | `streak` | "A Week of Wins: 7-day streak" |
| 週次振り返り | Reflection Chapter | `reflection` | "Week 3: Looking back, growing forward" |
| オンボーディング完了 | Origin Chapter | `origin` | "Day One: A new beginning" |

`narrative_arc_type` は `/state` の story chapter シリアライズに含まれ、iOS 側でチャプターのビジュアル表現（アイコン・色・アニメーション）を決定する。

### 18.2 物語生成ルール
- **一人称視点**: ユーザーの視点で書く（「I discovered that...」ではなく「You discovered that...」）
- **具体性**: マイルストーン時の具体的データを含める（日付、数値、食材名等）
- **Recovery Arc**: setback→return をポジティブな成長物語として再構成。guilt表現は使用しない
- **チャプター長**: 2-3文。簡潔さ優先
- **連続性**: 前チャプターの要素を1つ参照し、物語の一貫性を保持

### 18.3 KPI
- `chapter_generation_rate >= 0.8`: マイルストーン達成時のチャプター生成率
- `narrative_continuity_score >= 0.7`: チャプター間の連続性スコア

---

## §19 Coach Memory 3-Stage Design

Coach Memoryの時間スケール別アーキテクチャ。

### 19.1 3段階構成

| Stage | 保持期間 | 内容 | UI表示 |
|-------|---------|------|--------|
| Session Memory | 現在の対話セッション | 直近の質問/回答、話題の文脈 | 表示なし（内部利用のみ） |
| Short-term Memory | 7-21日 | 最近の食事パターン、一時的な状況（出張、体調不良等） | 「Recent Context」セクション |
| Long-term Memory | 永続 | 食の好み、アレルギー、目標、成功体験、キーモーメント | 「What I Know About You」画面 |

### 19.2 昇格ルール
- Session → Short-term: LLM応答から自動抽出された事実（`memory_patch.episodic_upsert`）
- Short-term → Long-term: 同じ情報が3回以上参照された場合 OR ユーザーが明示的に確認した場合
- 降格: Short-term は TTL (21日) で自動失効。Long-term はユーザーが「This is no longer accurate」で手動削除

### 19.3 Recall優先度
1. Safety-related facts（アレルギー等）: 常に最優先
2. Active context（進行中のHabit、最近のログ）: 次優先
3. Historical patterns（長期的傾向）: 最後

### 19.4 KPI
- `memory_accuracy_rate >= 0.9`: 記憶内容の正確性（ユーザーによる修正率の逆数）
- `coach_memory_view_rate >= 0.1`: Coach Memory画面の閲覧率

---

## §20 Reward Timing & Magnitude Design

報酬（Celebration、バッジ、ストリーク表示等）のタイミングと大きさの最適化設計。

### 20.1 Variable Ratio Schedule原則
- 固定スケジュール（毎回ログ→同じ報酬）は回避。報酬の予測可能性が飽和を生む
- Variable Ratio: 平均3-5回のアクション毎に報酬。ただし最低1回/セッション保証
- Variable Magnitude: Subtle Nod (70%) / Warm (25%) / Grand (5%) の確率的配分

### 20.2 Celebration Tier選択アルゴリズム

```
celebration_tier = f(milestone_significance, streak_length, recency_of_last_celebration)

if milestone_significance == "major" (50% progress, habit graduation):
    tier = "grand"
elif streak_length >= 7 AND days_since_last_warm >= 3:
    tier = "warm"
elif days_since_last_subtle >= 1:
    tier = "subtle_nod"
else:
    tier = None  # 報酬なし（過剰報酬防止）
```

### 20.3 報酬疲労防止
- Grand Celebration: 最低間隔7日
- Warm Celebration: 最低間隔3日
- Subtle Nod: 最低間隔1日
- KillerPhrase: cooldown_days (default 7日) で制御

### 20.4 KPI
- `celebration_trigger_rate >= 0.90`: 適格イベントでのCelebration発火率
- `celebration_fatigue_rate <= 0.1`: 同一ユーザーが連続Celebrationをスキップした率
- `reward_variability >= 0.3`: 報酬タイプの多様性指標

---

## 21) 2026-02-19 実装反映ログ（運用アップデート）

### 21.1 実装完了（Frontend + Backend統合）
- **Live Activity E2E**: `ActivityKit` による `request/update`、`pushTokenUpdates` 監視、backend `/live-activity/register` `/live-activity/update` 連携を実装。
- **Live Activity register 冪等化**: `POST /live-activity/register` を `user_id + activity_type` の upsert に変更し、token更新時の重複登録と上限枯渇を防止。
- **Widget Mediumレイアウト準拠**: Day表記と `Today's Focus` を App Group shared defaults 経由で同期。
- **Voice入力の仕様準拠**: iOS 26+ は `SpeechAnalyzer` を第一選択、失敗時は `SFSpeechRecognizer` へフォールバック。
- **Voice Data設定の実装**: Settings > Privacy に `Enable Voice Input` / `Store Voice Metadata` を追加し、`/account/voice-settings` と双方向同期。
- **Voice privacy 強制適用**: backend `/chat/send` で `voice_data_enabled=false` は `403`、`voice_meta_enabled=false` は `voice_meta` 非保存を保証。
- **Science Library導線補完**: Journey/Settings の両方から Science Library コンテキストを解決可能に修正。

### 21.2 テスト基盤アップデート（長期安定運用）
- Snapshotテストを環境依存サイズから切り離し、画面サイズを固定（393x852）して再記録。
- Snapshot記録モードを常時ONから外し、環境変数で明示有効化する方式に統一。
- 単体テスト + Snapshotテストを最新差分で再検証し、リグレッションのない状態を確認。
- backendは `ruff check .` + `pytest -q` を再実行し、`658 passed, 2 skipped` を確認。

### 21.3 2026ベストプラクティス反映ポリシー
1. **Live Activity/通知**: APNsトピックは `bundle-id.push-type.liveactivity` を前提に運用し、未設定時も安全側フォールバックを持つ。
2. **音声入力**: ヘルスデータ領域はオンデバイス推論を優先し、サーバー送信は最小化（privacy-by-default）。
3. **APIセキュリティ**: 認証バイパスとBOLAを防ぐため、環境変数依存の匿名通過を禁止し、テストで継続検証する。
4. **テスト運用**: Snapshotは非決定性を排除（固定viewport・明示記録）、backendは `ruff + pytest` を品質ゲート化する。
5. **冪等API設計**: モバイルtoken rotation前提で、`register` 系APIは業務キー（`user_id + activity_type`）upsertを標準とする。
6. **データ最小化**: Voiceは「機能利用」と「メタデータ保存」を分離し、ユーザー設定をサーバー側で必ず強制する。

### 21.4 参照ソース（2026-02-19確認）
- Apple ActivityKit: https://developer.apple.com/documentation/activitykit
- Apple Speech `SpeechAnalyzer`: https://developer.apple.com/documentation/speech/speechanalyzer
- Apple APNs（provider API）: https://developer.apple.com/library/archive/documentation/NetworkingInternet/Conceptual/RemoteNotificationsPG/CommunicatingwithAPNs.html
- OWASP API Security Top 10 (2023): https://owasp.org/API-Security/
- IETF RFC 8725 (JWT BCP): https://www.rfc-editor.org/rfc/rfc8725
- pytest Good Integration Practices: https://docs.pytest.org/en/stable/explanation/goodpractices.html
- SnapshotTesting migration (`withSnapshotTesting`): https://github.com/pointfreeco/swift-snapshot-testing/blob/main/Sources/SnapshotTesting/Documentation.docc/Articles/MigrationGuides/MigratingTo1.17.md

---

## 22) 2026-02-19 Remediation Addendum（実装整合・運用安定化）

### 22.1 仕様差分の是正（必須）
- Profile API不足を補完: backendに `GET/PUT /account/profile` を追加し、Settings > Profile の保存を実データ化。
- Coach Memory CRUD契約を整合:
  - `POST /memory`
  - `PUT /memory/{item_id}`
  - `DELETE /memory/{item_id}`
  - 既存 `/memory/items/{item_id}` は互換維持。
- Meal Confirm契約を整合: `POST /nutrition/confirm` を追加し、`MEAL_LOGGED` をイベント/Signalsへ反映。
- Push登録契約を整合: `POST /push/register` で `environment` を `apns_env` aliasとして受理。
- Widget state契約を整合: `/state/widget` で `logging_streak_7d` / `meal_log_count` を widgetキーへ正規化。

### 22.2 iOS実装の是正（必須）
- Voice Data設定を `AppState` 共有状態として保持し、Chat/MealLogの音声導線を即時ON/OFF連動。
- Live Activityを `daily_coaching` に加えて `milestone_countdown` まで同期。
- `AppState` のDB初期化を fail-open 化（永続DB失敗時は in-memory fallback）し、起動時クラッシュを回避。
- Coach Memoryモデルをbackend旧形式 (`id`/`text`) と新形式 (`memory_id`/`content`) の両方でデコード可能化。
- 実機運用を強化: `scripts/build.sh` に `--device` / `--destination` を追加。
- テスト運用警告を解消: `scripts/build.sh` の simulator destination に `arch=$(uname -m)` を明示し、xcodebuild duplicate destination warning を除去。
- iOS validation警告を解消: iPad supported orientation に `UIInterfaceOrientationPortraitUpsideDown` を追加。

### 22.3 検証結果（2026-02-19）
- Frontend: `make test` 成功（Unit + Snapshot全通過）
- Frontend: `./scripts/build.sh build --destination "generic/platform=iOS"` 成功（interface orientation warning解消）
- Backend: `pytest -q` 成功（`665 passed, 2 skipped`）
- Backend: `ruff check .` 成功

## 2026-02-19 Stateful Fuzz + PR Gate Integration

### 目的
- 手動実機依存を減らし、frontend-backend連携の状態遷移バグをPR時点で早期検知する。

### 追加した品質ゲート
- backend stateful fuzz（Hypothesis RuleBasedStateMachine）を追加。
  - テスト: `tests/stateful_fuzz/test_api_stateful_fuzz.py`
  - ランナー: `scripts/run_stateful_fuzz.sh`
- app側 fullstack deep検証にstateful fuzzを統合。
  - `make fullstack-verify-deep` は以下を実行:
    1. backend契約テスト
    2. backend stateful fuzz
    3. iOS live integration tests を反復実行

### CI（PR）
- backend: `.github/workflows/ci.yml` に `stateful-fuzz` job を追加（pull_request時）。
- app: `.github/workflows/fullstack_verify_deep.yml` を追加し、PRごとに `make fullstack-verify-deep` を実行。

### 実行パラメータ（既定）
- `FULLSTACK_STATEFUL=1`（deep targetで有効）
- `FULLSTACK_STATEFUL_EXAMPLES=20`
- `FULLSTACK_STATEFUL_STEPS=25`
- `FULLSTACK_ITERATIONS=3`

## 23) 2026-02-19 Coverage Hardening Addendum（実装反映）

### 23.1 追加した連携網羅テスト
backend `tests/stateful_fuzz/test_api_stateful_fuzz.py` を v2 に拡張し、以下を状態遷移で検証:
- `state/home`, `state/page/{page_id}`, `state/widget`
- `chat/send` (text/voice), `chat/history`
- `account/voice-settings` と voice privacy enforcement
- `todos/active` + `todos/{id}/action`
- `onboarding/status` + `onboarding/step`
- `memory` CRUD, `account/profile` read/write
- `push/register|unregister`, `live-activity/register|update`
- `account/export`, `account` delete/cancel
- `auth/token/refresh`, `auth/token/revoke`

### 23.2 Root fix（新規検出不具合）
- `POST /auth/token/refresh` の500を修正。
- 原因: refresh token期限の naive/aware datetime 比較。
- 対処: timezone-safe正規化を実装し、回帰テストを追加。

### 23.3 Fullstack/CI運用強化
- app `scripts/fullstack-verify.sh`
  - contract suite を `20 tests` に拡張（`test_widget_route.py` 追加）
  - `FULLSTACK_STATEFUL_SEED` 追加
  - stateful fuzz JUnit出力を保持
- backend `scripts/run_stateful_fuzz.sh`
  - `STATEFUL_FUZZ_SEED` / `STATEFUL_FUZZ_JUNIT_XML` 追加
- CI
  - backend stateful job: dynamic port + failure artifact upload
  - app deep workflow: seed注入 + failure artifact upload

### 23.4 検証結果（2026-02-19）
- `make fullstack-verify-deep`: success
  - backend contract: `20 passed`
  - backend stateful fuzz: `1 passed`
  - iOS live integration: `3/3` pass
- `make format`: success
- `make lint`: success
- backend `pytest -q tests/test_auth_jwt.py`: `19 passed`

### 23.5 参照（公式）
- Hypothesis stateful testing: https://hypothesis.readthedocs.io/en/latest/stateful.html
- pytest good integration practices: https://docs.pytest.org/en/stable/explanation/goodpractices.html
- GitHub Actions artifacts: https://docs.github.com/actions/using-workflows/storing-workflow-data-as-artifacts
- RFC 8725 (JWT BCP): https://www.rfc-editor.org/rfc/rfc8725

## 24) Remaining Coverage Roadmap (2-stage / Plan only)

> 本節は「残り網羅の実装方針」。このターンではコード実装は行わない。

### Stage A — Deterministic Coverage Foundation
- 対象: contract/schema, stateful transitions, failure injection, migration compatibility, CI reproducibility
- タスク: `T172-T178`
- 完了条件:
  - API operation coverage 100%
  - Critical transition coverage >=95%
  - Deep flake rate <=2%
  - Reproducibility >=95%

### Stage B — Real-world & Non-deterministic Coverage
- 対象: 実機APNs/Live Activity, permission branching, lifecycle, LLM outage chaos, soak/concurrency, adversarial security
- タスク: `T179-T185`
- 完了条件:
  - Device E2E success >=99%
  - Soak重大エラー 0
  - Unauthorized regressions 0
  - SSOT weighted coverage score >=98%

### Execution order
1. Stage Aを完了
2. Stage Bを連続実行
3. 各StageのExit Criteria達成をゲート化

### Planning notes
- 1 PR = 1 intent で分割実装し、可観測性（seed/log/artifact）を必須化。
- PRでは fast/deep を回し、nightlyで soak/device/security を回す。
- seed/artifact不足のfailureは pass扱いにしない。

## 25) Stage B Implementation Snapshot (2026-02-19)

### 25.1 Delivered (`T179-T185`)
- `T179` device-only APNs/Live Activity E2E:
  - `scripts/fullstack-verify-device.sh` / `fullstack_verify_device.yml`
  - `APNsLiveActivityDeviceE2ETests`（permission→delivery→tap→route）
- `T180` notification permission matrix:
  - app `denied/provisional/authorized` event mapping tests
  - backend grant-kind aggregation + integration tests
- `T181` lifecycle scenario suite:
  - app `AppLifecycleTracker` + lifecycle event wiring + tests
- `T182` provider chaos suite:
  - backend provider fallback chain tests（rate limit/outage/partial timeout）
- `T183` soak/concurrency nightly:
  - backend `run_soak_concurrency.py` + nightly CI job
  - stateful coverage report export（release gate入力）
- `T184` security adversarial expansion:
  - backend BOLA/IDOR/token replay/schema abuse tests
  - `/events/batch` non-object payload guard
- `T185` release gate checks:
  - backend `check_release_gates.py`
  - CI `release-gates` job（coverage score + flake + p95 latency + error budget）

### 25.2 Re-validation
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` success
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` success
- backend: `./.venv/bin/python -m pytest -q` success (`688 passed, 3 skipped`)

### 25.3 Operational note
- Stage B実装は完了。以降は nightly soak artifacts と release-gate report を継続監視し、しきい値逸脱時のみ修正サイクルへ入る。

## 26) Stage C Implementation Snapshot (2026-02-19)

### 26.1 Delivered (`T186-T192`)
- `T186` OpenAPI breaking-change gate:
  - backend `scripts/openapi_contract.py` に operation/params/request/response の正規化スナップショット比較を実装。
  - backend `scripts/export_openapi_contract_baseline.py` / `scripts/check_openapi_breaking.py` を追加し、CI required gate化。
  - baseline `schemas/openapi_contract_baseline.json` と test `tests/test_openapi_breaking.py` を追加。
- `T187` generated-client migration path (app):
  - app `scripts/sync_openapi_contract.sh` / `scripts/generate_api_operation_catalog.py` を追加。
  - `md_files/contracts/openapi_contract_baseline.json` を backend baseline と同期。
  - `YamadaCoachApp/Core/Networking/Generated/APIOperationCatalog.generated.swift` を生成し、`BackendAPIContractClient.swift` で contract-first abstraction を導入。
- `T188` model DSL for stateful testing:
  - backend `tests/stateful_fuzz/stateful_transition_model_v1.json` を追加。
  - `tests/stateful_fuzz/test_api_stateful_fuzz.py` を更新し、critical transitions をJSONモデルからロード。
- `T189` pairwise matrix automation:
  - backend `scripts/generate_pairwise_matrix.py` を追加。
  - `tests/matrix/frontend_state_dimensions.json` と `tests/matrix/frontend_state_matrix.json` を管理対象化。
  - `tests/test_pairwise_matrix.py` で coverage/drift を検証。
- `T190` security coverage ledger:
  - backend `md_files/security/api_security_coverage_owasp_2023.json` / `.md` を追加。
  - `scripts/check_security_coverage_ledger.py` + `tests/test_security_coverage_ledger.py` でCI gate化。
- `T191` merge queue readiness:
  - app/backend workflow に `merge_group` trigger を追加し、PRと同一ゲートで merge queue 実行可能化。
  - app/backend 両repoに `.github/required-checks.md` を追加し required checks SSOTを定義。
- `T192` trace context end-to-end:
  - backend `core/http_trace.py` + `app/main.py` middlewareで `traceparent`/`X-Trace-Id` を統合。
  - backend `api/routes/events.py` / `services/events.py` へ trace_id 伝播を追加。
  - app `YamadaCoachApp/Core/Networking/HTTPTraceContext.swift` + `APIClient.swift` で全リクエストに `traceparent` を付与。
  - backend `tests/test_http_trace_context.py` と app `Tests/YamadaCoachAppTests/APIIntegrationTests.swift` にtrace検証を追加。

### 26.2 Stage C outcome
- manual UI確認だけに依存せず、contract/model/matrix/security/trace の自動ゲートで「frontend-backend整合」を継続検証する基盤を確立。
- CIは `pull_request` と `merge_group` で同一基準を実行し、merge queue 経由でも品質劣化を防ぐ。
- 2repoを organization-owned (`harvard-chan-school`) へ移管し、`main-merge-queue-required-checks` ruleset（`REQUIRED_STATUS_CHECKS` + `PULL_REQUEST` + `MERGE_QUEUE`）を適用済み。

### 26.3 References (official / standards)
- OpenAPI Initiative, OpenAPI Specification: https://github.com/OAI/OpenAPI-Specification
- GitHub Docs, merge queue + merge_group event: https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/configuring-pull-request-merges/managing-a-merge-queue
- W3C Recommendation, Trace Context: https://www.w3.org/TR/trace-context/
- OWASP API Security Top 10 (2023): https://owasp.org/API-Security/editions/2023/en/0x00-header/
- NIST SP 800-142 (Combinatorial Testing): https://csrc.nist.gov/pubs/sp/800/142/final

### 26.4 Re-validation (this session)
- app: `xcodegen generate` / `make format` / `make lint` / `./scripts/build.sh test` success (exit 0)。
- backend: `./.venv/bin/ruff format --check .` / `./.venv/bin/ruff check .` success。
- backend: `./.venv/bin/python -m pytest -q` success (`700 passed, 3 skipped`)。

## 27) Reliability & Verification Baseline Sync (2026-02-20)

### 27.1 Scope
- UI/UX SSOT本文の機能要件は変更せず、検証基盤（frontend-backend整合確認）の運用安定化を反映。

### 27.2 Baseline updates
- iOS snapshot baseline drift（3ケース）を更新し、UI回帰検証を再安定化。
- iOS UI E2E smoke（tabs/onboarding/settings）を `fullstack-verify` に組み込み、同一ゲートで継続検証。
- live integration の skip偽陽性を防ぐため、test config伝播を強化（simulator defaults + SIMCTL_CHILD）。
- required checks に `device-readiness` を含め、PR と merge queue の同一ゲートを強制。
- `device-readiness` は reusable `fullstack_verify_device.yml` 呼び出しへ移行し、PR/merge_group 対象SHAで実機E2Eを直接実行（main鮮度判定の代理運用を廃止）。
- 実機オンラインE2E runbook を追加: `md_files/runbooks/device_online_e2e_runbook_v1_2026-02-20.md`

### 27.3 Verification snapshot (2026-02-20)
- app: `./scripts/build.sh test` success
- app: `./scripts/fullstack-verify.sh` success
- backend: `./.venv/bin/pytest -q` success (`702 passed, 3 skipped`)

### 27.4 Note
- 本節は検証基盤の同期記録であり、UXフロー/画面仕様/行動設計の機能定義自体は v3.0 を維持する。

## 28) Verification Architecture Governance Sync (2026-02-20)

### 28.1 Documentation strategy
- UI/UX SSOT本文は機能仕様に集中し、検証基盤の詳細は専用設計書に分離する。
- 本章は要約と参照のみを保持する。

### 28.2 Detailed design reference
- app: `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`
- backend: `md_files/plans/simulator_agentic_verification_architecture_v1_2026-02-20.md`

### 28.3 Enforcement summary
- blocking gate: deterministic tests（unit/integration/snapshot/ui/fullstack）
- acceleration layer: Codex-driven simulator exploration + auto triage
- coverage strategy: pairwise/t-way matrix + critical transition mandatory coverage
- operation policy: PR/MQ 同一 required checks + artifacts mandatory

## 29) Simulator Agentic Verification Implementation Snapshot (2026-02-20)

### 29.1 Phase 1 (Deterministic hardening)
- UI pairwise matrix と drift check を実装:
  - `Tests/matrix/ui_state_dimensions.json`
  - `Tests/matrix/ui_state_matrix.json`
  - `scripts/generate_ui_pairwise_matrix.py`
- XCUITest matrix runner を実装:
  - `scripts/ui-matrix-verify.sh`
  - `Tests/YamadaCoachAppUITests/YamadaCoachAppUITests.swift`（scenario env 駆動）
- fullstack gate 統合:
  - `scripts/fullstack-verify.sh` で matrix lane を実行可能化
  - `FULLSTACK_UI_MATRIX*` flags を追加
- snapshot baseline runbook を明文化:
  - `md_files/runbooks/snapshot_baseline_runbook_v1_2026-02-20.md`

### 29.2 Phase 2 (Agentic exploration)
- Simulator探索 runner:
  - `scripts/agentic-ui-explore.sh`
  - `Tests/matrix/agentic_ui_scenarios_v1.json`
- anomaly report 標準化:
  - `md_files/schemas/agentic_anomaly_report.schema.json`
  - `scripts/validate_agentic_anomaly_report.py`
- seed/replay artifacts:
  - selected scenarios / replay env/script / screenshots / logs を出力

### 29.3 Phase 3 (Closed-loop repair scaffold)
- `scripts/agentic-repair-loop.sh` を追加:
  - 失敗runから minimal repro test stub を生成
  - repro command / repair report / PR draft を自動生成
  - optional fix commandで failing rerun + regression rerun を自動化

### 29.4 CI policy
- `.github/workflows/fullstack_verify_deep.yml`:
  - deep/nightlyで UI matrix lane を有効化
  - `agentic-exploration` を non-blocking lane として導入
- blocking quality gate は引き続き deterministic lanes（required checks）で判定する。

## 30) PDCA Verification Consistency Sync (2026-02-20)

### 30.1 Scope
- 本節は UI/UX機能定義を変更せず、v3.0 KPI運用の欠落修正（指標欠損/参照欠損）を同期記録する。

### 30.2 Backend pipeline updates
- `scripts/score_voice.py` を追加し、required voice metrics を算出:
  - `voice_input_adoption_rate`
  - `voice_stt_accuracy`
  - `voice_clarification_trigger_rate`
- `scripts/run_pdca_pipeline.py` の `scores` ステップへ `scores_voice` を統合。
- preview生成系で refs 前提データを補完:
  - `scripts/generate_ui_scenarios.py`
  - `scripts/simulate_user_timeline.py`
  - 補完対象: `context.date_local`, `normalized_event.timestamp_local`, `signals`

### 30.3 Re-validation snapshot
- `required metrics missing: 0`
- `missing_signal_refs: 0`
- backend: `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`
- app: `make fullstack-verify-fast` -> success

### 30.4 Note
- この同期は「仕様達成度の測定品質」の是正であり、画面要件・体験要件そのものは v3.0 のまま維持する。

## 31) Home Cache Status Transparency Sync (2026-02-20)

### 31.1 Scope
- Home上部の stale/update 表示を、frontend local cache 判定だけでなく backend `state_meta.cache` と整合する形へ同期する。

### 31.2 Delivered (frontend)
- `HomeState.CacheInfo` に以下を追加:
  - `cachedAt`
  - `refreshReason`
  - `refreshMode`
  - `retryAfterMs`
- `HomeViewModel` の表示判定を統合:
  - `shouldShowUpdatingIndicator`
  - `shouldShowUpdateFailedIndicator`
  - `shouldShowSavedDataIndicator`
- `refresh_reason` 分岐:
  - `refresh_failed` は warning 表示
  - `onboarding_incomplete` は warning 非表示（仕様上の意図された fallback のため）
- `stale_revalidate` / `generating` 時は `retry_after_ms` ベースで follow-up refresh（最大3回）を実行。

### 31.3 Verification snapshot
- app unit: `xcodebuild ... -only-testing:YamadaCoachAppTests/HomeViewModelTests` pass（22 tests）
- app integration: `make fullstack-verify-fast` success
- backend regression: `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`

### 31.4 Note
- 本節は stale/update 状態の可観測性向上であり、体験設計そのもの（Focus Card/Bookend/JITAI）の仕様変更は含まない。

## 32) Phase 1 SSOT Gap Closure Snapshot (2026-02-20)

### 32.1 Scope
- 実機/自動検証レビューで残っていた Phase 1 scope の差分を収束:
  - `§15.1 Parasocial Relatedness`（継続文脈シグナル）
  - `§19 Coach Memory 3-Stage Design`（UIセクション分離）
  - verification script の parse 安定化

### 32.2 Delivered
- Chat continuity signal:
  - chat履歴から `Last time you mentioned "..."` を生成し、メッセージ一覧上部へ表示。
  - 実装: `ChatViewModel` (`continuitySignal`, `buildContinuitySignal`), `ChatView`, `ContinuitySignalView`。
- Coach Memory 3-stage:
  - `expires_at` を decode し、短期記憶を `Recent Context`、長期記憶を `What I Know About You` に分離。
  - `Session Memory` は透明性説明として明示（内部利用であることをUI説明）。
  - 実装: `JourneyModels.CoachMemoryItem`, `CoachMemoryViewModel`, `CoachMemoryView`。
- Verification stability:
  - `scripts/fullstack-verify.sh` destination 検出部の shell parse 崩れを修正し、lint/CIでの false-fail を解消。

### 32.3 Verification snapshot
- app:
  - `./scripts/lint.sh` -> pass
  - `./scripts/build.sh test` -> pass（snapshot含む）
- backend:
  - `./.venv/bin/ruff check .` -> pass
  - `./.venv/bin/ruff format --check .` -> pass
  - `./.venv/bin/python -m pytest -q` -> `704 passed, 3 skipped`

### 32.4 Note
- 本節は Phase 1 SSOT 既存要件への収束記録であり、Phase 2/3 機能拡張（TTS 等）の追加スコープ変更ではない。

### 32.5 Fullstack gate stability closure
- `YAMADA_LIVE_INCLUDE_MEAL_ANALYSIS=0` で実行する live read lane では Meal Analysis endpoint を呼び出さないよう修正し、backend-only 実行時の false-red（404）を除去。
- UI smoke lane は、simulator の既知 transient launcher failure（`xctrunner` not found など）を検出した場合のみ 1 回再試行する。
- 再試行前に simulator reboot を行い、永続失敗はそのまま fail させる（エラー隠蔽しない）。

## 33) Phase 1 Contract Alignment Sync (2026-02-21)

### 33.1 Scope
- 本節は v3.0 の機能要件を変更せず、Phase 1実装で発生した frontend-backend contract drift と検証ゲート差分を同期記録する。

### 33.2 Contract closure (`active_habits`)
- `/state/home.active_habits` を v3契約に再整合:
  - `implementation_intention`
  - `lifecycle_status`
  - `progress.completed_today`
- frontend は backward compatible resolver で表示/操作判定を統一し、旧shape混在時の誤判定を防止。
- backend は `tests/test_uiux_state.py` で shape + bool contract を回帰固定。

### 33.3 Verification gate parity
- app fullstack lanes（simulator/device）の backend contract対象を単一 manifest 化:
  - `scripts/fullstack_backend_contract_tests.txt`
- 両laneで以下を共通実行:
  - `scripts/phase1_smoke.py`
  - manifest記載 contract tests
- `fullstack-verify-device.sh` は複数端末時に deterministic auto-pick + `DEVICE_TARGET_UDID` pin hint を出力し、再現性を確保。

### 33.4 Re-validation snapshot
- app: `FULLSTACK_STATEFUL=0 ./scripts/fullstack-verify.sh` success
  - backend contract `39 passed`
  - iOS fault profiles `4 passed`
  - iOS live integration `2 passed`
  - iOS UI smoke `5 passed`
- app lint/shell gate:
  - `./scripts/lint.sh` pass
  - `bash -n scripts/fullstack-verify.sh scripts/fullstack-verify-device.sh` pass
  - `shellcheck -S warning scripts/fullstack-verify.sh scripts/fullstack-verify-device.sh` pass
- backend:
  - `./.venv/bin/python scripts/phase1_smoke.py` pass
  - `./.venv/bin/python -m pytest -q tests/test_uiux_state.py` pass

### 33.5 Note
- 本同期は Phase 1 SSOT達成状態の安定化記録であり、Phase 2/3 の新機能追加を意味しない。
