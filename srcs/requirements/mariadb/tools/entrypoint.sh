#!/bin/bash
set -e

# 0. 必要な環境変数があるか確認する（.env から渡される）
#    未設定なら、分かりやすいエラーを出してここで止まる
: "${MYSQL_DATABASE:?MYSQL_DATABASE is not set}"
: "${MYSQL_USER:?MYSQL_USER is not set}"

# 1. パスワードを secrets から読む
#    compose の secrets は /run/secrets/<secret名> というファイルとして見える
DB_ROOT_PASSWORD=$(cat /run/secrets/db_root_password)
DB_PASSWORD=$(cat /run/secrets/db_password)

# 2. /run/mysqld を用意する
#    pid ファイルとソケットの置き場所。コンテナには systemd がいないので自分で作る
mkdir -p /run/mysqld
chown mysql:mysql /run/mysqld

#    ボリュームの実体（ホストの /home/kemotoha/data/mariadb）は、
#    ホスト側のユーザーが所有者になっている。mysql ユーザーが書けるようにする
chown -R mysql:mysql /var/lib/mysql

# 3. 初回かどうか判定する
#    DB を作ると datadir に同名のディレクトリができる。なければ初回
if [ ! -d "/var/lib/mysql/${MYSQL_DATABASE}" ]; then
    echo "[entrypoint] first run: initializing database"

    # 3-a. システムテーブルを作る
    #      空のボリュームをマウントすると、イメージ内の初期データは見えなくなるため
    mariadb-install-db --user=mysql --datadir=/var/lib/mysql > /dev/null

    # 3-b. DB・ユーザー・root パスワードを設定する
    #      --bootstrap: SQL を実行したら終了する起動モード（ネットワークなし）
    #      DELETE ... User='': install-db が作る名前なしユーザー(''@localhost)を消す
    #        → 残っていると localhost からの wp_user ログインが匿名ユーザー扱いになり失敗する
    #      DROP DATABASE test: 誰でも触れるテスト用 DB を消す
    mariadbd --user=mysql --bootstrap << EOF
DELETE FROM mysql.global_priv WHERE User='';
DROP DATABASE IF EXISTS test;
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS \`${MYSQL_DATABASE}\`;
CREATE USER IF NOT EXISTS '${MYSQL_USER}'@'%' IDENTIFIED BY '${DB_PASSWORD}';
GRANT ALL PRIVILEGES ON \`${MYSQL_DATABASE}\`.* TO '${MYSQL_USER}'@'%';
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
FLUSH PRIVILEGES;
EOF

    echo "[entrypoint] initialization done"
fi

# 4. exec で MariaDB 本体を起動する（PID 1 を渡す）
#    exec でこのシェルが mariadbd に置き換わる → docker stop の SIGTERM が直接届く
exec mariadbd --user=mysql
