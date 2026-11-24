#!/bin/bash
set -e

# 0. 必要な環境変数があるか確認する（.env から渡される）
: "${DOMAIN_NAME:?DOMAIN_NAME is not set}"
: "${MYSQL_DATABASE:?MYSQL_DATABASE is not set}"
: "${MYSQL_USER:?MYSQL_USER is not set}"
: "${WP_TITLE:?WP_TITLE is not set}"
: "${WP_ADMIN_USER:?WP_ADMIN_USER is not set}"
: "${WP_ADMIN_EMAIL:?WP_ADMIN_EMAIL is not set}"
: "${WP_USER:?WP_USER is not set}"
: "${WP_USER_EMAIL:?WP_USER_EMAIL is not set}"

# 課題の要件：管理者名に admin / administrator を含めてはいけない
#   ${変数,,} は小文字にした値 → Admin や ADMIN も見つけられる
if [[ "${WP_ADMIN_USER,,}" == *admin* ]]; then
    echo "[entrypoint] ERROR: WP_ADMIN_USER must not contain 'admin'" >&2
    exit 1
fi

# 1. パスワードを secrets から読む
DB_PASSWORD=$(cat /run/secrets/db_password)
WP_ADMIN_PASSWORD=$(cat /run/secrets/wp_admin_password)
WP_USER_PASSWORD=$(cat /run/secrets/wp_user_password)

# 2. mariadb が接続を受け付けるまで待つ
#    2つのコンテナは同時に起動するので、mariadb の準備がまだのことがある
#    無限ループは禁止なので、最大 30 回（約 30 秒）で諦める
echo "[entrypoint] waiting for mariadb..."
for i in $(seq 1 30); do
    if mariadb-admin ping -h mariadb -u "$MYSQL_USER" -p"$DB_PASSWORD" > /dev/null 2>&1; then
        echo "[entrypoint] mariadb is ready"
        break
    fi
    if [ "$i" -eq 30 ]; then
        echo "[entrypoint] ERROR: mariadb did not respond" >&2
        exit 1
    fi
    sleep 1
done

# 3. 初回だけ WordPress を用意する
#    --allow-root : wp-cli は root での実行を嫌がるので、明示的に許可する
#                   （最後に chown で www-data のものにする）
#    3 つに分けて判定しているのは、途中で失敗しても次の起動で続きからやり直せるようにするため

# 3-a. WordPress 本体をダウンロードする（wp-load.php は本体に必ずあるファイル）
if [ ! -f /var/www/html/wp-load.php ]; then
    echo "[entrypoint] downloading WordPress"
    wp core download --allow-root
fi

# 3-b. wp-config.php を作る（DB の接続先などを書いた WordPress の設定ファイル）
#      --dbhost=mariadb:3306 : compose のサービス名で mariadb コンテナを指す
if [ ! -f /var/www/html/wp-config.php ]; then
    echo "[entrypoint] creating wp-config.php"
    wp config create --allow-root \
        --dbname="$MYSQL_DATABASE" \
        --dbuser="$MYSQL_USER" \
        --dbpass="$DB_PASSWORD" \
        --dbhost=mariadb:3306
    # WP-Cron（ページを開くたびに自分の URL へ裏で接続する仕組み）を止める
    #   コンテナの中では kemotoha.42.fr を名前解決できず、毎回約 8 秒待たされるため
    wp config set DISABLE_WP_CRON true --raw --allow-root
fi

# 3-c. インストールする（DB にテーブルを作り、管理者を登録する）
# 3-d. 2 人目のユーザーを作る（author：記事を書けるが、サイトの設定はできない）
if ! wp core is-installed --allow-root 2> /dev/null; then
    echo "[entrypoint] installing WordPress"
    wp core install --allow-root \
        --url="https://${DOMAIN_NAME}" \
        --title="$WP_TITLE" \
        --admin_user="$WP_ADMIN_USER" \
        --admin_password="$WP_ADMIN_PASSWORD" \
        --admin_email="$WP_ADMIN_EMAIL" \
        --skip-email
    wp user create --allow-root \
        "$WP_USER" "$WP_USER_EMAIL" \
        --role=author \
        --user_pass="$WP_USER_PASSWORD"
    echo "[entrypoint] WordPress installed"
fi

# 4. PHP は www-data ユーザーで動くので、ファイルを www-data のものにする
#    （プラグインの追加や画像のアップロードで WordPress 自身が書き込むため）
chown -R www-data:www-data /var/www/html

# 5. exec で php-fpm を起動する（PID 1 を渡す）
#    -F : フォアグラウンドで動かす。付けないとバックグラウンドに回って
#         このプロセスが終わり、コンテナも止まってしまう
exec php-fpm8.2 -F
