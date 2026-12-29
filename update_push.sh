#!/usr/bin/env bash
# update_push.sh — Mise à jour du README EleazarGit + commit/push,
# avec un listing des projets trié par catégorie.
#
# Usage :
#   ./update_push.sh           listing + mise à jour README + commit + push
#   ./update_push.sh --list    listing des projets seulement (aucune modification)
#   ./update_push.sh --dry-run listing + aperçu, sans modifier ni pousser
set -uo pipefail

REPO_DIR="/srv/Projects/webSite/EleazarGit"
FILENAME="$REPO_DIR/README.md"
WORDS_FILE="$REPO_DIR/words.txt"
PROJECTS_ROOT="/srv/Projects"
REGISTRY="/srv/Projects/webApp/HomeboxServer/dashboard/srvctl/projects.json"

# ── Couleurs (désactivées si pas un terminal ou NO_COLOR) ──────────────────
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  BOLD=$'\033[1m'; DIM=$'\033[2m'; RESET=$'\033[0m'
  CYAN=$'\033[36m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; MAGENTA=$'\033[35m'
else
  BOLD=""; DIM=""; RESET=""; CYAN=""; GREEN=""; YELLOW=""; RED=""; MAGENTA=""
fi

titre() {
  local texte="$1" ligne
  ligne=$(printf '─%.0s' $(seq 1 58))
  printf '\n%s╭%s╮%s\n' "$CYAN" "$ligne" "$RESET"
  printf '%s│%s  %s%-54s%s %s│%s\n' "$CYAN" "$RESET" "$BOLD" "$texte" "$RESET" "$CYAN" "$RESET"
  printf '%s╰%s╯%s\n' "$CYAN" "$ligne" "$RESET"
}
ok()   { printf '  %s✔%s %s\n' "$GREEN" "$RESET" "$1"; }
info() { printf '  %sℹ%s %s\n' "$CYAN" "$RESET" "$1"; }
warn() { printf '  %s⚠%s %s\n' "$YELLOW" "$RESET" "$1"; }
err()  { printf '  %s✘%s %s\n' "$RED" "$RESET" "$1" >&2; }

# ── Listing des projets, trié par catégorie ────────────────────────────────
# Catégories : dossiers webSite / webApp / autres de /srv/Projects,
# enrichis du port et du type du registre srvctl quand ils y figurent.
lister_projets() {
  titre "📁  Projets — par catégorie"
  python3 - "$PROJECTS_ROOT" "$REGISTRY" <<'PYEOF'
import json, os, subprocess, sys

root, registry_path = sys.argv[1], sys.argv[2]
registry = {}
try:
    data = json.load(open(registry_path))
    items = data if isinstance(data, list) else data.get("projects", data)
    if isinstance(items, dict):
        items = list(items.values())
    registry = {p.get("name"): p for p in items if isinstance(p, dict)}
except Exception:
    pass

categories = [("webSite", "🌐 Site web"), ("webApp", "📱 Appli"), ("autres", "📦 Autre")]
tty = sys.stdout.isatty() and not os.environ.get("NO_COLOR")
B, D, R, C = ("\033[1m", "\033[2m", "\033[0m", "\033[36m") if tty else ("", "", "", "")

total = 0
for folder, label in categories:
    path = os.path.join(root, folder)
    names = sorted(
        (n for n in os.listdir(path) if os.path.isdir(os.path.join(path, n))),
        key=str.lower,
    ) if os.path.isdir(path) else []
    total += len(names)
    print(f"\n  {B}{label}{R}  {D}({len(names)}){R}")
    print(f"  {D}{'Projet':<26} {'Port':<7} {'Type':<9} Git{R}")
    print(f"  {D}{'─' * 26} {'─' * 7} {'─' * 9} {'─' * 12}{R}")
    for name in names:
        info = registry.get(name, {})
        port = str(info.get("port") or "—")
        ptype = info.get("type") or "—"
        git_dir = os.path.join(path, name, ".git")
        if os.path.exists(git_dir):
            try:
                branch = subprocess.run(
                    ["git", "-C", os.path.join(path, name), "branch", "--show-current"],
                    capture_output=True, text=True, timeout=5,
                ).stdout.strip() or "détaché"
            except Exception:
                branch = "?"
            git = f"⎇ {branch}"
        else:
            git = "—"
        print(f"  {name:<26} {port:<7} {ptype:<9} {git}")
print(f"\n  {C}Total : {total} projets{R}")
PYEOF
}

MODE="complet"
case "${1:-}" in
  --list|list)    MODE="list" ;;
  --dry-run)      MODE="dry" ;;
  "")             ;;
  *) err "Option inconnue : $1 (utilise --list ou --dry-run)"; exit 2 ;;
esac

lister_projets
[[ "$MODE" == "list" ]] && exit 0

# ── Mise à jour du README ──────────────────────────────────────────────────
titre "📝  Mise à jour du README"
[[ -f "$FILENAME" ]]   || { err "Le fichier $FILENAME n'existe pas."; exit 1; }
[[ -f "$WORDS_FILE" ]] || { err "Le fichier $WORDS_FILE n'existe pas."; exit 1; }

mapfile -t WORDS < "$WORDS_FILE"
NUM_LINES=$(wc -l < "$FILENAME")
if (( NUM_LINES < 3 )); then
  err "Le fichier $FILENAME a moins de 3 lignes, impossible de supprimer les 3 dernières lignes."
  exit 1
fi

locale -a 2>/dev/null | grep -qi '^fr_FR' && export LC_TIME=fr_FR.UTF-8
DATE_FR=$(date '+%A %e %B %Y')
RANDOM_WORD=${WORDS[$RANDOM % ${#WORDS[@]}]}

if [[ "$MODE" == "dry" ]]; then
  info "Aperçu (dry-run) : aucune modification."
  info "Dernière mise à jour le $DATE_FR"
  info "🤖 Ce README.md est mis à jour avec $RANDOM_WORD."
  exit 0
fi

# Supprimer les 3 dernières lignes seulement si ce sont bien l'ancien pied
if tail -3 "$FILENAME" | grep -q "Dernière mise à jour le"; then
  sed -i '$d' "$FILENAME"; sed -i '$d' "$FILENAME"; sed -i '$d' "$FILENAME"
else
  warn "Pied de README inattendu : anciennes lignes conservées, ajout à la suite."
fi

{
  echo -n "Dernière mise à jour le "
  echo "$DATE_FR"
  echo ""
  echo "🤖 Ce README.md est mis à jour avec $RANDOM_WORD."
} >> "$FILENAME"
ok "README mis à jour : $DATE_FR, mot « $RANDOM_WORD »"

# ── Commit + push ──────────────────────────────────────────────────────────
titre "🚀  Git — commit et push"
cd "$REPO_DIR" || { err "Dossier introuvable : $REPO_DIR"; exit 1; }
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if [[ -n "$(git status --porcelain)" ]]; then
    info "Modifications détectées, commit et push en cours…"
    git add .
    git commit -m "Mise à jour automatique via script"
    if git push origin main; then
      ok "Push effectué sur origin/main."
    else
      err "Échec du push."
      exit 1
    fi
  else
    info "Aucune modification à commiter. Fin du script."
  fi
else
  warn "Ce répertoire n'est pas un dépôt Git valide. Aucune opération Git effectuée."
fi
printf '\n%s✨ Terminé.%s\n' "$MAGENTA" "$RESET"
