#!/usr/bin/env bash
set -Eeuo pipefail

# Interactive Docker/application operations manager.
# The script is intentionally self-contained so it can be used before or after
# the application implementation is added to this repository.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="${ENV_FILE:-$SCRIPT_DIR/.env}"
COMPOSE_FILE="${COMPOSE_FILE:-}"
PROJECT_NAME="${PROJECT_NAME:-changemanagement}"
DATA_DIR="${DATA_DIR:-$SCRIPT_DIR/.runtime-data}"
BACKUP_DIR="${BACKUP_DIR:-$SCRIPT_DIR/backups}"
APP_PORT_MIN="${APP_PORT_MIN:-18080}"
APP_PORT_MAX="${APP_PORT_MAX:-18180}"
APP_PORT="${APP_PORT:-}"

RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; BLUE=$'\033[34m'; RESET=$'\033[0m'

log() { printf '%s\n' "${BLUE}[manage]${RESET} $*"; }
ok() { printf '%s\n' "${GREEN}[ok]${RESET} $*"; }
warn() { printf '%s\n' "${YELLOW}[warning]${RESET} $*" >&2; }
die() { printf '%s\n' "${RED}[error]${RESET} $*" >&2; exit 1; }

require_cmd() { command -v "$1" >/dev/null 2>&1 || die "Required command not found: $1"; }

load_env() {
  [[ -f "$ENV_FILE" ]] || return 0
  # The env file is operator-controlled and must not be downloaded from an untrusted source.
  set -a
  # shellcheck disable=SC1090
  source "$ENV_FILE"
  set +a
  PROJECT_NAME="${PROJECT_NAME:-changemanagement}"
  DATA_DIR="${DATA_DIR:-$SCRIPT_DIR/.runtime-data}"
  BACKUP_DIR="${BACKUP_DIR:-$SCRIPT_DIR/backups}"
  APP_PORT_MIN="${APP_PORT_MIN:-18080}"
  APP_PORT_MAX="${APP_PORT_MAX:-18180}"
  APP_PORT="${APP_PORT:-}"
}

find_compose_file() {
  if [[ -n "$COMPOSE_FILE" && -f "$COMPOSE_FILE" ]]; then
    printf '%s\n' "$COMPOSE_FILE"
    return 0
  fi
  local candidate
  for candidate in "$SCRIPT_DIR/compose.yaml" "$SCRIPT_DIR/compose.yml" "$SCRIPT_DIR/docker-compose.yml"; do
    if [[ -f "$candidate" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

compose() {
  require_cmd docker
  local file
  file="$(find_compose_file)" || die "No Compose file found. Add compose.yaml, compose.yml, or docker-compose.yml."
  local -a compose_args=( -p "$PROJECT_NAME" -f "$file" )
  [[ -f "$ENV_FILE" ]] && compose_args+=( --env-file "$ENV_FILE" )
  docker compose "${compose_args[@]}" "$@"
}

ensure_dirs() { mkdir -p "$DATA_DIR" "$BACKUP_DIR"; }

is_number() { [[ "$1" =~ ^[0-9]+$ ]]; }

port_available() {
  local port="$1"
  if ! is_number "$port" || (( port < 1 || port > 65535 )); then return 1; fi
  if command -v nc >/dev/null 2>&1; then
    ! nc -z 127.0.0.1 "$port" >/dev/null 2>&1
  else
    ! (echo >/dev/tcp/127.0.0.1/"$port") >/dev/null 2>&1
  fi
}

choose_port() {
  load_env
  if [[ -n "$APP_PORT" ]]; then
    is_number "$APP_PORT" || die "APP_PORT must be numeric: $APP_PORT"
    port_available "$APP_PORT" || die "Configured APP_PORT is unavailable: $APP_PORT"
    printf '%s\n' "$APP_PORT"
    return 0
  fi
  local port
  for ((port=APP_PORT_MIN; port<=APP_PORT_MAX; port++)); do
    if port_available "$port"; then
      printf '%s\n' "$port"
      return 0
    fi
  done
  die "No available port in range ${APP_PORT_MIN}-${APP_PORT_MAX}."
}

write_env_value() {
  local key="$1" value="$2"
  [[ -f "$ENV_FILE" ]] || cp "$SCRIPT_DIR/.env.example" "$ENV_FILE"
  local tmp
  tmp="$(mktemp)"
  awk -v key="$key" -v value="$value" '
    BEGIN { found=0 }
    $0 ~ "^" key "=" { print key "=" value; found=1; next }
    { print }
    END { if (!found) print key "=" value }
  ' "$ENV_FILE" > "$tmp"
  mv "$tmp" "$ENV_FILE"
  chmod 600 "$ENV_FILE"
}

show_status() {
  load_env
  log "Project: $PROJECT_NAME"
  log "Environment file: $ENV_FILE"
  log "Data directory: $DATA_DIR"
  if file="$(find_compose_file 2>/dev/null)"; then log "Compose file: $file"; else warn "Compose file not found"; fi
  if command -v docker >/dev/null 2>&1; then
    if docker info >/dev/null 2>&1; then
      compose ps || true
    else
      warn "Docker daemon is not reachable"
    fi
  else
    warn "Docker is not installed or not on PATH"
  fi
}

start_app() {
  load_env; ensure_dirs
  local port
  port="$(choose_port)"
  write_env_value APP_PORT "$port"
  log "Starting on dynamically selected host port $port"
  compose up -d --remove-orphans
  ok "Application started: http://127.0.0.1:$port"
}

deploy_app() {
  load_env; ensure_dirs
  require_cmd docker
  local port
  port="$(choose_port)"
  write_env_value APP_PORT "$port"
  log "Building and deploying Docker application on host port $port"
  compose build
  compose up -d --remove-orphans
  ok "Application deployed: http://127.0.0.1:$port"
}

stop_app() { compose stop; ok "Application stopped"; }
restart_app() { stop_app; start_app; }
logs_app() { compose logs -f --tail="${LOG_LINES:-200}"; }
shell_app() { compose exec "${APP_SERVICE:-app}" sh; }

port_change() {
  load_env
  local new_port
  read -r -p "New host port (blank = choose dynamically): " new_port
  if [[ -z "$new_port" ]]; then
    new_port="$(APP_PORT= choose_port)"
  else
    is_number "$new_port" || die "Port must be numeric"
    port_available "$new_port" || die "Port is unavailable: $new_port"
  fi
  write_env_value APP_PORT "$new_port"
  ok "Saved APP_PORT=$new_port"
  read -r -p "Restart application now? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] && restart_app || log "Port takes effect on the next start/redeploy."
}

backup_data() {
  load_env; ensure_dirs
  local stamp archive
  stamp="$(date +%Y%m%d-%H%M%S)"
  archive="$BACKUP_DIR/${PROJECT_NAME}-${stamp}.tar.gz"
  tar -czf "$archive" -C "$(dirname "$DATA_DIR")" "$(basename "$DATA_DIR")"
  ok "Backup created: $archive"
}

git_update() {
  require_cmd git
  git -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1 || die "This directory is not a Git repository. Run the initial repository setup first."
  git -C "$SCRIPT_DIR" status --short
  read -r -p "Commit and push all tracked project artifacts to the configured origin? [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]] || { log "GitHub update cancelled"; return; }
  git -C "$SCRIPT_DIR" add -A
  git -C "$SCRIPT_DIR" diff --cached --check
  git -C "$SCRIPT_DIR" commit -m "Update change management application artifacts" || true
  git -C "$SCRIPT_DIR" push -u origin "$(git -C "$SCRIPT_DIR" branch --show-current)"
  ok "GitHub update complete"
}

confirm_danger() {
  local phrase="$1" message="$2" typed
  printf '%s\n' "${RED}DANGER: $message${RESET}"
  read -r -p "Type '$phrase' to continue: " typed
  [[ "$typed" == "$phrase" ]] || { warn "Cancelled"; return 1; }
}

delete_data() {
  load_env
  [[ "$DATA_DIR" != "/" && "$DATA_DIR" != "$SCRIPT_DIR" && "$DATA_DIR" != "$SCRIPT_DIR/" ]] || die "Refusing unsafe DATA_DIR: $DATA_DIR"
  [[ -d "$DATA_DIR" ]] || { warn "Data directory does not exist: $DATA_DIR"; return; }
  confirm_danger "DELETE DATA" "This permanently deletes application data under: $DATA_DIR" || return
  backup_data
  rm -rf -- "$DATA_DIR"
  ok "Application data deleted after backup"
}

delete_app() {
  confirm_danger "DELETE APP" "This removes the Docker Compose project containers and local images." || return
  compose down --remove-orphans --rmi local
  ok "Application containers and local project images deleted; persistent data was retained"
}

delete_both() {
  confirm_danger "DELETE EVERYTHING" "This removes the Docker project and permanently deletes its data." || return
  delete_app
  delete_data
}

init_repo() {
  require_cmd git
  git -C "$SCRIPT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1 && { warn "Git repository already initialized"; return; }
  git -C "$SCRIPT_DIR" init -b main
  git -C "$SCRIPT_DIR" remote add origin "${GITHUB_REMOTE:-https://github.com/nayyarl/changemanagement_r.git}"
  ok "Initialized Git repository with origin ${GITHUB_REMOTE:-https://github.com/nayyarl/changemanagement_r.git}"
  log "Review files and run GitHub update when authenticated."
}

menu() {
  while true; do
    printf '\n%s\n' "${BLUE}Change Management Operations${RESET}"
    printf '%s\n' \
      "1) Status" \
      "2) Deploy/build" \
      "3) Start" \
      "4) Stop" \
      "5) Restart" \
      "6) Logs" \
      "7) Open application shell" \
      "8) Change host port" \
      "9) Backup data" \
      "10) GitHub update (commit and push)" \
      "11) Initialize GitHub repository" \
      "12) Delete application only" \
      "13) Delete data only" \
      "14) Delete application and data" \
      "0) Exit"
    read -r -p "Choose an option: " choice
    case "$choice" in
      1) show_status ;; 2) deploy_app ;; 3) start_app ;; 4) stop_app ;; 5) restart_app ;; 6) logs_app ;; 7) shell_app ;; 8) port_change ;; 9) backup_data ;; 10) git_update ;; 11) init_repo ;; 12) delete_app ;; 13) delete_data ;; 14) delete_both ;; 0) exit 0 ;; *) warn "Invalid option" ;;
    esac
  done
}

load_env
case "${1:-menu}" in
  menu|interactive) menu ;;
  status) show_status ;;
  deploy) deploy_app ;;
  start) start_app ;;
  stop) stop_app ;;
  restart) restart_app ;;
  logs) logs_app ;;
  shell) shell_app ;;
  port) port_change ;;
  backup) backup_data ;;
  github-update) git_update ;;
  init-repo) init_repo ;;
  delete-app) delete_app ;;
  delete-data) delete_data ;;
  delete-both) delete_both ;;
  *) printf 'Usage: %s [menu|status|deploy|start|stop|restart|logs|shell|port|backup|github-update|init-repo|delete-app|delete-data|delete-both]\n' "$0"; exit 2 ;;
esac
