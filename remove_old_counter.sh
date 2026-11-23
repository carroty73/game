#!/bin/bash
# 옛 game 방문자 카운터를 정리한다(공용 카운터 counter.carroty.com으로 옮긴 뒤): sudo bash remove_old_counter.sh
# 1) systemd 서비스 game_counter를 끄고 등록을 지운다  2) game.carroty.com의 nginx /count 블록을 지운다(원본은 .bak-oldcounter로 백업)
# 숫자 파일(~/.local/share/game_counter/)은 지우지 않는다.
set -e
systemctl disable --now game_counter 2>/dev/null || true
rm -f /etc/systemd/system/game_counter.service
systemctl daemon-reload

CONF=/etc/nginx/sites-available/game.carroty.com
cp -n "$CONF" "$CONF.bak-oldcounter" || true
python3 - "$CONF" <<'PY'
import re, sys
path = sys.argv[1]
s = open(path, encoding="utf-8").read()
new = re.sub(r"    # 방문자 카운터\(counter\.py[^\n]*\n    location = /count \{[^}]*\}\n\n", "", s)
if new == s:
    print("지울 /count 블록이 없음:", path)
else:
    open(path, "w", encoding="utf-8").write(new)
    print("/count 블록 삭제:", path)
PY
nginx -t
systemctl reload nginx
systemctl is-active game_counter || true
echo "완료. 확인: curl -s -o /dev/null -w '%{http_code}' https://game.carroty.com/count (404면 정상)"
