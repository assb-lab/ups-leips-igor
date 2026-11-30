# UPS / LEIPS for Igor Pro

VersaProbe の測定データを解析する Igor Pro マクロの管理リポジトリです。UPS・LEIPS に加え、XPS、LEET、REELS、フェルミ端フィット、グラフ整形の処理を含みます。

**バージョン：8.3.8 ／ 対象：Igor Pro 8（64 bit）／ リポジトリ：Private**

既存の `Macro_VersaProbe_v8_3_8.ipf` を、内容を変更せず [Macro_VersaProbe.ipf](Macro_VersaProbe.ipf) として初期登録しました。構成と macOS の導入方法は [cv-analyzer](https://github.com/assb-lab/cv-analyzer) を参考にしています。取り込み元と SHA-256 は [初期登録の記録](docs/initial-import.md) に記載しています。

## 導入と起動

### macOS：エイリアスを作成する

```sh
git clone git@github.com:assb-lab/ups-leips-igor.git
cd ups-leips-igor
./scripts/install_igor_alias.sh
```

[導入スクリプト](scripts/install_igor_alias.sh) はリポジトリのソースを参照する Finder エイリアス `Macro_VersaProbe_v8_3_8.ipf` を、次の既存フォルダに作成します。

```text
~/Documents/WaveMetrics/Igor Pro 8 User Files/Igor Procedures
```

別の場所を使う場合は、`ULI_IGOR_PROCEDURES_DIR` 環境変数で指定できます。

```sh
ULI_IGOR_PROCEDURES_DIR="/path/to/Igor Procedures" ./scripts/install_igor_alias.sh
```

既存の `Macro_VersaProbe.ipf` と `Macro_VersaProbe_v<数字>_<数字>_<数字>.ipf` は、導入先の隣にある `ups-leips-igor-backups/<日時と識別子>/` にバックアップします。新しいエイリアスの作成と全対象のバックアップが成功してから置き換え、旧版の重複読み込みを防ぎます。同名のディレクトリがある場合は中止します。それ以外の名前のプロシージャは操作しません。

作成後は Igor Pro を再起動し、**Macros → Macro_VersaProbe_v8_3_8 → UPS_analysis** からパネルを開きます。コマンドラインからは `UPS_analysis_new()` で起動できます。エイリアスはこのチェックアウトを参照するため、リポジトリを移動した場合は再作成してください。

### プロシージャを直接開く

1. 同じマクロの旧版が読み込まれていないことを確認します。Igor Procedures に元ファイルがある場合は、先に上記スクリプトで導入するか、元ファイルを同フォルダの外へ退避してください。
2. Igor Pro の **File → Open File → Procedure** から `Macro_VersaProbe.ipf` を開き、コンパイルします。
3. **Macros → Macro_VersaProbe_v8_3_8 → UPS_analysis** を選択します。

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
- バージョンを更新する際は、ソース先頭の `// Macro versa Probe v8.3.8`、メニュー名、この README と変更履歴を揃えます。導入スクリプトは先頭コメントからバージョンを読み取ります。
- 他の PC では `git pull --ff-only` 後に導入スクリプトを再実行し、Igor Pro を再起動します。
- 測定データや Igor 実験ファイルはこのリポジトリの管理対象に含めません。

## 確認方法

```sh
bash -n scripts/install_igor_alias.sh
python3 -m unittest discover -s tests -v
```

自動チェックでは Finder をスタブに置き換え、一時フォルダでバックアップ・置換範囲・失敗時の既存ファイル保持を確認します。GitHub Actions でも同じチェックを実行します。Igor のコンパイル、実測 CSV の解析、実際の Finder エイリアス作成は別途実機で確認してください。今回の初期登録では元マクロの解析処理を変更していません。
