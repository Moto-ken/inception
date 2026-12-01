#!/bin/bash
set -e

# 0. 必要な環境変数があるか確認する（.env から渡される）
: "${DOMAIN_NAME:?DOMAIN_NAME is not set}"

# 証明書と秘密鍵の置き場所（conf/default の ssl_certificate と一致させる）
SSL_DIR=/etc/nginx/ssl
CERT="$SSL_DIR/inception.crt"
KEY="$SSL_DIR/inception.key"

# 1. 証明書がなければ作る（自己署名証明書）
#    ビルド時ではなく起動時に作る → 秘密鍵をイメージに焼き込まない
if [ ! -f "$CERT" ] || [ ! -f "$KEY" ]; then
    echo "[entrypoint] generating self-signed certificate for ${DOMAIN_NAME}"
    mkdir -p "$SSL_DIR"
    # req -x509         : 証明書の申請書ではなく、証明書そのものを作る（自分で署名する）
    # -nodes            : 秘密鍵にパスワードを付けない（付けると nginx 起動のたびに入力が必要になる）
    # -newkey rsa:2048  : 2048 ビットの RSA 鍵を新しく作る
    # -days 365         : 有効期限 1 年
    # -subj             : 証明書の名義（CN = ドメイン名）。付けないと対話で聞かれて止まる
    # -addext subjectAltName : 今のブラウザは CN ではなくこちらのドメイン名を見る
    openssl req -x509 -nodes \
        -newkey rsa:2048 \
        -days 365 \
        -keyout "$KEY" \
        -out "$CERT" \
        -subj "/C=JP/ST=Tokyo/O=42Tokyo/CN=${DOMAIN_NAME}" \
        -addext "subjectAltName=DNS:${DOMAIN_NAME}" \
        2> /dev/null
    # 秘密鍵は root だけが読めるようにする
    chmod 600 "$KEY"
fi

# 2. 設定ファイルの文法チェック（間違いがあればここで止まり、docker logs に理由が出る）
nginx -t

# 3. exec で nginx を起動する（PID 1 を渡す）
#    daemon off : バックグラウンドに回らず前面で動き続ける
#                 （付けないとこのプロセスが終わり、コンテナも止まってしまう）
exec nginx -g 'daemon off;'
