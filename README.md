# UPS / LEIPS for Igor Pro

VersaProbe の測定データ（UPS・LEIPS・LEET・REELS・XPS・CasaXPS・フェルミ端）を解析する Igor Pro マクロです。

- **バージョン**：`9.0.1`（[変更履歴](CHANGELOG.md)）
- **対象**：Igor Pro 8（64 bit）

## 目次

- [導入と起動](#導入と起動)
- [機能一覧](#機能一覧)
- [UPS・LEIPS・REELS 解析パネルの使い方](#upsleipsreels-解析パネルの使い方)
- [グラフ紐付けとライブフィット](#グラフ紐付けとライブフィット)
- [ウィンドウ配置と物理定数](#ウィンドウ配置と物理定数)
- [開発・テスト・更新](#開発テスト更新)

---

## 導入と起動

### macOS（推奨：Finder エイリアスを作成）

> **注意**：導入前に Igor Pro を終了してください。

```sh
git clone git@github.com:assb-lab/ups-leips-igor.git
cd ups-leips-igor
./scripts/install_igor_alias.sh
```

[install_igor_alias.sh](scripts/install_igor_alias.sh) が `~/Documents/WaveMetrics/Igor Pro 8 User Files/Igor Procedures` に `Macro_VersaProbe_v9_0_1.ipf` の Finder エイリアスを作成します。

起動手順：
1. Igor Pro を起動する
2. **Macros → Macro_VersaProbe_v9_0_1 → UPS_analysis** を選ぶ（またはコマンドラインで `UPS_analysis_new()`）

<details>
<summary>導入先の変更・既存ファイルのバックアップ・手動読み込み</summary>

- **導入先を変更する場合**
  ```sh
  ULI_IGOR_PROCEDURES_DIR="/path/to/Igor Procedures" ./scripts/install_igor_alias.sh
  ```
- **バックアップ仕様**：既存の `Macro_VersaProbe.ipf` と `Macro_VersaProbe_v*_*_*.ipf` は `ups-leips-igor-backups/<日時>/` に退避してから置き換えます（それ以外のプロシージャは触りません）。リポジトリを移動した場合は再実行してください。
- **手動で開く場合**：旧版が `Igor Procedures` に無いことを確認したうえで、**File → Open File → Procedure** から [Macro_VersaProbe.ipf](Macro_VersaProbe.ipf) を開いてコンパイルします。

</details>

---

## 機能一覧

| 機能 | 入口 | 概要 |
| --- | --- | --- |
| **UPS (VB 0 V)** | パネル タブ① | 0 V 価電子帯スペクトルから $E_\text{VBM}$ を算出（UPS–LEIPS 用） |
| **UPS (bias) → IP** | パネル タブ② | バイアスごとの $E_\text{VBM}$・$E_\text{cut-off}$ から IP を求め、0 V へ外挿 |
| **LEET / LEIPS** | パネル タブ③ | LEET 微分ピークのガウスフィット、$E_\text{vac}$ 変換、EA 算出 |
| **UPS–LEIPS** | パネル タブ④ | 0 V VBM・IP (0 V)・EA から結合エネルギー図を作成・リアルタイム調整 |
| **REELS** | パネル REELS タブ | $E_\text{loss}$ 軸変換、オンセット／背景フィット、バンドギャップ $E_g$ 算出 |
| **XPS** | `Macros` メニュー | `XPSload_VP`（MultiPak CSV 読込）、`XPSsave_VP()`（CasaXPS 用テキスト出力） |
| **CasaXPS** | `Macros` メニュー | `Casaload_All()`（Save Tab ASCII → Columns of Tables の CSV 読込） |
| **フェルミ端** | `Macros` メニュー | `Fit EF from cursor A and B`（結合エネルギー軸の端フィット） |
| **グラフ操作** | `Macros` メニュー / パネル下部 | トレースコピー、オフセット、共通スタイル、`X/Y exp (1%)` |

---

## UPS・LEIPS・REELS 解析パネルの使い方

パネルは解析順の 5 タブ構成です。各タブは **Load → Put cursors → Edge → BG → Calc** の順に縦配置されており、試料名・ライブフィット切替・グラフ整形ボタンはパネル下部に常時表示されます。

### タブ①：`① VB (0 V)`（0 V 価電子帯）
1. **Load UPS spectrum (\*.csv)** で 0 V の VB スペクトルを読み込む（1クリック 1ファイル）
2. **Put cursors A–D** → **VBM edge**（A, B）→ **BG(VBM)**（C, D）→ **Calc VBM**
3. 算出値は `root:Macro_VP:VBM_0V` に保存され、タブ④（UPS–LEIPS）と `E_VBM vs bias` の 0 V マーカーへ自動反映されます

### タブ②：`② IP(bias)`（バイアス印加 UPS と 0 V 外挿）

各バイアス印加スペクトルで VBM とカットオフの両方をフィットし、同一スペクトルの差から IP を求めます（バイアスシフトは差分で相殺されます）：

$$\text{IP}(V_\text{bias}) = h\nu - (E_\text{cut-off} - E_\text{VBM}) \quad (h\nu = 21.22\ \text{eV})$$

1. **Load UPS spectra (\*.csv)** でバイアス測定 CSV をまとめて読み込む（キャンセルで終了）
2. サブタブ（初期値 `-5 V` / `-7 V` / `-10 V`、追加・削除可）を選び、**Spectrum graph** で対応するグラフを紐付ける
3. **Put cursors A–H** で 8 カーソルを配置し、左列（カットオフ：E–H）と右列（VBM：A–D）をフィットして **Calc Cut-off** / **Calc VBM** → **Calculate IP**
4. 必要なバイアスを解析したら **Plot E_cut-off, E_VBM, IP vs bias → IP(0 V)** を押す
   - 3 枚のバイアス依存グラフ（`VP_Ecut_vs_bias`・`VP_VBM_vs_bias`・`VP_IP_vs_bias`）を横に並べて描画します
   - 作成後もバイアス表の変化に追従して直線・式・試料名をその場で更新します
   - `VP_VBM_vs_bias` ではバイアス点を **丸（●）**、タブ①の 0 V VBM を別トレースの **白抜き四角（□）** で表示します（0 V の点はバイアス外挿フィットには含みません）

| 有効バイアス点数 | IP (0 V) の算出方法 |
| --- | --- |
| 1 点 | そのバイアスの IP をそのまま使用（外挿・フィット式なし） |
| 2 点 | 2 点を通る直線で外挿（$\sigma$ なし） |
| 3 点以上 | 最小二乗 1 次フィットで切片を IP (0 V)、切片の標準誤差を $\sigma$ として表示 |

> **表データ**：`root:Macro_VP:UPS_bias`（`Bias_V`, `EVBM_bias`, `Ecut_bias`, `IP_bias`, `EVBM_source`, `Ecut_source`, `Graph_name`）に保存されます。特定のバイアスを除外したい場合は `EVBM_bias` または `Ecut_bias` を `NaN` にします。

### タブ③：`③ LEIPS`（LEET と LEIPS）
- **Load**：**LEET → LEET(der) → LEIPS** の順に選択（`+Shift` で LEIPS のみ読込）
- **左列（LEET）**：カーソル A, B でピークを囲み **Fit E_peak of LEET(der)** → **Bandpass** 選択 → **Draw the line of E_vac**
- **右列（LEIPS）**：**Convert V_bias → E_vac** → **Put cursors A–D** → **CBM edge** → **BG(LEIPS)**（`+Shift` で水平）→ **Calculate EA**

### タブ④：`④ UPS–LEIPS`（結合エネルギー図）
- **自動反映**：`Update the fields automatically from results` がオン（既定）のとき、タブ①の `VBM_0V`・タブ②の `IP (0 V)`・タブ③の `EA` が自動で入ります（手入力を維持したい場合はオフ）。
- **作成と調整**：タブ①・③のグラフが紐付いていれば **Create UPS-LEIPS graph** を押すだけで作成されます（未紐付け時は VB → LEIPS の順にクリックしてから実行）。
- 作成後はパラメータ変更で LEIPS 位置と注釈線・矢印をリアルタイム再描画し、スライダーで UPS/LEIPS の Y オフセット・倍率・X 範囲を調整できます。別の UPS–LEIPS グラフを対象にするときは前面にして **Use top graph** を押します。

### `REELS` タブ
1. **① Load (\*.csv)** → **② E_loss axis**（`+Shift` で運動エネルギー軸のまま整形）
2. **Put cursors A–D** → **③ Onset edge**（A, B）→ **④ BG**（C, D、`+Shift` でカーソル C の水平背景）→ **⑤ Band gap**
   - フィット曲線名は `_edge_fit_REELS`・`_BG_fit_REELS`、保存変数は `*_Eg`
   - X 軸が `*_Eloss` なら交点をそのまま $E_g$、運動エネルギー軸なら $1000 - x$ を $E_g$ として計算

---

## グラフ紐付けとライブフィット

### グラフの紐付け（排他管理）
- タブ①（`VB graph`）、タブ②（各バイアスの `Spectrum graph`）、タブ③右列（`Graph`）、REELS（`REELS graph`）にそれぞれグラフを紐付けられます。
- **1 つのグラフは同時に 1 か所（1 タブまたは 1 バイアス）にのみ紐付きます**。別のタブ／バイアスへ紐付けると元の紐付けは自動解除されます。
- タブやバイアスを切り替えると紐付けグラフが前面に出ます。また、フィット系ボタンは最前面ではなく紐付けグラフを対象にします（未紐付け時のみ最前面を使用）。

### ライブフィット（`Live fit on cursor move`）
パネル下部のチェックボックスをオンにすると、カーソル移動に合わせてフィットと計算を自動更新します。**紐付け済みのグラフは、現在開いているパネルタブに関係なく自身の紐付け先として更新**されるため、タブ②を開いたまま 0 V VB グラフを微調整してもバイアス表は上書きされません。

| 対象 | ライブ更新されるカーソル | 更新される結果 |
| --- | --- | --- |
| ① VB (0 V) | A/B（edge）、C/D（BG） | `VBM_0V`・`VP_VBM_vs_bias` の 0 V マーカー・UPS–LEIPS |
| ② IP(bias) | A–D（VBM）、E–H（Cut-off） | 該当バイアスの VBM / Cut-off / IP・バイアスグラフ・`IP (0 V)`（※未紐付けグラフは E–H がある場合のみ対象） |
| ③ LEET グラフ | A/B | LEET(der) ガウスフィット・$E_\text{peak}$・$E_\text{vac}$ |
| ③ LEIPS グラフ | A/B（CBM）、C/D（BG） | EA・UPS–LEIPS |
| REELS グラフ | **A/B（Onset）のみ**（C/D の BG は手動フィット維持のため非対応） | $E_g$ |

### 直線フィットの共通仕様
- フィット曲線は現在の表示範囲内だけに描き、フィット前の表示範囲と軸の反転設定（`/R`）を保持します。
- 同じスペクトルを何度フィットし直しても 1 本の曲線を上書き再利用します（Shift あり・なしの背景も共有）。
- カーソルをドラッグしてフィット直線に乗っても、同じ X 位置の元スペクトルへ自動で戻ります。

---

## ウィンドウ配置と物理定数

### 4 列グリッド配置（322 × 258 pt）
読み込んだスペクトルは左上から 4 列で順に並び、解析パネルは 4 列目の右隣に開きます。派生グラフは次の固定位置に配置されます：

| 位置 | グラフ |
| --- | --- |
| 2 行目・4 列目 | LEIPS vs $E_\text{vac}$（タブ③の Convert） |
| 3 行目・1 列目 | LEET・LEET(der)・LEIPS 重ね描き |
| 3 行目・2〜4 列目 | `VP_Ecut_vs_bias`・`VP_VBM_vs_bias`・`VP_IP_vs_bias` |
| 4 行目・1 列目 | UPS–LEIPS グラフ |

### 主な定数・入力形式
- **UPS 光子エネルギー**：$h\nu = 21.22\ \text{eV}$（He I）
- **REELS 一次エネルギー**：$1000\ \text{eV}$
- **バンドパスフィルター**：`4.77 / 4.43 / 4.35 / 3.65 / 4.88 / 5.79 / 3.70 eV`
- **入力 CSV**：VersaProbe（MultiPak / CasaXPS）出力形式が前提です（汎用 CSV ローダーではありません）。

---

## 開発・テスト・更新

### リポジトリの更新手順
- 編集対象は [Macro_VersaProbe.ipf](Macro_VersaProbe.ipf) です。別 PC では `git pull --ff-only` 後に `./scripts/install_igor_alias.sh` を再実行し、Igor Pro を再起動します。
- バージョン更新時は、ソース先頭コメント（`// Macro versa Probe v9.0.1`）・メニュー名・`README.md`・`CHANGELOG.md` を揃えます（導入スクリプトは先頭コメントからバージョンを読み取ります）。
- 測定 CSV・`data/`・`results/`・`.pxp` 実験ファイルは Git 管理対象外です。

### テストと静的解析

```sh
# 導入スクリプト・パネルタイトル制限チェック
bash -n scripts/install_igor_alias.sh
python3 -m unittest discover -s tests -v

# IPT による構文チェック・Lint・整形確認（macOS）
ipt --version
ipt check Macro_VersaProbe.ipf tests/VersaProbeTests.ipf
ipt lint --exclude CodeStyleDefaultPragmas Macro_VersaProbe.ipf
ipt lint tests/VersaProbeTests.ipf
ipt format -i Macro_VersaProbe.ipf tests/VersaProbeTests.ipf
git diff --check
```

- **Igor 本体での回帰テスト**：**空の使い捨て実験**に `Macro_VersaProbe.ipf` と [tests/VersaProbeTests.ipf](tests/VersaProbeTests.ipf) を読み込み、コンパイル後に `VPT_Run()` を実行します（実測データの入った実験では実行しないでください）。
- **CI**：GitHub Actions（macOS）で上記 `unittest` と `IPT static checks`（公式 macOS 版 IPT `v0.11.1-7-g67f3069`、表示上の使用期限 2027-02-24）を実行します。

<details>
<summary>互換性・旧版（8.3.8 / 8.3.9）からの変更詳細と記録</summary>

- **1 実験 1 解析の維持**：`root:Macro_VP` の共通変数と従来の解析式を維持します。パネルを開き直しても保存済みの値・試料名・フィルター選択は初期化されません。
- **旧パネル・旧表との互換性**：旧パネルにあった `Initialize UPS analysis table.` 等はパネルから外しましたが、`initialize_UPS_analysis_VP()`・`fit_UPS_analysis_VP()` および保存済みパネルのボタン処理関数は維持しています。
- **係数の分離**：VBM とカットオフの係数は `coef_edge_VBM` / `coef_BG_VBM` / `coef_edge_Ecut` / `coef_BG_Ecut` に分離し、元 wave と種類を Note に記録します（`coef_edge` / `coef_BG` も最後に成功した値として維持）。
- **セキュリティ**：クリップボード実行マクロ `ec()` は標準メニューから外し、手動実行時も確認ダイアログを表示します。
- **8.3.9 での命名整理**：`extract_vaules_VP` → `extract_values_VP`、`ButtonProc_create_UPSLEIPS_grpah` → `ButtonProc_create_UPSLEIPS_graph`、`intitCP_VP` → `initCopyOffset_VP`、`Copytraces_oft` → `CopyTracesWithOffset_VP`。
- **記録ドキュメント**：[初期登録の記録（8.3.8）](docs/initial-import.md) ／ [8.3.9 検証記録](docs/validation-8.3.9.md)

</details>
