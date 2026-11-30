# UPS / LEIPS for Igor Pro

VersaProbe の測定データを解析する Igor Pro マクロの管理リポジトリです。UPS・LEIPS に加え、XPS、LEET、REELS、フェルミ端フィット、グラフ整形の処理を含みます。

**バージョン：8.3.9 ／ 対象：Igor Pro 8（64 bit）**

既存の `Macro_VersaProbe_v8_3_8.ipf` を [Macro_VersaProbe.ipf](Macro_VersaProbe.ipf) として初期登録し、8.3.9 で解析・読み込み・導入処理の不具合を修正しました。構成と macOS の導入方法は [cv-analyzer](https://github.com/assb-lab/cv-analyzer) を参考にしています。取り込み元と SHA-256 は [初期登録の記録](docs/initial-import.md) に記載しています。

## 導入と起動

### macOS：エイリアスを作成する

導入前に Igor Pro を終了してください。実行中に旧版の手順ウィンドウを保存すると、導入済みソースと食い違う可能性があります。

```sh
git clone git@github.com:assb-lab/ups-leips-igor.git
cd ups-leips-igor
./scripts/install_igor_alias.sh
```

[導入スクリプト](scripts/install_igor_alias.sh) はリポジトリのソースを参照する Finder エイリアス `Macro_VersaProbe_v8_3_9.ipf` を、次の既存フォルダに作成します。

```text
~/Documents/WaveMetrics/Igor Pro 8 User Files/Igor Procedures
```

別の場所を使う場合は、`ULI_IGOR_PROCEDURES_DIR` 環境変数で指定できます。

```sh
ULI_IGOR_PROCEDURES_DIR="/path/to/Igor Procedures" ./scripts/install_igor_alias.sh
```

既存の `Macro_VersaProbe.ipf` と `Macro_VersaProbe_v<数字>_<数字>_<数字>.ipf` は、導入先の隣にある `ups-leips-igor-backups/<日時と識別子>/` にバックアップします。新しいエイリアスの作成と全対象のバックアップが成功してから置き換え、旧版の重複読み込みを防ぎます。同名のディレクトリがある場合は中止します。それ以外の名前のプロシージャは操作しません。

作成後は Igor Pro を再起動し、**Macros → Macro_VersaProbe_v8_3_9 → UPS_analysis** からパネルを開きます。コマンドラインからは `UPS_analysis_new()` で起動できます。エイリアスはこのチェックアウトを参照するため、リポジトリを移動した場合は再作成してください。

### プロシージャを直接開く

1. 同じマクロの旧版が読み込まれていないことを確認します。Igor Procedures に元ファイルがある場合は、先に上記スクリプトで導入するか、元ファイルを同フォルダの外へ退避してください。
2. Igor Pro の **File → Open File → Procedure** から `Macro_VersaProbe.ipf` を開き、コンパイルします。
3. **Macros → Macro_VersaProbe_v8_3_9 → UPS_analysis** を選択します。

## 主な処理

| 処理 | 入口・用途 |
| --- | --- |
| UPS (VB) | パネルのタブ①。0 V の価電子帯スペクトルから VBM を直線フィットの交点で求める（UPS–LEIPS グラフ用） |
| UPS (bias) → IP | パネルのタブ②。バイアス印加スペクトルごとに VBM とカットオフから IP を求め、直線フィットで 0 V へ外挿 |
| LEET / LEIPS | `Load LEET,LEET(der),LEIPS`、LEET 微分ピークの Gaussian フィット、真空準位の設定、LEIPS のエネルギー軸変換と EA 計算 |
| UPS–LEIPS | パネルのタブ④。VBM・IP (0 V)・EA の転記と `Create UPS-LEIPS graph` |
| XPS | メニューの `XPSload_VP` で MultiPak 出力 CSV を読み込み、`XPSsave_VP()` で CasaXPS 用テキストを保存 |
| CasaXPS | `Casaload_All()` で `Save Tab ASCII` → `Columns of Tables` の出力を読み込み |
| REELS | パネルの REELS タブで読み込み・グラフ整形・オンセットと背景のフィット・バンドギャップ計算 |
| フェルミ端 | メニューの `Fit EF from cursor A and B` で結合エネルギー軸の端をフィット |
| グラフ操作 | トレースのコピー、オフセット、共通スタイルの適用 |

入力 CSV は元マクロが想定する装置出力形式を対象とします。任意の列構成の CSV を読み込む汎用ローダーではありません。LEET 一括読み込みの選択順は **LEET → LEET 微分 → LEIPS** です。Shift を押した読み込みでは LEIPS のみを対象とします。

UPS の IP は、元マクロと同じ光子エネルギー hν = 21.22 eV を使い、`IP = hν − (Ecutoff − EVBM)` で求めます。バンドパスフィルターのエネルギーもマクロ内の定数です。解析時には測定条件・エネルギー基準・選択したフィット範囲を確認してください。結果の wave やグラフを残すには Igor の実験ファイルを保存します。

### UPS 解析パネルのタブ

エッジと背景の直線フィットは、フィット前にグラフに表示していた範囲（軸の向きを含む）を保持し、直線はその範囲内だけに描きます。フィット直線を描いたグラフでは、カーソルをドラッグしてフィット直線に乗っても、同じ X 位置の元スペクトルの点に自動で戻ります。同じスペクトルを何度フィットし直しても、フィット直線は1本を上書きします。背景は Shift あり（水平）と Shift なし（傾きあり）で同じ直線を共有します。カーソルがフィット直線の上にある場合はフィットしません。自動スケールの軸も、フィット後はその範囲に固定されます。

パネルは解析の順にタブで分かれています。各タブは元パネルと同じく、Edge → BG → Calc の順に縦に並べ、矢印で手順を示します。カーソル名はボタンの上に表示します。グラフ整形ボタンと試料名は全タブ共通で、パネル下部に常に表示されます。最後に開いたタブは実験内に保存され、パネルを開き直すと復元します。

| タブ | 内容 |
| --- | --- |
| ① VB (0 V) | 0 V の価電子帯スペクトルの読み込み（1回の操作で1ファイル）→ `Put cursors A–D` → `VBM edge` → `BG(VBM)` → `Calc VBM`。この VBM は UPS–LEIPS グラフ用に別に保存 |
| ② IP(bias) | バイアス印加スペクトルの読み込み（キャンセルするまで続けて選択）、カーソル A–H、バイアスごとのサブタブ、IP の計算、0 V への外挿 |
| ③ LEIPS | 左列：LEET の E_peak のフィット → バンドパスフィルター → E_peak・E_vac の値 → E_vac の線。右列：LEIPS の V_bias → E_vac 変換 → `CBM edge` → `BG(LEIPS)` → `Calculate EA` |
| ④ UPS–LEIPS | 結果の自動反映、UPS–LEIPS グラフの作成、Y オフセット・倍率と X 範囲の調整 |
| REELS | ① 読み込み → ② E_loss 軸のグラフ（Shift で運動エネルギー軸）→ `Put cursors A–D` → ③ オンセット → ④ 背景 → ⑤ バンドギャップ。フィット直線の名前は `_edge_fit_REELS`・`_BG_fit_REELS`。E_loss 軸（X wave 名が `_Eloss`）でフィットした場合はそのまま Eg、運動エネルギー軸では 1000 − x を Eg とする |

### バイアス印加 UPS から IP を 0 V へ外挿する

元マクロ（v8.3.8）の手順と同じく、バイアスを印加した**各スペクトルで VBM とカットオフの両方**をフィットします。IP は同じスペクトルの差から計算します。

```text
IP(V_bias) = hν − (E_cut-off − E_VBM)
```

結合エネルギー軸はバイアス補正前ですが、2つの端は同じだけずれるため、差をとるとバイアスは打ち消されます。

タブ②の中には、バイアスごとのサブタブ（初期値 -5 V・-7 V・-10 V、左から並ぶ）があります。各サブタブは、そのバイアスの E_VBM・E_cut-off・IP と、どのスペクトルから計算したかを保持します。別のバイアスを解析しても値は残り、サブタブを切り替えると表示が変わります。`New bias` に値を入れて `Add bias tab` を押すとサブタブを追加でき、`Remove this tab…` で削除できます。

1. 解析するバイアスのサブタブを選び、`Spectrum graph` のプルダウンで、そのバイアスのスペクトルのグラフを選びます。選んだグラフはそのバイアスに紐付き、サブタブを切り替えると前面に出ます。紐付けがないまま `Calc VBM`・`Calc Cut-off` を押すと、最前面のグラフを自動で紐付けます。1つのグラフは1つのバイアスにだけ紐付きます。
2. `Put cursors A–H` で8個のカーソルを置きます。そこから矢印が VBM とカットオフの2列に分かれます。
   - ライブフィット（パネル下部の `Live fit on cursor move`）の動作は「グラフの紐付けとライブフィット」を参照してください。
   - 左の列（カットオフ）：E, F がエッジ、G, H が背景です。`Cut-off edge` → `BG(Cut-off)` → `Calc Cut-off` の順に実行します。結合エネルギー軸ではカットオフがグラフの左側に来るため、パネルでも左に置いています。
   - 右の列（VBM）：A, B がエッジ、C, D が背景です。`VBM edge` → `BG(VBM)` → `Calc VBM` の順に実行します。
   - 計算した値は、選択中のバイアスに保存されます。
3. `Calculate IP` を押すと、グラフに E_VBM・E_cut-off・IP・V_bias を表示します。VBM とカットオフが別のスペクトルから計算されている場合は IP を計算せず、サブタブの下に理由を表示します。
4. ほかのバイアスでも繰り返し、`Plot E_cut-off, E_VBM, IP vs bias → IP(0 V)` を押します。元マクロと同じく、`VP_Ecut_vs_bias`・`VP_VBM_vs_bias`・`VP_IP_vs_bias` の3枚のグラフを左から横に並べ、測定点・フィット直線・`y = ax + b eV` を描きます。作成後は、バイアス表の値が変わるたびに測定点・直線・式がその場で更新されます。軸の範囲は変わりません。試料名を変えると3枚のラベルも変わります。IP (0 V) は IP の式の切片で、タブ②の `IP (0 V)` 欄にも表示します。求め方は点数で変わります。
   - **1点**：そのバイアスの IP をそのまま使います（外挿なし）。
   - **2点**：2点を通る直線で外挿します（σ なし）。
   - **3点以上**：最小二乗の1次式でフィットし、切片を IP (0 V)、切片の標準誤差を σ として表示します。
5. タブ④の `Fill from results` で、タブ①の 0 V の VBM、IP (0 V)、EA を UPS–LEIPS グラフの入力欄に転記します。転記時には現在の表から IP (0 V) を計算し直します。EA はタブ③で計算済みの場合だけ転記します。

値は `root:Macro_VP:UPS_bias` の表に保存します。列は `Bias_V`（V）、`EVBM_bias`、`Ecut_bias`（いずれも補正前の結合エネルギー）、`IP_bias`、`EVBM_source`、`Ecut_source`（元 wave）、`Graph_name`（紐付けたグラフ）です。IP は表の値から計算し直すため、特定のバイアスを外挿から外す場合は `Ecut_bias` か `EVBM_bias` を NaN にします。`Clear all values…` はサブタブを残したまま値を消去します。値を変更すると、IP (0 V) を計算し直します。

### ウィンドウの配置

グラフは幅 322 pt・高さ 258 pt の4列の格子に並びます。読み込んだスペクトルは、読み込んだ順に左上から並べます。新しい実験で VB、IP −5 V・−7 V・−10 V、LEET、LEET(der)、LEIPS の順に読み込むと、1行目と2行目の1〜3列目に入ります。後から作るグラフは次の位置に置きます。

| 位置 | グラフ |
| --- | --- |
| 2行目・4列目 | LEIPS vs E_vac（タブ③の Convert） |
| 3行目・1列目 | LEET・LEET(der)・LEIPS の重ね描き |
| 3行目・2〜4列目 | E_cut-off・E_VBM・IP のバイアス依存グラフ |
| 4行目・1列目 | UPS–LEIPS グラフ |

解析パネルは4列目の右隣に開きます。ほかのスペクトル（REELS など）を追加で読み込むと、読み込んだ順の次の位置に置くため、後から作るグラフと重なる場合があります。

### グラフの紐付けとライブフィット

- **紐付け**：タブ①（VB graph）、タブ③の右列（Graph）、REELS（REELS graph）、タブ②の各バイアス（Spectrum graph）に、解析するグラフを選ぶ欄があります。
  - タブやバイアスのサブタブを切り替えると、紐付けたグラフが前面に出ます。
  - 紐付けがないまま Calc を押すか、ライブフィットが成功すると、そのグラフを自動で紐付けます。
  - LEIPS の `Convert V_bias → E_vac` と REELS の `② E_loss axis` で作ったグラフも自動で紐付けます。
- **フィットの対象**：紐付けがあるときは、Put cursors・Edge・BG・Calc の各ボタンを押すと、先に紐付けたグラフを前面に出してから処理します。直前にクリックしたグラフに関係なく、紐付けたグラフが対象になります。紐付けがないときは、従来どおり最前面のグラフが対象です。タブ③左列の LEET の処理、グラフ整形ボタン、旧版で保存したパネルのボタンは、従来どおり最前面のグラフを対象にします。
- **ライブフィット**：パネル下部の `Live fit on cursor move` をオンにすると、開いているタブに応じて、カーソルを動かすたびにフィットと計算をやり直します。
  - ① VB：A/B → VBM edge、C/D → BG → 0 V の VBM
  - ② IP(bias)：A–H → そのバイアスの VBM・カットオフ・IP
  - ③ LEIPS：LEET のグラフ（Load で作る重ね描き、または LEET(der) の上のカーソル）では A/B → LEET(der) のガウスフィット → E_peak・E_vac。LEIPS のグラフ（紐付けたグラフまたは Convert で作ったグラフ）では A/B → CBM edge、C/D → BG → EA
  - REELS：A/B → Onset、C/D → BG → Eg

  紐付けがあるタブでは、紐付けたグラフだけが対象です。背景がまだないなどの途中の状態では、エラーを出さずにスキップします。背景は傾きありの直線でフィットします。

### UPS–LEIPS グラフ（タブ④）

- **結果の自動反映**：`Update the fields automatically from results` がオンのとき（既定）、次の計算結果が入力欄に自動で入ります。`Fill from results now` を押す必要はありません。
  - タブ①の `Calc VBM` → E_F − E_VBM
  - タブ②でバイアスの値が変わる → IP (0 V)
  - タブ③の `Calculate EA` → EA

  手で入力した値を残したいときはオフにします。
- **グラフの作成**：タブ①で VB のグラフ、タブ③で LEIPS のグラフが紐付いていれば、`Create UPS-LEIPS graph` を押すだけで作成します。ボタンの上に紐付いたグラフ名を表示します。どちらかが未紐付けのときは、従来どおり VB のグラフ、LEIPS vs E_vac のグラフの順にクリックしてから押します。作成時の軸の範囲は固定されます。
- **リアクティブな更新**：作成後に E_F − E_VBM・IP・EA が変わると、LEIPS のエネルギー軸と、真空準位・VBM・CBM・IP・EA・Eg の線と矢印がその場で描き直されます。プロット範囲は変わりません。
- **表示の調整**：UPS と LEIPS それぞれの Y オフセット・Y 倍率と、X 軸の左端・右端を、スライダーと数値入力で変えられます。スライダーの範囲は、作成時の軸の幅に合わせて決まります。`Reset Y`・`Reset X`・`Reset all` で作成時の状態に戻します。
- **横軸の向き**：エネルギー軸は左ほど大きい向き（反転）で、軸の固定や X 範囲の調整の後も反転設定を残すため、Autoscale Axes で左右が逆になりません。以前の版で作ったグラフは、`Use top graph` で選ぶと反転に揃え直します。
- **対象のグラフ**：操作の対象は、最後に作った UPS–LEIPS グラフです。別のグラフを対象にするときは、そのグラフを前面にして `Use top graph` を押します。オフセットと倍率はグラフごとに保存されます。

旧パネルにあった `Initialize UPS analysis table.` と `Plot EVBM, Ecut-off, IP vs ...` はパネルから外しました。関数 `initialize_UPS_analysis_VP()`・`fit_UPS_analysis_VP()` と既存の解析表はそのまま残しているため、コマンドラインから呼び出せます。旧実験に保存されたパネルも、従来のボタン処理関数で動作します。

## 更新方法

- 編集するファイルはリポジトリ内の `Macro_VersaProbe.ipf` です。導入後はエイリアスを通して同じソースが使われます。
- バージョンを更新する際は、ソース先頭の `// Macro versa Probe v8.3.9`、メニュー名、この README と変更履歴を揃えます。導入スクリプトは先頭コメントからバージョンを読み取ります。
- 他の PC では `git pull --ff-only` 後に導入スクリプトを再実行し、Igor Pro を再起動します。
- 測定データや Igor 実験ファイルはこのリポジトリの管理対象に含めません。

## 確認方法

```sh
bash -n scripts/install_igor_alias.sh
python3 -m unittest discover -s tests -v
```

自動チェックでは Finder をスタブに置き換え、一時フォルダでバックアップ・置換範囲・失敗時の既存ファイル保持・正常終了メッセージとエラー出力の不在を確認します。GitHub Actions は macOS のみで同じチェックを実行し、シェルには `/bin/bash` を使います。これらは Igor の解析テストや実際の Finder エイリアス作成とは別の検証です。

同じワークフローの `IPT static checks` ジョブは、Git に登録されたすべての `.ipf` に構文チェック・Lint・整形確認を実行します。CI はソースを変更せず、整形差分があれば失敗します。[igor-dev-ci-poc](https://github.com/ks250206/igor-dev-ci-poc) を参考に、公式 macOS 版 IPT `v0.11.1-7-g67f3069` の ZIP を SHA-256 検証後に使用します。

この IPT の表示上の使用期限は2027-02-24です。期限切れ・取得失敗・チェックサム不一致は CI を失敗させます。更新時は [公式配布元](https://docs.byte-physics.de/ipt/) の新しい macOS ZIP を確認し、ワークフローの `IPT_RELEASE` と `IPT_SHA256` を一緒に更新してください。

Igor 本体の回帰テストは [tests/VersaProbeTests.ipf](tests/VersaProbeTests.ipf) の `VPT_Run()` です。**使い捨ての実験**に `Macro_VersaProbe.ipf` とともに読み込み、コンパイルして実行します。合成 wave を使って CSV の末尾・ゼロ点・不正値、CasaXPS の名前衝突、フィット係数の分離、交点、ピーク位置、旧データの互換性と解析表の保持を確認します。実行前に作業中の実験を保存し、実測データの入った実験では実行しないでください。実機・実測データの検証状況は PR 本文で区別して記録します。


## 8.3.9 の互換性と安全性

**1 Igor 実験ファイルにつき1解析**という従来の運用を維持します。`root:Macro_VP` の共通変数と従来の解析式を保持します。別の `.ipf` からの呼び出しはない運用を前提に、明確なタイポのある関数名・内部変数名は修正し、ファイル内の参照を揃えています。旧名の互換用ラッパーは追加していません。パネルを再度開いても保存済みの値や試料名を初期化しません。解析表も既存セルを保持し、編集した IP 用電圧列を解析時に上書きしません。新しい未入力セルは NaN とし、有限な X/Y の組だけをフィットに使います。

VBM とカットオフの係数は `coef_edge_VBM`・`coef_BG_VBM`・`coef_edge_Ecut`・`coef_BG_Ecut` に分け、元 wave とフィットの種類を Note に記録します。従来の `coef_edge`・`coef_BG` は最後に成功した結果として残します。旧 PXP 内の保存済み数値と図は変更しません。元 wave や種類を特定できない旧係数から交点を再計算する場合は、必要なエッジと背景を再フィットしてください。旧実験の共通変数からの IP 計算は維持し、新規解析では VBM・カットオフの計算済み状態を確認します。

CSV は全ブロックを検査してから数値 wave を作成します。末尾の空行がなくても最終領域を読み、正当な `(0,0)` を測定点として保持します。数値不正・非有限値・ヘッダーや点数不足は明示的なエラーです。再読込では一意の wave 名を使い、既存の数値 wave を上書きしません。装置の出力形式を仮定する点は従来どおりです。

クリップボードをコマンドとして実行する項目は標準メニューから外しました。従来の `ec()` は手動呼び出し用に残し、内容を表示して確認を受けてから実行します。測定 CSV、`data/`、`results/` は Git の除外対象です。匿名化してレビューしたテスト CSV だけを `tests/fixtures/` に置けます。

REELS の一次エネルギー 1000 eV、UPS の光子エネルギー 21.22 eV、バンドパスフィルターの定数とエネルギー軸の符号は、この修正では変更していません。測定条件との一致は解析時に確認してください。


## 開発時の静的解析と整形

[igorpro-8-development](https://github.com/assb-lab/igorpro-dev-skills/blob/main/skills/igorpro-8-development/SKILL.md) に従い、Igor Pro 8.04 を対象にします。使用可能な [IPT](https://docs.byte-physics.de/ipt/) を用意して次を実行します。

```sh
ipt --version
ipt check Macro_VersaProbe.ipf tests/VersaProbeTests.ipf
ipt lint Macro_VersaProbe.ipf tests/VersaProbeTests.ipf
ipt format -i Macro_VersaProbe.ipf tests/VersaProbeTests.ipf
git diff --check
```

IPT は使用期限があるため、期限切れや起動不能を成功と扱わないでください。整形後は差分を確認し、check と lint を再実行します。既存マクロの組み込み関数エラー処理を変えないため、`#pragma rtFunctionErrors=1` は本体へ無条件に追加せず、新しい回帰テストにだけ設定しています。

CI ではこの互換性上の判断に合わせ、本体 `Macro_VersaProbe.ipf` だけ `lint --exclude CodeStyleDefaultPragmas` を使用します。pragma 推奨規則全体が除外されるため、他の既存 pragma の変更時は個別に確認してください。テストおよび今後追加する別の `.ipf` は全 Lint 規則を適用し、他の終了コードや警告を一括で無視しません。

IPT は静的解析ツールであり、Igor Pro 本体のコンパイル・実行の代わりにはなりません。今回の確認内容と制約は [検証記録](docs/validation-8.3.9.md) を参照してください。


### 命名整理

| 旧名 | 新名 |
| --- | --- |
| `extract_vaules_VP` | `extract_values_VP` |
| `ButtonProc_create_UPSLEIPS_grpah` | `ButtonProc_create_UPSLEIPS_graph` |
| `intitCP_VP` | `initCopyOffset_VP` |
| `Copytraces_oft` | `CopyTracesWithOffset_VP` |

内部変数の `index_writtern`、`out_put_path`、他用途から残っていた `name_last_mImZ_wave` なども用途に合う名前へ修正しました。保存済みデータに使う `oftCP`・`intCP` などのグローバル名は変更していません。更新後は旧解析パネルを閉じ、Macros メニューから開き直してください。保存済みの解析値は保持します。

XPS と LEET/LEIPS の共通読込処理は `VP_LoadSpectrumCSV` にまとめています。コピーのオフセット初期化はメニューから値を指定でき、キャンセル時は設定を変更しません。
