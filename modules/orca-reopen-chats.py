"""閉じた Orca のチャットをすべてタブとして開き直す．

Orca の CLI には閉じたチャットを開く操作がないため，会話の記録を
プロファイルの DB から読み，ランタイムの RPC (agentSession.reveal) を
直接呼ぶ．reveal はタブを開くだけで，エージェントは次の送信まで起動しない．
"""

import argparse
import datetime
import json
import os
import socket
import sqlite3
import sys
import uuid


def rpc(meta, method, params):
    endpoint = next(
        t["endpoint"] for t in meta["transports"] if t["kind"] == "unix"
    )
    request_id = str(uuid.uuid4())
    request = {
        "id": request_id,
        "authToken": meta["authToken"],
        "method": method,
        "params": params,
    }
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(60)
        sock.connect(endpoint)
        sock.sendall((json.dumps(request) + "\n").encode())
        buffer = b""
        while True:
            chunk = sock.recv(65536)
            if not chunk:
                raise ConnectionError(f"{method}: connection closed")
            buffer += chunk
            while b"\n" in buffer:
                line, buffer = buffer.split(b"\n", 1)
                try:
                    response = json.loads(line)
                except ValueError:
                    continue
                if response.get("id") == request_id:
                    return response


def closed_sessions(data_dir):
    db = os.path.join(data_dir, "agent-session-domain.db")
    # orcad が書き込み中の DB なので読み取り専用で開く．
    with sqlite3.connect(f"file:{db}?mode=ro", uri=True) as conn:
        rows = conn.execute(
            """
            SELECT r.session_id,
                   json_extract(r.record_json, '$.location.workspaceId'),
                   json_extract(r.record_json, '$.conversationName'),
                   json_extract(r.record_json, '$.updatedAt')
            FROM agent_session_records AS r
            WHERE NOT EXISTS (
                SELECT 1 FROM agent_session_tabs AS t
                WHERE t.session_id = r.session_id
            )
            ORDER BY json_extract(r.record_json, '$.updatedAt')
            """
        ).fetchall()
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="list the chats without opening them",
    )
    parser.add_argument(
        "--include-missing",
        action="store_true",
        help="also try chats whose workspace directory no longer exists",
    )
    args = parser.parse_args()

    data_dir = os.environ.get("ORCA_USER_DATA_PATH") or os.path.expanduser(
        "~/.orca"
    )
    with open(os.path.join(data_dir, "orca-runtime.json")) as f:
        meta = json.load(f)

    opened = skipped = failed = 0
    for session_id, workspace_id, name, updated_at in closed_sessions(
        data_dir
    ):
        path = (workspace_id or "").split("::")[-1]
        when = datetime.datetime.fromtimestamp((updated_at or 0) / 1000)
        label = f"{when:%m-%d} {path} | {name or '(untitled)'}"
        if not os.path.isdir(path) and not args.include_missing:
            print(f"skip (workspace gone)  {label}")
            skipped += 1
            continue
        if args.dry_run:
            print(f"would open  {label}")
            continue
        response = rpc(meta, "agentSession.reveal", {"sessionId": session_id})
        result = (response or {}).get("result") or {}
        if response and response.get("ok") and result.get("ok", True):
            print(f"opened  {label}")
            opened += 1
        else:
            print(f"FAILED  {label}: {json.dumps(response)}", file=sys.stderr)
            failed += 1

    print(f"opened {opened}, skipped {skipped}, failed {failed}")
    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
