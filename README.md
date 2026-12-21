# kokushiEX

## サービス概要

**国試exforPT** - 理学療法士国家試験のオンライン過去問練習サービス

### 主な機能

- **ゲスト受験**: ユーザー登録なしで過去問を受験可能
- **カスタム試験**: 年度別、午前/午後問題、タグ別で絞り込んだ試験を作成可能
- **詳細レポート**: ユーザー登録すると受験結果の詳細なレポートを確認可能
- **受験履歴**: 過去の受験結果を一覧表示し、成績推移を確認可能

## 技術スタック

- **Ruby**: 4.0.10
- **Rails**: 8.1.4.1
- **Database**: MySQL 8.4.3（開発環境）、PostgreSQL（本番環境）
- **Authentication**: Devise
- **Authorization**: Pundit
- **Rate Limiting**: Rack::Attack
- **定期実行**: Render Cron Job（`cleanup:guest_users`）
- **Frontend**: Hotwire（Turbo + Stimulus）、Tailwind CSS
- **Testing**: RSpec、FactoryBot、Capybara

## セキュリティ機能

このアプリケーションには、以下のセキュリティ対策が実装されています：

- **Content Security Policy (CSP)**: XSS攻撃対策
- **Pundit**: リソースベースの認可制御
- **Rack::Attack**: レート制限によるDoS/ブルートフォース攻撃対策
- **Strong Parameters**: Mass Assignment攻撃対策
- **Rails 8.1.4.1**: 最新のセキュリティパッチ適用済み

詳細は [CLAUDE.md](CLAUDE.md) を参照してください。

## セットアップ

### 前提条件

- Docker
- Docker Compose

### 初期セットアップ

```bash
# コンテナ起動
docker-compose up -d

# データベース作成
docker-compose exec web rails db:create

# マイグレーションと開発用シードデータ読み込み
docker-compose exec web rails db:prepare:development
```

### 既存の開発環境を Ruby 4.0 / Rails 8.1 へ更新する場合

既存の `gem_data` ボリュームには旧RubyでインストールしたGemが残っているため、イメージを再ビルドしてから新しいRubyで依存関係をインストールします。

```bash
docker compose build web
docker compose run --rm --no-deps web bundle install
docker compose up -d
docker compose exec web bundle exec rails db:prepare:development
```

`postgres_data` ボリュームに保存されたDBはそのまま利用できます。

### 開発サーバー起動

```bash
# Rails + Tailwind CSSウォッチャーを起動
docker-compose up

# または bin/dev を使用（コンテナ内で）
docker-compose exec web bin/dev
```

アプリケーションは http://localhost:3000 で起動します。

### 管理者ユーザー（開発環境）

シードデータで作成される開発環境専用の管理者アカウント：

```
Email: admin@example.com
Password: admin123
```

このアカウントは `db:prepare:development` で投入される開発用 seed です。本番環境には投入しないでください。

## Google OAuth ログイン

Google ログインをローカルまたは本番で有効にするには、Google Cloud Console で OAuth クライアントを作成します。

1. OAuth consent screen を設定する
   - アプリ名
   - サポートメール
   - プライバシーポリシー: `https://app.kokushiex.com/privacy_policy`
   - 利用規約: `https://app.kokushiex.com/terms_of_use`
2. Web application の OAuth クライアントを作成する
3. 承認済みリダイレクト URI を登録する
   - `http://localhost:3000/users/auth/google_oauth2/callback`
   - `https://app.kokushiex.com/users/auth/google_oauth2/callback`

Rails credentials には以下の形式で設定します。実値はコミットしないでください。

```yaml
google_oauth:
  client_id: your-google-client-id
  client_secret: your-google-client-secret
```

環境変数で設定する場合は、以下を使います。

```bash
GOOGLE_CLIENT_ID=your-google-client-id
GOOGLE_CLIENT_SECRET=your-google-client-secret
```

credentials が空の場合のみ環境変数へ fallback します。client id と client secret の両方が設定されている場合だけ Google ログインが有効になります。scope は `email, profile` のみで、追加の Google API 権限は使用しません。

credentials または環境変数を変更した場合は Rails を再起動してください。

## LINE Login

LINE ログインは `omniauth-line-v2` で OmniAuth provider `line` として扱います。ローカルまたは本番で有効にするには、LINE Developers Console で LINE Login channel を作成します。

1. LINE Developers Console で LINE Login channel を作成する
2. App types で Web app を有効にする
3. Callback URL を登録する
   - `http://localhost:3000/users/auth/line/callback`
   - `https://app.kokushiex.com/users/auth/line/callback`
4. scope は `profile openid email` を使用する
5. email を取得する場合は Email address permission を申請・承認する

Rails credentials には以下の key で設定します。実値はコミットしないでください。

```yaml
line_oauth:
  client_id:
  client_secret:
```

環境変数で設定する場合は、以下を使います。

```bash
LINE_CLIENT_ID=
LINE_CLIENT_SECRET=
```

credentials が空の場合のみ環境変数へ fallback します。client id と client secret の両方が設定されている場合だけ LINE ログインが有効になります。

LINE channel が Developing の場合は利用者が制限されます。本番公開前に Published 状態と callback URL を確認してください。Email address permission が未承認の場合、LINE から email が返らないため、未ログインでの新規登録と既存 email アカウントへの自動連携は失敗します。`omniauth-line-v2` は LINE の `/oauth2/v2.1/verify` で検証済みの ID token response を `extra.id_info` として返します。このアプリでは取得 email と `extra.id_info.email` が一致する場合に LINE email を利用します。ログイン済みユーザーの本人アカウントへの LINE 連携は既存 OAuth 共通基盤の仕様どおり扱います。

アプリ DB には LINE の access token、refresh token、raw_info は保存しません。

ローカルでの確認手順:

`.env` または Rails credentials に LINE credentials を設定してから起動します。`.env` を使う場合は以下のように設定し、実値をコミットしないでください。

```bash
LINE_CLIENT_ID=
LINE_CLIENT_SECRET=
```

```bash
docker-compose up -d
docker-compose exec web rails db:prepare:development
docker-compose exec web bin/dev
```

Rails credentials に設定済みの場合も、通常どおり `docker-compose up -d` で起動できます。

`http://localhost:3000/users/sign_in` を開き、`admin@example.com` / `admin123` で通常ログインできることを確認します。Google credentials 未設定時は Google ボタンが表示されず、設定後に Rails を再起動すると `Googleでログイン` が表示されます。LINE credentials 未設定時は LINE ボタンが表示されず、設定後に Rails を再起動すると `LINEでログイン` が表示されます。

## テスト

```bash
# 全テスト実行
docker-compose exec web bundle exec rspec

# 特定のテストファイル実行
docker-compose exec web bundle exec rspec spec/models/user_spec.rb

# カバレッジ付きで実行
docker-compose exec web COVERAGE=true bundle exec rspec
```

## コード品質チェック

```bash
# RuboCop実行
docker-compose exec web bundle exec rubocop

# RuboCop自動修正
docker-compose exec web bundle exec rubocop -a

# ERBファイルのLint
docker-compose exec web bundle exec erb_lint --lint-all
```

## データベース

### マイグレーション

```bash
docker-compose exec web rails db:migrate
```

### 環境別データ準備

```bash
# 本番環境向け: マイグレーション + 本番用シード
docker-compose exec web rails db:prepare:production

# 開発環境向け: マイグレーション + 本番用シード + 開発専用シード
docker-compose exec web rails db:prepare:development
```

本番に投入する試験・問題・選択肢・合格基準・タグの seed は `db/fixtures/production` に配置します。
開発用ユーザー、ダミー受験履歴、ダミー回答、スコアは `db/fixtures/development` にのみ配置します。
開発環境を初期化する場合は `db:prepare:development` を実行してください。

## エラー監視 (Sentry)

本番環境のエラー監視には Sentry を利用します。

1. [Sentry](https://sentry.io) でプロジェクトを作成し、DSN を取得する
2. `rails credentials:edit` を実行し、`sentry_dsn: <取得した DSN>` を追記する  
   （または暫定的に `SENTRY_DSN` 環境変数を設定する）
3. 必要に応じて `SENTRY_TRACES_SAMPLE_RATE` や `SENTRY_ENVIRONMENT` を環境変数で上書きする

DSN が設定されている環境（production / staging）で自動的に Sentry が初期化されます。

## 本番環境デプロイ

AWS（ECS on EC2）での最小構成デプロイ手順は以下を参照してください。

- `docs/aws-ecs-ec2-minimum-deploy.md`
- `docs/aws-identity-center-bootstrap.md`
- `docs/aws-operations-runbook.md`
- `infra/terraform/README.md`
- 構成: `web 1 + cron 1 + RDS + ALB + Cloudflare DNS + WAF`
- 注記: `docs/` と `infra/terraform/` 内には、AWS構成資料として Redis/Sidekiq 前提の記述が一部残っています（Render運用の現行構成とは別管理）。

### GitHub Actions (本番デプロイ)

- ワークフロー:
  - `.github/workflows/ci.yml`（CI: rspec / lint を並列実行）
  - `.github/workflows/reusable-ecs-deploy.yml`（共通）
  - `.github/workflows/deploy-prod.yml`（prod呼び出し）
- トリガー:
  - `workflow_dispatch`（手動実行のみ）
  - `deploy_ref` を指定して、任意ブランチ/タグのコミットをデプロイ可能
- 実行内容:
  - デプロイ開始時に ECS ASG を一時的に 2 台へスケールアウトし、終了時に元の台数へ戻す
  - 毎回 `db:migrate` を実行してからデプロイ
  - `run_seed=true` 指定時は `db:prepare:production` で本番用 seed も投入
- `production` Environment に設定する Secrets:
  - `AWS_ROLE_ARN`（GitHub OIDC で AssumeRole する IAM Role ARN）
- `production` Environment に設定する Variables:
  - `AWS_REGION`
  - `ECR_REPOSITORY`
  - `ECS_CLUSTER`
  - `ECS_ASG_NAME`
  - `ECS_WEB_SERVICE`
  - `ECS_WORKER_SERVICE`
  - `ECS_WEB_TASK_FAMILY`
  - `ECS_WORKER_TASK_FAMILY`
  - `ECS_WEB_CONTAINER_NAME`（任意、未設定時は `web`）
  - `ECS_WORKER_CONTAINER_NAME`（任意、未設定時は `worker`）

### 管理者ユーザー作成

```bash
ADMIN_EMAIL=your-admin@example.com ADMIN_PASSWORD=secure_password rails admin:create
```

### 環境変数

本番環境では以下の環境変数を設定してください：

- `RAILS_ENV`: `production`
- `SECRET_KEY_BASE`: Rails secret key
- `DATABASE_URL`: PostgreSQL接続URL
- その他のDevise/メール設定

## SEO・Google Search Console

- 正規URLは `https://app.kokushiex.com` に統一しています。
- `https://app.kokushiex.com/sitemap.xml` はトップ、年度選択、演習可能な年度別過去問を動的に配信し、`robots.txt` から参照します。
- 公開対象のHTMLページに固有のSEOタグを設定し、その他のHTMLページには `noindex` を設定します。

本番デプロイ後に、以下の手順で検索流入を確認します。

1. [Google Search Console](https://search.google.com/search-console/) で `kokushiex.com` のドメインプロパティを追加し、指定されたDNSレコードで所有権を確認する。
2. `https://app.kokushiex.com/robots.txt` と `https://app.kokushiex.com/sitemap.xml` がHTTP 200を返し、サイトマップ内のURLがHTTP 200を返すことを確認する。
3. サイトマップレポートから `https://app.kokushiex.com/sitemap.xml` を送信し、読み取り結果を確認する。
4. URL検査でトップページ、年度選択ページ、収録済み年度別ページの公開URLを検査し、クロール可否と正規URL、インデックス状況を確認する。
5. 検索パフォーマンスレポートで「理学療法士 国家試験 過去問」「理学療法士 国試 無料」などの検索クエリの表示回数、クリック数、CTRを継続的に確認する。

## レート制限運用方針（Render）

- 当面は Render の単一インスタンス運用を前提として、`Rack::Attack` の `cache_store` に `memory_store` を使用します。
- そのため、デプロイ/再起動でレート制限カウンタはリセットされます。
- 将来、以下のいずれかに該当した時点で Redis ベースの `cache_store` 再導入を検討します。
  - Web インスタンスを複数台にスケールアウトする
  - Puma ワーカーを複数化し、プロセス間でレート制限カウンタ共有が必要になる
  - レート制限の継続性（再起動後もカウンタ保持）が運用要件になる

## ActiveJob暫定運用ルール

- 現在の `config.active_job.queue_adapter` は `:async` です。
- 定期処理は Render Cron Job から `rake` / `rails runner` で実行する方針とし、常駐ワーカーは運用しません。
- 新規機能で `perform_later` を前提にする場合は、実装前に実行基盤（Redis/外部キュー導入を含む）を再設計してください。

## ライセンス

このプロジェクトは私的利用を目的としています。

## Google Analytics 4（GA4）

### 環境設定

- 本番用と検証用に別々の GA4 プロパティとウェブデータストリームを作成する。
- Render の Web サービスに本番用の `GA_MEASUREMENT_ID=G-XXXXXXXXXX` を設定する。再デプロイ後に有効になる。
- 開発時に確認する場合は、ローカルの `.env` に検証用の測定 ID を設定して Web サービスを再起動する。開発環境のイベントは DebugView 用のデバッグモードで送信される。未設定・不正な ID・Rails の test 環境では Google タグを読み込まない。
- 各ストリームの「拡張計測機能」を無効にする（自動イベントには実際の URL やフォーム情報が含まれる可能性があり、Turbo による重複計測も防ぐため）。
- Google シグナルと広告向けのデータ収集を無効にし、データの編集（メールアドレスの編集）も有効にする。
- OAuth の認証プロバイダーを不要な参照元として設定し、認証後の流入元の上書きを防ぐ。

### イベントとパラメータ

| イベント | 発火条件 | 追加パラメータ |
| --- | --- | --- |
| `page_view` | 初回表示・Turbo による画面遷移（キャッシュ復元を含む） | 画面種別に正規化した URL・タイトル・参照元 |
| `guest_cta_click` | トップの登録不要ボタンを押した時 | |
| `guest_login` | ゲストログイン成功 | |
| `sign_up` | メール・Google・LINE での新規会員登録成功 | `method` |
| `exam_start` | 年度別模試の問題画面を新規表示 | `exam_year` |
| `exam_complete` | 模試の採点・受験結果の保存成功 | `exam_year` |
| `mini_test_start` | 小テストの出題成功 | |
| `mini_test_complete` | 小テストの採点成功（Turbo Stream） | |

全イベントに `user_type`（`anonymous` / `guest` / `member`）を付与する。
URL のクエリ、実際の会員・受験 ID、入力値、回答、および任意の参照元 URL は送信しない。
既知の検索・SNS 参照元はホストのみ送信し、それ以外は共通の参照元に集約する。流入元を識別する場合は、例えば `?utm_source=line&utm_medium=social` を告知リンクに付与する。
`utm_source` は google / bing / yahoo / x / twitter / facebook / instagram / line / youtube、
`utm_medium` は organic / social / referral / email / cpc / paid_social の既知値のみを許可する。任意のキャンペーン名や個別の外部リンクは計測しない。

### レポート設定

1. GA4 の管理画面でイベントスコープのカスタムディメンション `user_type` と `exam_year` を登録する。
2. 「レポート > 集客 > トラフィック獲得」でセッションの参照元/メディア・アクティブユーザーを確認する。
3. 「探索 > ファネルデータ探索」で次の順序のファネルを作成し、ユーザー数・ステップ間の転換率を確認する。
   - ゲスト利用：`page_view`（ページがトップ） → `guest_cta_click` → `guest_login`
   - 会員登録：`page_view`（ページがトップ） → `sign_up`
   - 模試：`exam_start` → `exam_complete`
   - 小テスト：`mini_test_start` → `mini_test_complete`
   - 必要に応じて `user_type` で内訳を表示する。
4. 会員登録・模試完了・小テスト完了をキーイベントとして登録する（初回のイベント受信後）。
5. 検証用ストリームで Tag Assistant / DebugView を利用し、実際の操作で各イベントが一度ずつ受信されることを確認する。通常のログイン、登録失敗、採点失敗、戻る操作で成功イベントが重複しないことも確認する。
   ローカルの JavaScript テストは `node --test spec/javascript/analytics_test.mjs` で実行できる。
6. ブラウザのネットワークで GA4 の送信内容を確認し、クエリ・認証トークン・メールアドレス・氏名・回答・会員 ID が含まれないことを確認する。

GA4 のユーザー数はブラウザ等に基づく推計値で、DB の会員数とは異なる。
