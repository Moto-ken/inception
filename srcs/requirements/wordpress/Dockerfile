FROM debian:bookworm

# php8.2-fpm   : PHP を実行するサーバー（nginx から頼まれて PHP を動かす）
# php8.2-cli   : コマンドラインの php（wp-cli を動かすのに必要）
# php8.2-mysql : PHP から MariaDB/MySQL につなぐための部品
# mariadb-client : mariadb-admin ping で DB の起動を待つのに使う
# curl, ca-certificates : wp-cli を HTTPS でダウンロードするのに使う
RUN apt-get update && \
    apt-get install -y \
        php8.2-fpm \
        php8.2-cli \
        php8.2-mysql \
        mariadb-client \
        curl \
        ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# wp-cli：WordPress をコマンドで操作するツール（ダウンロード・設定・インストール）
# バージョンを固定して、いつビルドしても同じものが入るようにする
RUN curl -fsSL -o /usr/local/bin/wp \
        https://github.com/wp-cli/wp-cli/releases/download/v2.11.0/wp-cli-2.11.0.phar && \
    chmod +x /usr/local/bin/wp

# php-fpm の pid ファイルの置き場所（mariadb の /run/mysqld と同じ理由）
RUN mkdir -p /run/php

# php-fpm の設定：9000 番ポートで待ち受ける
COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf

COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# WordPress のファイルを置く場所（ボリュームがかぶさる）
WORKDIR /var/www/html

EXPOSE 9000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
