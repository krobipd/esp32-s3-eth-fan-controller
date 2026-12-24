#!/usr/bin/env bash
# tools/release.sh — Release-Workflow für den ESP32-S3-ETH Fan Controller.
#
# Mechanische Schritte als Subcommands. Jeder STOPPT vor dem nächsten (gated) Schritt —
# nichts wird automatisch verkettet. FLASH ist ein eigener Schritt, NUR nach ausdrücklicher Freigabe.
#
#   build                        UI-Build + Host-Tests + Compile (grün = Voraussetzung für jeden Release)
#   prep    <version>            auf Feature-Branch: FW_VERSION bumpen, build, commit, push, PR öffnen
#   publish <version>            nach CI-grün: PR squash-mergen, main nachziehen (HEAD prüfen), Tag + GitHub-Release mit Image
#   flash   <version>            NUR nach „ja, flash": OTA-Flash des gebauten Images + Health-Check
#
# version = Semver x.y.z (FW_VERSION im .ino ist die EINZIGE Versionsquelle).
# Der Text für Commit, PR und Release ist der Abschnitt "## x.y.z" aus CHANGELOG.md (englisch). Fehlt er, bricht das Skript ab.
# Env:  COMMIT_FOOTER / PR_FOOTER (letzter Absatz von Commit bzw. PR-Text, optional) · FANCTL_DEVICE (OTA-Ziel, default fan-controller.local; fürs Flashen besser die IP setzen) · ARDUINO_CLI (Pfad zur arduino-cli).
set -euo pipefail
cd "$(dirname "$0")/.."

INO="fan_controller/fan_controller.ino"
FQBN="esp32:esp32:esp32s3:CDCOnBoot=cdc"
OUT="/tmp/fanctl-release"
BIN="$OUT/fan-controller.bin"   # gleicher Name in jedem Release, sonst zaehlt GitHub die Downloads nicht zusammen
DEVICE="${FANCTL_DEVICE:-fan-controller.local}"   # OTA-Ziel; fürs Flashen besser die IP setzen (mDNS löst nach Reboot langsam): FANCTL_DEVICE=10.x.x.x
# Reihenfolge: ausdrücklich gesetzt > arduino-cli im PATH > die der Arduino IDE auf macOS.
CLI="${ARDUINO_CLI:-$(command -v arduino-cli || echo "/Applications/Arduino IDE.app/Contents/Resources/app/lib/backend/resources/arduino-cli")}"

die()    { echo "FEHLER: $*" >&2; exit 1; }
vcode()  { grep -oE '#define FW_VERSION "[0-9]+\.[0-9]+\.[0-9]+"' "$INO" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+'; }
semver() { [[ "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "Version muss x.y.z sein: '$1'"; }

notes() {   # Abschnitt der Version aus CHANGELOG.md
  local t; t="$(awk -v v="## $1" '$0==v{a=1;next} /^## /{a=0} a' CHANGELOG.md | sed '/./,$!d')"
  [[ -n "$t" ]] || die "CHANGELOG.md hat keinen Abschnitt '## $1'"
  printf '%s\n' "$t"
}

do_build() {
  # Reihenfolge: UI zuerst erzeugen (die Testkette prueft, ob ui_asset.h dazu passt),
  # dann die ganze geraetelose Pruefung, erst danach compilieren.
  echo "== UI-Build =="            ; sh tools/build_ui.sh
  echo "== Testkette =="           ; bash tools/run_tests.sh
  echo "== Verhaltenstests =="     ; bash tools/test_mock.sh
  echo "== Compile ($FQBN) =="     ; rm -rf "$OUT"; "$CLI" compile --fqbn "$FQBN" --output-dir "$OUT" fan_controller
  mv "$OUT/fan_controller.ino.bin" "$BIN"   # arduino-cli benennt nach dem Sketch
  echo "OK build — Code-Version $(vcode) — Image $BIN"
}

do_prep() {
  local ver="${1:?Version fehlt (arg1)}" text; semver "$ver"
  text="$(notes "$ver")"
  local br; br="$(git branch --show-current)"
  [[ "$br" != "main" && -n "$br" ]] || die "Nicht von main releasen — erst Feature-Branch anlegen + Änderungen committen"
  # Ohne "sed -i": BSD-sed verlangt dort ein Suffix-Argument, GNU-sed hielte es für das Skript.
  sed -E "s/#define FW_VERSION \"[^\"]+\"/#define FW_VERSION \"$ver\"/" "$INO" > "$INO.tmp" && mv "$INO.tmp" "$INO"
  [[ "$(vcode)" == "$ver" ]] || die "Version-Bump fehlgeschlagen"
  do_build
  # Nur die Pfade committen, die zum Release gehoeren -- kein pauschales Hinzufuegen des
  # ganzen Arbeitsbaums. Das nahm sonst alles mit, was gerade danebenlag, und verliess sich
  # darauf, dass die Ignorier-Regeln lueckenlos sind. Ein Teil davon liegt in
  # .git/info/exclude, und die wandert NICHT mit dem Repo: in einem frischen Clone auf einem
  # anderen Rechner gaebe es diesen Schutz gar nicht.
  git add fan_controller ui tools tests docs .github README.md README.de.md CHANGELOG.md LICENSE .gitignore
  git status --short
  # Schon alles committet? Dann ist nur noch zu pushen.
  git diff --cached --quiet || git commit -m "v$ver" -m "$text" ${COMMIT_FOOTER:+-m "$COMMIT_FOOTER"}
  git push -u origin "$br"
  gh pr create --base main --title "v$ver" --body "$text${PR_FOOTER:+$'\n\n'$PR_FOOTER}"
  echo
  echo ">> PREP fertig. PR ist offen (Branch '$br'). Nächstes: CI grün abwarten + PR prüfen,"
  echo ">> dann:  bash tools/release.sh publish $ver"
}

do_publish() {
  local ver="${1:?Version fehlt (arg1)}" text; semver "$ver"
  text="$(notes "$ver")"
  local br; br="$(git branch --show-current)"
  [[ "$br" != "main" && -n "$br" ]] || die "publish vom Feature-Branch aus aufrufen (der gemergt werden soll)"
  local pr; pr="$(gh pr view "$br" --json number -q .number 2>/dev/null)" || die "Kein PR für Branch '$br'"
  gh pr checks "$pr" >/dev/null || die "CI für PR #$pr nicht grün/komplett — Merge abgebrochen"
  [[ -f "$BIN" ]] || die "Kein Image ($BIN) — erst 'build' laufen lassen, es gehört ans Release"
  local before after; before="$(git rev-parse origin/main)"
  gh pr merge "$pr" --squash --admin --delete-branch
  git checkout main && git pull --ff-only origin main
  after="$(git rev-parse origin/main)"
  [[ "$before" != "$after" ]] || die "main-HEAD hat sich NICHT bewegt — Merge nicht erfolgt, KEIN Release"
  echo "main HEAD jetzt: $(git rev-parse --short HEAD)"
  (cd "$OUT" && sha256sum fan-controller.bin > SHA256SUMS.txt)
  gh release create "v$ver" --target main --title "Fan Controller $ver" --notes "$text" "$BIN" "$OUT/SHA256SUMS.txt"
  git branch -D "$br" 2>/dev/null || true; git remote prune origin >/dev/null 2>&1 || true
  echo
  echo ">> PUBLISH fertig: v$ver auf main + GitHub-Release (Tag auf $(git rev-parse --short HEAD))."
  echo ">> FLASHEN ist ein eigener, freizugebender Schritt — NUR nach 'ja, flash':"
  echo ">>   bash tools/release.sh flash $ver"
}

do_flash() {
  local ver="${1:?Version fehlt (arg1)}"; semver "$ver"
  [[ -f "$BIN" ]] || die "Kein Image ($BIN) — erst 'build' oder 'prep' laufen lassen"
  [[ "$(vcode)" == "$ver" ]] || echo "WARN: Code-Version $(vcode) ≠ $ver — flashe das gebaute Image $BIN"
  echo "== OTA-Flash v$ver -> $DEVICE =="
  # Seit v5.5.0 antwortet die Firmware auf abgelehnte Abbilder mit einem ECHTEN Fehlercode
  # (400/413/500) statt mit "200 OK" -- vorher meldete `curl -f` hier faelschlich Erfolg.
  # `-f` unterdrueckt allerdings den Antwortrumpf, also Status und Rumpf getrennt einsammeln,
  # damit der Grund der Ablehnung tatsaechlich im Terminal steht.
  local rumpf status
  rumpf="$(curl -sS --max-time "${FANCTL_OTA_MAX:-120}" -X POST --data-binary @"$BIN" \
       -H 'Content-Type: application/octet-stream' \
       -w '\n%{http_code}' "http://$DEVICE/ota")" || {
    # Das Geraet schliesst die Verbindung beim Neustart nicht immer, und seine Antwort traegt
    # keine Laenge: curl wartet dann bis zum Zeitlimit, obwohl das Abbild laengst angenommen ist
    # (24.12.2026). Mit bestaetigter Antwort geht es weiter, die Versionspruefung unten entscheidet.
    [[ "$rumpf" == *'"ok":true'* ]] || die "OTA-Upload: keine Antwort vom Geraet"
    echo "Antwort ist da, die Verbindung blieb offen — weiter mit der Pruefung."
  }
  status="${rumpf##*$'\n'}"
  rumpf="${rumpf%$'\n'*}"
  echo "$rumpf"
  [[ "$status" == "200" ]] || die "OTA abgelehnt (HTTP $status): $rumpf"
  echo "$rumpf" | grep -q '"ok":true' || die "OTA nicht bestaetigt: $rumpf"
  echo; echo "Gerät rebootet — warte auf Erreichbarkeit (per IP, mDNS löst langsam auf)..."
  local r=""
  for i in $(seq 1 24); do
    r="$(curl -fsS --max-time 4 "http://$DEVICE/api/status" 2>/dev/null || true)"
    [[ -n "$r" ]] && break
    sleep 5
  done
  [[ -n "$r" ]] || die "Gerät nach Flash nicht erreichbar — Status manuell prüfen (Anti-Brick rollt sonst nach 120s zurück)"
  echo "$r" | python3 -c 'import sys,json;d=json.load(sys.stdin);print("fw_version",d["fw_version"],"| ota_pending",d["ota_pending"],"| crash_streak",d["crash_streak"],"| safe_mode",d["safe_mode"],"| mqtt",d["mqtt_connected"],"| boot_count",d["boot_count"])'
  echo
  # Die Version MASCHINELL prüfen, nicht dem Auge überlassen: Genau hier lag die alte Falle —
  # das Skript meldete Erfolg, und ob wirklich die neue Firmware lief, stand nur in einer
  # Zeile, die jemand lesen musste.
  echo "$r" | VER="$ver" python3 -c "
import sys, json, os
d = json.load(sys.stdin)
soll = os.environ['VER']
if d.get('fw_version') != soll:
    sys.exit('FEHLER: Geraet meldet fw_version %s, erwartet %s — der Flash hat NICHT gegriffen.'
             % (d.get('fw_version'), soll))
if d.get('safe_mode'):
    sys.exit('FEHLER: Geraet ist im Safe-Mode (crash_streak %s).' % d.get('crash_streak'))
print('Version bestaetigt: v%s laeuft (Boot #%s), MQTT %s.'
      % (d['fw_version'], d['boot_count'], 'verbunden' if d.get('mqtt_connected') else 'GETRENNT'))
" || die "Health-Check nach dem Flash fehlgeschlagen"
  echo ">> Nach ~90s Health-Window sollte ota_pending false sein (Commit, kein Rollback) — ggf. /api/status erneut abrufen."
}

case "${1:-}" in
  build)   do_build ;;
  prep)    shift; do_prep    "$@" ;;
  publish) shift; do_publish "$@" ;;
  flash)   shift; do_flash   "$@" ;;
  *) echo "Usage: bash tools/release.sh {build | prep <ver> | publish <ver> | flash <ver>}"; exit 1 ;;
esac
