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
| UPS | パネルの `Load UPS spectra (*.csv)`、VBM・カットオフの直線フィットと交点、IP 計算 |
| LEET / LEIPS | `Load LEET,LEET(der),LEIPS`、LEET 微分ピークの Gaussian フィット、真空準位の設定、LEIPS のエネルギー軸変換と EA 計算 |
| UPS–LEIPS | パネル右側の `Create UPS-LEIPS graph.`、UPS 解析表とバイアス依存グラフ |
| XPS | メニューの `XPSload_VP` で MultiPak 出力 CSV を読み込み、`XPSsave_VP()` で CasaXPS 用テキストを保存 |
| CasaXPS | `Casaload_All()` で `Save Tab ASCII` → `Columns of Tables` の出力を読み込み |
| REELS | パネル右下の読み込み・グラフ整形・オンセットと背景のフィット・バンドギャップ計算 |
| フェルミ端 | メニューの `Fit EF from cursor A and B` で結合エネルギー軸の端をフィット |
| グラフ操作 | トレースのコピー、オフセット、共通スタイルの適用 |

入力 CSV は元マクロが想定する装置出力形式を対象とします。任意の列構成の CSV を読み込む汎用ローダーではありません。LEET 一括読み込みの選択順は **LEET → LEET 微分 → LEIPS** です。Shift を押した読み込みでは LEIPS のみを対象とします。

UPS の IP 計算には、元マクロに記載された `IP = 21.22 − (Ecutoff − EVBM)` を使用します。バンドパスフィルターのエネルギーもマクロ内の定数です。解析時には測定条件・エネルギー基準・選択したフィット範囲を確認してください。結果の wave やグラフを残すには Igor の実験ファイルを保存します。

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

Igor 本体の回帰テストは [tests/VersaProbeTests.ipf](tests/VersaProbeTests.ipf) の `VPT_Run()` です。**使い捨ての実験**に `Macro_VersaProbe.ipf` とともに読み込み、コンパイルして実行します。合成 wave を使って CSV の末尾・ゼロ点・不正値、CasaXPS の名前衝突、フィット係数の分離、交点、ピーク位置、旧データの互換性と解析表の保持を確認します。実行前に作業中の実験を保存し、実測データの入った実験では実行しないでください。実機・実測データの検証状況は PR 本文で区別して記録します。


## 8.3.9 の互換性と安全性

**1 Igor 実験ファイルにつき1解析**という従来の運用を維持します。公開関数の名前と引数、`root:Macro_VP` の共通変数、従来の解析式は保持します。パネルを再度開いても保存済みの値や試料名を初期化しません。解析表も既存セルを保持し、編集した IP 用電圧列を解析時に上書きしません。新しい未入力セルは NaN とし、有限な X/Y の組だけをフィットに使います。

VBM とカットオフの係数は `coef_edge_VBM`・`coef_BG_VBM`・`coef_edge_Ecut`・`coef_BG_Ecut` に分け、元 wave とフィットの種類を Note に記録します。従来の `coef_edge`・`coef_BG` は最後に成功した結果として残します。旧 PXP 内の保存済み数値と図は変更しません。元 wave や種類を特定できない旧係数から交点を再計算する場合は、必要なエッジと背景を再フィットしてください。旧実験の共通変数からの IP 計算は維持し、新規解析では VBM・カットオフの計算済み状態を確認します。

CSV は全ブロックを検査してから数値 wave を作成します。末尾の空行がなくても最終領域を読み、正当な `(0,0)` を測定点として保持します。数値不正・非有限値・ヘッダーや点数不足は明示的なエラーです。再読込では一意の wave 名を使い、既存の数値 wave を上書きしません。装置の出力形式を仮定する点は従来どおりです。

クリップボードをコマンドとして実行する項目は標準メニューから外しました。従来の `ec()` は手動呼び出し用に残し、内容を表示して確認を受けてから実行します。測定 CSV、`data/`、`results/` は Git の除外対象です。匿名化してレビューしたテスト CSV だけを `tests/fixtures/` に置けます。

REELS の一次エネルギー 1000 eV、UPS の光子エネルギー 21.22 eV、バンドパスフィルターの定数とエネルギー軸の符号は、この修正では変更していません。測定条件との一致は解析時に確認してください。
