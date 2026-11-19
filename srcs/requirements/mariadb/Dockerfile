FROM debian:bookworm

RUN apt-get update && \
    apt-get install -y mariadb-server && \
    rm -rf /var/lib/apt/lists/*

# 設定ファイル：Debian 標準と同じ名前で置いて上書きする（bind-address=0.0.0.0 など）
COPY conf/50-server.cnf /etc/mysql/mariadb.conf.d/50-server.cnf

# 起動スクリプト：コピーして実行権限を付ける
COPY tools/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# 説明書き：このコンテナは 3306 番を使う（ポートを開ける効果はない）
EXPOSE 3306

# exec 形式（[ ]）で書く → sh を経由せず、スクリプトが直接 PID 1 で起動する
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
