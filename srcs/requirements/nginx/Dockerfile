FROM debian:bookworm

# nginx   : Web サーバー（HTTPS を受けて、ファイルを返す／PHP を wordpress に渡す）
# openssl : TLS の証明書と秘密鍵を作るのに使う（entrypoint.sh で起動時に作る）
RUN apt-get update && \
    apt-get install -y \
        nginx \
        openssl && \
    rm -rf /var/lib/apt/lists/*

# nginx のログをファイルではなく標準出力・標準エラーに出す
#   → docker logs nginx で見られるようになる
RUN ln -sf /dev/stdout /var/log/nginx/access.log && \
    ln -sf /dev/stderr /var/log/nginx/error.log

# サイトの設定：Debian 標準の default と同じ名前で置いて上書きする
COPY conf/default /etc/nginx/sites-available/default

COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# 外への入り口は 443 番（HTTPS）だけ
EXPOSE 443

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
