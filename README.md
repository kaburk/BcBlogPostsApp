# baserCMS 投稿アプリ (Flutter)

baserCMS の管理APIを利用して、モバイルから記事の一覧取得・新規投稿・編集を行うための Flutter アプリです。

## 主な機能

- ログイン (JWT 取得・セッション復元)
- 投稿一覧表示 (公開/下書き/公開予定のフィルタ)
- 新規投稿
- 既存投稿の編集
- アイキャッチ画像1枚の選択/撮影/圧縮/削除
- 下書きの自動保存 (600ms デバウンス) / 手動保存 / 復元
- 設定画面で API URL と投稿対象ブログを保存

## 技術スタック

- Flutter / Dart (SDK: ^3.12.0)
- 状態管理: flutter_riverpod
- 画面遷移: go_router
- API通信: http
- ローカル保存: shared_preferences
- 画像選択: image_picker
- 画像圧縮: flutter_image_compress

## 画面構成

- `/login`: ログイン画面
- `/settings`: 接続設定画面
- `/posts`: 投稿一覧画面
- `/posts/new`: 新規投稿/編集画面
- `/splash`: セッション復元中画面

## 前提条件

- Flutter が利用可能であること
- baserCMS 側で管理APIが利用可能であること
- 投稿先ブログコンテンツが作成済みであること

## セットアップ

1. 依存関係を取得

```bash
flutter pub get
```

2. 静的解析

```bash
flutter analyze
```

3. テスト実行

```bash
flutter test
```

4. アプリ起動

```bash
flutter run
```

## Android / iOS エミュレーターでの動作確認

### 0. 共通の事前チェック

```bash
flutter doctor -v
flutter pub get
flutter analyze
```

### 1. Android エミュレーターで確認

1. Android Emulator を起動

`emulator: command not found` の場合は、まずフルパスで実行します。

```bash
$HOME/Library/Android/sdk/emulator/emulator -list-avds
$HOME/Library/Android/sdk/emulator/emulator -avd <AVD名>
```

`emulator` コマンドを常用する場合は PATH を追加します。

```bash
echo 'export ANDROID_SDK_ROOT=$HOME/Library/Android/sdk' >> ~/.zshrc
echo 'export PATH=$PATH:$ANDROID_SDK_ROOT/emulator:$ANDROID_SDK_ROOT/platform-tools' >> ~/.zshrc
source ~/.zshrc
emulator -list-avds
```

2. デバイス認識を確認

```bash
flutter devices
```

3. アプリを起動

```bash
flutter run -d emulator-5554
```

`emulator-5554` は環境により異なるため、`flutter devices` の表示IDを使用してください。

4. 確認ポイント

- ログイン画面から「接続設定」を開いて API URL を設定できる
- 投稿一覧取得ができる
- 新規投稿、編集保存ができる
- 画像選択(ライブラリ/カメラ)後に保存できる

### 2. iOS シミュレーターで確認

1. iOS Simulator を起動

```bash
open -a Simulator
```

2. 利用可能デバイスを確認

```bash
xcrun simctl list devices available
flutter devices
```

3. アプリを起動

```bash
flutter run -d "iPhone 16"
```

`"iPhone 16"` は例です。`flutter devices` の表示名に合わせて指定してください。

4. 確認ポイント

- ログイン、投稿一覧、新規投稿、編集保存ができる
- ライブラリ選択から画像添付できる
- 画像付き編集時に保存処理が完了する

### 3. 実行中のデバッグ操作

`flutter run` 実行中は次のキー操作が使えます。

- `r`: Hot reload
- `R`: Hot restart
- `q`: 終了

### 4. よく使うログ確認コマンド

```bash
flutter logs
```

API の通信ログは `I/flutter` の `[API][GET]` / `[API][POST]` / `[API][PATCH]` を確認します。

### 5. エミュレーター確認時の注意

- Android エミュレーターの API URL は通常 `https://10.0.2.2`
- iOS シミュレーターの API URL は通常 `https://localhost` (環境により `https://127.0.0.1`)
- 一部環境では `/api` が 404 で `/baser/api` が有効です。本アプリは自動フォールバックします

## 初回利用フロー

1. ログイン画面で「接続設定」を開く
2. `baserCMS API URL` を入力して保存
3. ログインする
4. 必要に応じて設定画面で「投稿対象ブログ」を選択
5. 投稿一覧から「新規投稿」または既存投稿を開いて保存

## API URL 設定について

設定画面の `baserCMS API URL` は、サイトのベースURLを入力します。

例:

- iOS シミュレータ: `https://localhost`
- Android エミュレータ: `https://10.0.2.2`

アプリ内部で以下の候補に自動対応します。

- `/api/...`
- `/baser/api/...`

そのため、設定値には通常 `https://host` までを指定すれば動作します。

## 利用API (管理領域)

- ログイン: `POST /admin/baser-core/users/login.json`
- 現在ユーザー: `GET /admin/baser-core/users/view.json`
- 投稿一覧: `GET /admin/bc-blog/blog_posts.json`
- 新規投稿: `POST /admin/bc-blog/blog_posts.json`
- 投稿更新: `PATCH /admin/bc-blog/blog_posts/:id.json`
- ブログ一覧: `GET /admin/bc-blog/blog_contents.json`

備考:

- 一部環境で `multipart PATCH` が不安定なため、画像付き更新は失敗時に `POST + _method=PATCH` へフォールバックします。

## 画像投稿仕様

- アイキャッチ画像は1枚のみ扱います
- ライブラリ複数選択時は先頭1枚を採用します
- 圧縮形式は WebP (quality 80) です

## ローカル保存キー

- 認証トークン: `auth_token`
- リフレッシュトークン: `auth_refresh_token`
- ユーザー名: `auth_name`
- ユーザーID: `auth_user_id`
- API URL設定: `settings_base_url`
- 投稿対象ブログID: `settings_blog_content_id`
- 新規投稿下書き: `new_post_draft_v1`

## 権限設定

本プロジェクトでは以下の権限を使用します。

- Android
	- `CAMERA`
	- `READ_MEDIA_IMAGES`
	- `READ_EXTERNAL_STORAGE` (maxSdkVersion 32)
- iOS
	- `NSCameraUsageDescription`
	- `NSPhotoLibraryUsageDescription`
	- `NSPhotoLibraryAddUsageDescription`

## よくある問題

- `設定画面で baserCMS API URL を設定してください`
	- 設定画面でURL保存後、再実行してください
- TLS証明書エラー
	- 開発環境では `localhost / 127.0.0.1 / 10.0.2.2` のみ自己署名証明書フォールバック対象です
	- 必要なら `http` での接続も検討してください
- `ログインユーザーIDを取得できません`
	- 再ログインで解消する場合があります

## ディレクトリ概要

- `lib/screens`: 画面
- `lib/providers`: 状態管理
- `lib/services`: API通信、設定、画像、下書き
- `lib/models`: ドメインモデル
- `test`: テスト

## 参考画面（開発中のものです）
<img width="568" height="1084" alt="スクリーンショット 2026-06-25 10 21 21" src="https://github.com/user-attachments/assets/e01330bc-5fbe-4bfc-bc1d-feb0caaec49b" />
<img width="568" height="1084" alt="スクリーンショット 2026-06-25 10 25 28" src="https://github.com/user-attachments/assets/1f82b628-64b9-4fc3-a33d-4530d84a8cd1" />
<img width="568" height="1084" alt="スクリーンショット 2026-06-25 10 25 35" src="https://github.com/user-attachments/assets/d18bdeeb-1c39-4233-8081-ea52d0cf44dc" />
