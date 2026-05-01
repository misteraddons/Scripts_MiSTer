#!/bin/bash

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# MiSTer Download Manager
# Console configurator for /media/fat/downloader.ini.

DISTRIBUTION_DB_URL="https://raw.githubusercontent.com/MiSTer-devel/Distribution_MiSTer/main/db.json.zip"
UNSTABLE_DB_URL="https://raw.githubusercontent.com/MiSTer-unstable-nightlies/Unstable_Folder_MiSTer/main/db_unstable_nightlies_folder.json"
UNSTABLE_MAIN_API_URL="https://api.github.com/repos/MiSTer-unstable-nightlies/Main_MiSTer/releases"
UNSTABLE_ALLOW_ALL_FILTER="!downloader-manager-never-match"

DOWNLOADER_INI="${DOWNLOADER_INI:-/media/fat/downloader.ini}"
FAT_ROOT="${FAT_ROOT:-/media/fat}"
DOWNLOADER_DROPIN_DIR_WAS_SET="${DOWNLOADER_DROPIN_DIR+x}"
DOWNLOADER_DROPIN_DIR="${DOWNLOADER_DROPIN_DIR:-${FAT_ROOT}/downloader}"
CACHE_DIR_WAS_SET="${CACHE_DIR+x}"
CACHE_DIR="${CACHE_DIR:-${FAT_ROOT}/Scripts/.config/downloader_manager}"
CACHE_CORES="${CACHE_DIR}/cores.tsv"
CACHE_MRAS="${CACHE_DIR}/mras.tsv"
CACHE_DBS="${CACHE_DIR}/databases.tsv"
CACHE_DB_SELECTION="${CACHE_DIR}/database_selection.tsv"
UNSTABLE_MAIN_SCRIPT_WAS_SET="${UNSTABLE_MAIN_SCRIPT+x}"
UNSTABLE_MAIN_SCRIPT="${UNSTABLE_MAIN_SCRIPT:-${FAT_ROOT}/Scripts/update_unstable_main.sh}"
UPDATER_SCRIPT_WAS_SET="${UPDATER_SCRIPT+x}"
UPDATER_SCRIPT="${UPDATER_SCRIPT:-${FAT_ROOT}/Scripts/update.sh}"
CACHE_SEED_BASE_URL="${CACHE_SEED_BASE_URL:-https://raw.githubusercontent.com/misteraddons/Scripts_MiSTer/master/downloader_manager_cache}"

declare -A CATEGORY_LABELS
declare -A CATEGORY_ENABLED
declare -A FEATURE_LABELS
declare -A FEATURE_TAGS
declare -A FEATURE_ENABLED
declare -A FEATURE_AVAILABLE
declare -A MISTERCDE_PROFILE_LABELS
declare -A MISTERCDE_PROFILE_SECTION
declare -A MISTERCDE_PROFILE_DB_URL
declare -A ADDON_LABELS
declare -A ADDON_URLS
declare -A ADDON_TARGETS
declare -A ADDON_ENABLED
declare -A ADDON_AVAILABLE
declare -A ADDON_NOTES

CATEGORY_ORDER=(arcade computer console other utility)
CATEGORY_LABELS[arcade]="Arcade cores"
CATEGORY_LABELS[computer]="Computer cores"
CATEGORY_LABELS[console]="Console cores"
CATEGORY_LABELS[other]="Other cores"
CATEGORY_LABELS[utility]="Utility cores"

FEATURE_ORDER=(cheats filters_video filters_audio bios docs readme extra_utilities alternatives mras handheld2p dual_sdram)
FEATURE_LABELS[cheats]="Cheats"
FEATURE_TAGS[cheats]="cheats"
FEATURE_LABELS[filters_video]="Video filters"
FEATURE_TAGS[filters_video]="filters_video"
FEATURE_LABELS[filters_audio]="Audio filters"
FEATURE_TAGS[filters_audio]="filters_audio"
FEATURE_LABELS[bios]="BIOS files"
FEATURE_TAGS[bios]="bios"
FEATURE_LABELS[docs]="Docs"
FEATURE_TAGS[docs]="docs"
FEATURE_LABELS[readme]="README files"
FEATURE_TAGS[readme]="readme"
FEATURE_LABELS[extra_utilities]="Extra utilities"
FEATURE_TAGS[extra_utilities]="extra-utilities"
FEATURE_LABELS[alternatives]="Arcade alternate MRAs"
FEATURE_TAGS[alternatives]="alternatives"
FEATURE_LABELS[mras]="Arcade MRA files"
FEATURE_TAGS[mras]="mra"
FEATURE_LABELS[handheld2p]="2P handheld cores"
FEATURE_TAGS[handheld2p]="handheld2p"
FEATURE_LABELS[dual_sdram]="Dual SDRAM cores (coming later)"
FEATURE_TAGS[dual_sdram]=""
FEATURE_AVAILABLE[dual_sdram]="false"

MISTERCDE_PROFILE_ORDER=(off v1_legacy v1_legacy_freeplay v1_2025 v1_2025_freeplay v1_2025_nomenu v1_2025_nomenu_freeplay v2 v2_freeplay v2_nomenu v2_nomenu_freeplay)
MISTERCDE_PROFILE_LABELS[off]="Off"
MISTERCDE_PROFILE_LABELS[v1_legacy]="MiSTercade V1 legacy"
MISTERCDE_PROFILE_SECTION[v1_legacy]="misteraddons/mistercade_mappings"
MISTERCDE_PROFILE_DB_URL[v1_legacy]="https://raw.githubusercontent.com/misteraddons/mistercade_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v1_legacy_freeplay]="MiSTercade V1 legacy freeplay"
MISTERCDE_PROFILE_SECTION[v1_legacy_freeplay]="misteraddons/mistercade_freeplay_mappings"
MISTERCDE_PROFILE_DB_URL[v1_legacy_freeplay]="https://raw.githubusercontent.com/misteraddons/mistercade_freeplay_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v1_2025]="MiSTercade V1 2025"
MISTERCDE_PROFILE_SECTION[v1_2025]="misteraddons/mistercade_v1_2025_mappings"
MISTERCDE_PROFILE_DB_URL[v1_2025]="https://raw.githubusercontent.com/misteraddons/mistercade_v1_2025_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v1_2025_freeplay]="MiSTercade V1 2025 freeplay"
MISTERCDE_PROFILE_SECTION[v1_2025_freeplay]="misteraddons/mistercade_v1_2025_freeplay_mappings"
MISTERCDE_PROFILE_DB_URL[v1_2025_freeplay]="https://raw.githubusercontent.com/misteraddons/mistercade_v1_2025_freeplay_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v1_2025_nomenu]="MiSTercade V1 2025 no-menu"
MISTERCDE_PROFILE_SECTION[v1_2025_nomenu]="misteraddons/mistercade_v1_2025_nomenu_mappings"
MISTERCDE_PROFILE_DB_URL[v1_2025_nomenu]="https://raw.githubusercontent.com/misteraddons/mistercade_v1_2025_nomenu_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v1_2025_nomenu_freeplay]="MiSTercade V1 2025 no-menu freeplay"
MISTERCDE_PROFILE_SECTION[v1_2025_nomenu_freeplay]="misteraddons/mistercade_v1_2025_nomenu_freeplay_mappings"
MISTERCDE_PROFILE_DB_URL[v1_2025_nomenu_freeplay]="https://raw.githubusercontent.com/misteraddons/mistercade_v1_2025_nomenu_freeplay_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v2]="MiSTercade V2"
MISTERCDE_PROFILE_SECTION[v2]="misteraddons/mistercade_v2_mappings"
MISTERCDE_PROFILE_DB_URL[v2]="https://raw.githubusercontent.com/misteraddons/mistercade_v2_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v2_freeplay]="MiSTercade V2 freeplay"
MISTERCDE_PROFILE_SECTION[v2_freeplay]="misteraddons/mistercade_v2_freeplay_mappings"
MISTERCDE_PROFILE_DB_URL[v2_freeplay]="https://raw.githubusercontent.com/misteraddons/mistercade_v2_freeplay_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v2_nomenu]="MiSTercade V2 no-menu"
MISTERCDE_PROFILE_SECTION[v2_nomenu]="misteraddons/mistercade_v2_nomenu_mappings"
MISTERCDE_PROFILE_DB_URL[v2_nomenu]="https://raw.githubusercontent.com/misteraddons/mistercade_v2_nomenu_mappings/db/db.json.zip"
MISTERCDE_PROFILE_LABELS[v2_nomenu_freeplay]="MiSTercade V2 no-menu freeplay"
MISTERCDE_PROFILE_SECTION[v2_nomenu_freeplay]="misteraddons/mistercade_v2_nomenu_freeplay_mappings"
MISTERCDE_PROFILE_DB_URL[v2_nomenu_freeplay]="https://raw.githubusercontent.com/misteraddons/mistercade_v2_nomenu_freeplay_mappings/db/db.json.zip"

ADDON_ORDER=(reflex_adapt_updater reflex_v1_updater prism_updater)
ADDON_LABELS[reflex_adapt_updater]="Reflex Adapt updater"
ADDON_URLS[reflex_adapt_updater]="https://raw.githubusercontent.com/misteraddons/firmware/main/reflex-adapt/v2.01/reflex_updater.sh"
ADDON_TARGETS[reflex_adapt_updater]="${FAT_ROOT}/Scripts/reflex_updater.sh"
ADDON_AVAILABLE[reflex_adapt_updater]="true"
ADDON_NOTES[reflex_adapt_updater]="Open-source Reflex Adapt updater."
ADDON_LABELS[reflex_v1_updater]="Reflex V1 updater"
ADDON_AVAILABLE[reflex_v1_updater]="false"
ADDON_NOTES[reflex_v1_updater]="Placeholder. Needs the first-party updater URL."
ADDON_LABELS[prism_updater]="Reflex Prism updater"
ADDON_AVAILABLE[prism_updater]="false"
ADDON_NOTES[prism_updater]="Placeholder. Needs the first-party updater flow."

CUSTOM_INCLUDE_TAGS=()
CUSTOM_EXCLUDE_TAGS=()
MISTERCDE_PROFILE_SELECTED="off"
UNSTABLE_CORES_ENABLED="false"
UNSTABLE_MAIN_HELPER_ENABLED="false"
GLOBAL_FILTER=""
DIRTY="false"
CORE_CACHE_LOADED="false"
CORE_COUNT=0
APPLY_INSTALLED_CORES="${APPLY_INSTALLED_CORES:-true}"
__backtitle="MiSTer Download Manager"
__nodialog="${__nodialog:-0}"
DIALOG_TTY="${DIALOG_TTY:-/dev/tty}"

CORE_SECTION=()
CORE_CATEGORY=()
CORE_TAG=()
CORE_NAME=()
CORE_PATH=()
CORE_TAGS=()
CORE_FILTERABLE=()
CORE_ENABLED=()
DB_ORDER=()
CONFIG_FILES=()

declare -A DB_URLS
declare -A DB_FILTERS
declare -A DB_HAS_CORES
declare -A DB_FILES
declare -A DB_INCLUDED
declare -A DB_REASON

usage() {
	echo "Usage: $0 [--ini /path/to/downloader.ini] [--fat-root /media/fat]"
}

while [ $# -gt 0 ]; do
	case "$1" in
		--ini)
			shift
			[ -z "${1:-}" ] && usage && exit 1
			DOWNLOADER_INI="$1"
			;;
		--fat-root)
			shift
			[ -z "${1:-}" ] && usage && exit 1
			FAT_ROOT="$1"
			if [ -z "$DOWNLOADER_DROPIN_DIR_WAS_SET" ]; then
				DOWNLOADER_DROPIN_DIR="${FAT_ROOT}/downloader"
			fi
			if [ -z "$UNSTABLE_MAIN_SCRIPT_WAS_SET" ]; then
				UNSTABLE_MAIN_SCRIPT="${FAT_ROOT}/Scripts/update_unstable_main.sh"
			fi
			if [ -z "$UPDATER_SCRIPT_WAS_SET" ]; then
				UPDATER_SCRIPT="${FAT_ROOT}/Scripts/update.sh"
			fi
			if [ -z "$CACHE_DIR_WAS_SET" ]; then
				CACHE_DIR="${FAT_ROOT}/Scripts/.config/downloader_manager"
				CACHE_CORES="${CACHE_DIR}/cores.tsv"
				CACHE_MRAS="${CACHE_DIR}/mras.tsv"
				CACHE_DBS="${CACHE_DIR}/databases.tsv"
				CACHE_DB_SELECTION="${CACHE_DIR}/database_selection.tsv"
			fi
			ADDON_TARGETS[reflex_adapt_updater]="${FAT_ROOT}/Scripts/reflex_updater.sh"
			;;
		--help|-h)
			usage
			exit 0
			;;
		*)
			echo "Unknown option: $1"
			usage
			exit 1
			;;
	esac
	shift
done

trim() {
	local value="$*"
	value="${value#"${value%%[![:space:]]*}"}"
	value="${value%"${value##*[![:space:]]}"}"
	printf '%s' "$value"
}

strip_quotes() {
	local value
	value="$(trim "$*")"
	case "$value" in
		\"*\") value="${value#\"}"; value="${value%\"}" ;;
		\'*\') value="${value#\'}"; value="${value%\'}" ;;
	esac
	printf '%s' "$value"
}

status_word() {
	if [ "$1" = "true" ]; then
		printf 'ON'
	else
		printf 'OFF'
	fi
}

pause() {
	echo
	printf 'Press enter to continue... '
	read -r _
}

command_exists() {
	command -v "$1" >/dev/null 2>&1
}

dialog_tty_available() {
	[ -n "${DIALOG_TTY:-}" ] && [ -c "$DIALOG_TTY" ] || return 1
	{ : > "$DIALOG_TTY"; } 2>/dev/null
}

dialog_ui_available() {
	[ "$__nodialog" = "1" ] && return 1
	command_exists dialog || return 1
	dialog_tty_available || [ -t 1 ] || [ -t 2 ]
}

run_dialog() {
	if dialog_tty_available; then
		"$@" > "$DIALOG_TTY"
	elif [ -t 1 ] || [ -t 2 ]; then
		"$@" 1>&2
	else
		return 1
	fi
}

capture_dialog() {
	if dialog_tty_available; then
		"$@" 2>&1 > "$DIALOG_TTY"
	elif [ -t 1 ] || [ -t 2 ]; then
		"$@" 3>&1 1>&2 2>&3
	else
		return 1
	fi
}

dialog_msg() {
	local message="$1"
	run_dialog dialog --backtitle "$__backtitle" --cr-wrap --no-collapse --msgbox "$message" 20 74
}

unstable_main_warning_text() {
	cat <<'EOF'
Warning: unstable main installs a nightly MiSTer binary.

This is useful for testing, but it can trip up users who later forget they are running nightly main builds. Bugs, regressions, and support advice may not match stable MiSTer main.

Only enable this if you are comfortable tracking nightly main builds.
EOF
}

confirm_unstable_main_dialog() {
	run_dialog dialog --backtitle "$__backtitle" --title "Enable Unstable Main?" --defaultno --yesno "$(unstable_main_warning_text)

Enable unstable main helper?" 15 74
}

confirm_unstable_main_console() {
	local answer
	echo
	unstable_main_warning_text
	echo
	printf 'Type YES to enable unstable main helper: '
	read -r answer
	[ "$answer" = "YES" ]
}

dialog_info() {
	local message="$1"
	run_dialog dialog --backtitle "$__backtitle" --infobox "\n$message" 5 60 || true
}

cache_progress() {
	local percent="$1"
	local message="$2"
	[ -n "${BUILD_CACHE_PROGRESS_FD:-}" ] || return 0
	{
		printf '%s\n' "$percent"
		printf 'XXX\n%s\nXXX\n' "$message"
	} >&"${BUILD_CACHE_PROGRESS_FD}" 2>/dev/null || true
}

close_dialog_screen() {
	dialog_ui_available || return 0
	run_dialog dialog --clear --backtitle "$__backtitle" --infobox "" 0 0 || true
	if dialog_tty_available; then
		clear > "$DIALOG_TTY"
	elif [ -t 1 ]; then
		clear
	fi
}

normalize_tag() {
	local tag="$1"
	tag="${tag#!}"
	tag="$(trim "$tag")"
	tag="${tag,,}"
	printf '%s' "$tag"
}

tag_is_valid() {
	local tag="$1"
	[ -n "$tag" ] || return 1
	case "$tag" in
		*[' 	']*) return 1 ;;
		'['*']') return 1 ;;
	esac
	return 0
}

contains_tag() {
	local needle="$1"
	shift
	local tag
	for tag in "$@"; do
		[ "$tag" = "$needle" ] && return 0
	done
	return 1
}

remove_tag_from_array() {
	local needle="$1"
	shift
	local tag
	for tag in "$@"; do
		[ "$tag" = "$needle" ] || printf '%s\n' "$tag"
	done
}

get_ini_value_from_file() {
	local file="$1"
	local section="$2"
	local key="$3"
	[ -f "$file" ] || return 1
	awk -v section="$section" -v key="$key" '
		function ltrim(s) { sub(/^[ \t\r\n]+/, "", s); return s }
		function rtrim(s) { sub(/[ \t\r\n]+$/, "", s); return s }
		function trim(s) { return rtrim(ltrim(s)) }
		function lower(s) { return tolower(s) }
		/^[ \t]*\[[^]]+\][ \t]*$/ {
			current = lower(trim($0))
			target = "[" lower(section) "]"
			in_section = (current == target)
			next
		}
		in_section {
			line = $0
			sub(/[;#].*$/, "", line)
			if (index(line, "=") == 0) next
			name = lower(trim(substr(line, 1, index(line, "=") - 1)))
			if (name == lower(key)) {
				print trim(substr(line, index(line, "=") + 1))
				exit
			}
		}
	' "$file"
}

get_ini_value() {
	get_ini_value_from_file "$DOWNLOADER_INI" "$1" "$2"
}

section_exists_in_file() {
	local file="$1"
	local section="$2"
	[ -f "$file" ] || return 1
	awk -v section="$section" '
		function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
		/^[ \t]*\[[^]]+\][ \t]*$/ {
			if (tolower(trim($0)) == "[" tolower(section) "]") found = 1
		}
		END { exit(found ? 0 : 1) }
	' "$file"
}

section_exists() {
	section_exists_in_file "$DOWNLOADER_INI" "$1"
}

config_file_is_hidden() {
	local base="${1##*/}"
	case "$base" in
		.*) return 0 ;;
	esac
	return 1
}

append_config_file_once() {
	local file="$1"
	local existing
	[ -f "$file" ] || return 0
	config_file_is_hidden "$file" && return 0
	for existing in "${CONFIG_FILES[@]}"; do
		[ "$existing" = "$file" ] && return 0
	done
	CONFIG_FILES+=("$file")
}

load_config_files() {
	local file
	CONFIG_FILES=()
	append_config_file_once "$DOWNLOADER_INI"
	if [ -d "$DOWNLOADER_DROPIN_DIR" ]; then
		for file in "$DOWNLOADER_DROPIN_DIR"/*.ini; do
			append_config_file_once "$file"
		done
	fi
	for file in "${FAT_ROOT}"/downloader_*.ini "${FAT_ROOT}"/*_downloader.ini; do
		[ "$file" = "$DOWNLOADER_INI" ] && continue
		append_config_file_once "$file"
	done
}

known_database_reason() {
	local section="$1"
	local lowered
	lowered="$(printf '%s' "$section" | tr '[:upper:]' '[:lower:]')"
	case "$lowered" in
		distribution_mister) echo "Official MiSTer core distribution"; return ;;
		jtcores|jotego|jtpremium) echo "Jotego arcade cores"; return ;;
		coin-opcollection/distribution-misterfpga) echo "Coin-Op Collection arcade cores"; return ;;
		agg23_db) echo "agg23 MiSTer cores"; return ;;
		unstable_nightlies_folder) echo "Unstable nightly cores"; return ;;
		names_txt|arcade_names_txt) echo "Name metadata, not core selection"; return ;;
		update_all_mister) echo "Update All support database"; return ;;
		mister_sam_files) echo "MiSTer SAM tool files"; return ;;
		bios_db|arcade_roms_db|arcade_offset_folder) echo "Support files, not core selection"; return ;;
		misteraddons/reflexadapt|misteraddons/mistercade*) echo "Input mappings/add-on files"; return ;;
		mikes11/yc_builds-mister) echo "Additional builds; opt in if wanted"; return ;;
	esac
	echo "Unknown database; opt in manually"
}

default_database_included() {
	local section="$1"
	local lowered
	lowered="$(printf '%s' "$section" | tr '[:upper:]' '[:lower:]')"
	case "$lowered" in
		distribution_mister|jtcores|jotego|jtpremium|coin-opcollection/distribution-misterfpga|agg23_db|unstable_nightlies_folder)
			return 0
			;;
	esac
	return 1
}

init_database_selection() {
	local section
	for section in "${DB_ORDER[@]}"; do
		DB_REASON[$section]="$(known_database_reason "$section")"
		if [ -z "${DB_INCLUDED[$section]+x}" ]; then
			if default_database_included "$section"; then
				DB_INCLUDED[$section]="true"
			else
				DB_INCLUDED[$section]="false"
			fi
		fi
	done
}

load_database_selection_file() {
	local section enabled
	DB_INCLUDED=()
	init_database_selection
	[ -f "$CACHE_DB_SELECTION" ] || return 0
	while IFS=$'\t' read -r section enabled; do
		[ -n "$section" ] || continue
		[ -n "${DB_URLS[$section]+x}" ] || continue
		case "$enabled" in
			true|false) DB_INCLUDED[$section]="$enabled" ;;
		esac
	done < "$CACHE_DB_SELECTION"
}

save_database_selection_file() {
	local section tmp
	mkdir -p "$CACHE_DIR" || return 1
	tmp="$(mktemp)"
	for section in "${DB_ORDER[@]}"; do
		printf '%s\t%s\n' "$section" "${DB_INCLUDED[$section]:-false}"
	done > "$tmp"
	mv "$tmp" "$CACHE_DB_SELECTION"
}

database_is_included() {
	local section="$1"
	[ "${DB_INCLUDED[$section]:-false}" = "true" ]
}

included_database_count() {
	local section count=0
	for section in "${DB_ORDER[@]}"; do
		database_is_included "$section" && count=$((count + 1))
	done
	printf '%s' "$count"
}

load_database_sections() {
	local file section url
	DB_ORDER=()
	DB_URLS=()
	DB_FILTERS=()
	DB_FILES=()

	load_config_files
	for file in "${CONFIG_FILES[@]}"; do
		[ -f "$file" ] || continue
		while IFS=$'\t' read -r section url; do
			[ -n "$section" ] || continue
			[ -z "${DB_URLS[$section]+x}" ] || continue
			url="$(strip_quotes "$url")"
			[ -n "$url" ] || continue
			DB_ORDER+=("$section")
			DB_URLS[$section]="$url"
			DB_FILTERS[$section]="$(strip_quotes "$(get_ini_value_from_file "$file" "$section" "filter")")"
			DB_FILES[$section]="$file"
		done < <(awk '
			function ltrim(s) { sub(/^[ \t\r\n]+/, "", s); return s }
			function rtrim(s) { sub(/[ \t\r\n]+$/, "", s); return s }
			function trim(s) { return rtrim(ltrim(s)) }
			/^[ \t]*\[[^]]+\][ \t]*$/ {
				current = trim($0)
				sub(/^\[/, "", current)
				sub(/\]$/, "", current)
				next
			}
			current != "" {
				line = $0
				sub(/[;#].*$/, "", line)
				if (index(line, "=") == 0) next
				key = tolower(trim(substr(line, 1, index(line, "=") - 1)))
				value = trim(substr(line, index(line, "=") + 1))
				if (key == "db_url") print current "\t" value
			}
		' "$file")
	done

	if [ -z "${DB_URLS[distribution_mister]+x}" ]; then
		DB_ORDER=(distribution_mister "${DB_ORDER[@]}")
		DB_URLS[distribution_mister]="$DISTRIBUTION_DB_URL"
		DB_FILTERS[distribution_mister]="$(strip_quotes "$(get_ini_value "distribution_mister" "filter")")"
		DB_FILES[distribution_mister]="$DOWNLOADER_INI"
	fi

	if [ "$UNSTABLE_CORES_ENABLED" = "true" ] && [ -z "${DB_URLS[unstable_nightlies_folder]+x}" ]; then
		DB_ORDER+=("unstable_nightlies_folder")
		DB_URLS[unstable_nightlies_folder]="$UNSTABLE_DB_URL"
		DB_FILTERS[unstable_nightlies_folder]="$(strip_quotes "$(get_ini_value "unstable_nightlies_folder" "filter")")"
		DB_FILES[unstable_nightlies_folder]="$DOWNLOADER_INI"
	fi
	init_database_selection
}

fetch_url_to_file() {
	local url="$1"
	local output="$2"
	local curl_ssl="${CURL_SSL:-}"
	local cacert rc
	if command -v curl >/dev/null 2>&1; then
		if [ -z "$curl_ssl" ]; then
			for cacert in "${FAT_ROOT}/Scripts/.config/downloader/cacert.pem" /etc/ssl/certs/cacert.pem; do
				if [ -s "$cacert" ]; then
					curl_ssl="--cacert $cacert"
					break
				fi
			done
		fi
		if curl ${curl_ssl:-} --silent --show-error -fL --connect-timeout 15 --max-time 180 --retry 3 --retry-delay 3 "$url" -o "$output"; then
			return 0
		fi
		rc=$?
		if [ -z "${CURL_SSL:-}" ]; then
			echo "  retrying without certificate verification"
			curl -k --silent --show-error -fL --connect-timeout 15 --max-time 180 --retry 3 --retry-delay 3 "$url" -o "$output"
			return $?
		fi
		return "$rc"
	else
		wget -q --no-check-certificate -O "$output" "$url"
	fi
}

extract_db_json() {
	local input="$1"
	local output="$2"
	if unzip -p "$input" > "$output" 2>/dev/null && grep -q '"files"' "$output" 2>/dev/null; then
		return 0
	fi
	cp "$input" "$output"
	grep -q '"files"' "$output" 2>/dev/null
}

safe_cache_name() {
	printf '%s' "$1" | sed 's/[^A-Za-z0-9._-]/_/g'
}

normalize_match_tag() {
	local tag="$1"
	tag="$(normalize_tag "$tag")"
	tag="${tag//-/}"
	tag="${tag//_/}"
	printf '%s' "$tag"
}

tag_list_has_match() {
	local tags="$1"
	local wanted
	local tag
	wanted="$(normalize_match_tag "$2")"
	for tag in $tags; do
		[ "$(normalize_match_tag "$tag")" = "$wanted" ] && return 0
	done
	return 1
}

infer_core_category() {
	local section="$1"
	local path="$2"
	local tags="$3"
	case "$path" in
		_Arcade/*|_arcade/*) echo "arcade"; return ;;
		_Computer/*|_computer/*) echo "computer"; return ;;
		_Console/*|_console/*) echo "console"; return ;;
		_Other/*|_other/*) echo "other"; return ;;
		_Utility/*|_utility/*) echo "utility"; return ;;
		_Unstable/*|_unstable/*) echo "unstable"; return ;;
	esac
	case "$section" in
		unstable_nightlies_folder) echo "unstable"; return ;;
	esac
	if tag_list_has_match "$tags" "arcade" || tag_list_has_match "$tags" "arcade-cores"; then
		echo "arcade"
	elif tag_list_has_match "$tags" "computer" || tag_list_has_match "$tags" "computer-cores"; then
		echo "computer"
	elif tag_list_has_match "$tags" "console" || tag_list_has_match "$tags" "console-cores"; then
		echo "console"
	elif tag_list_has_match "$tags" "utility" || tag_list_has_match "$tags" "service-cores" || tag_list_has_match "$tags" "menu"; then
		echo "utility"
	elif tag_list_has_match "$tags" "other" || tag_list_has_match "$tags" "other-cores"; then
		echo "other"
	else
		echo "uncategorized"
	fi
}

is_generic_core_tag() {
	case "$(normalize_match_tag "$1")" in
		arcade|arcadecores|computer|computercores|console|consolecores|other|othercores|utility|servicecores|cores|mra|rbf|essential|misterfirmware|linux|scripts|docs|readme|cheats|filters|filtersvideo|filtersaudio|allfilters|bios|games|alternatives|handheld2p|downloader|downloaderbin|downloaderlatest)
			return 0
			;;
	esac
	return 1
}

pick_primary_tag() {
	local tags="$1"
	local tag
	for tag in $tags; do
		if ! is_generic_core_tag "$tag"; then
			printf '%s' "$tag"
			return
		fi
	done
	for tag in $tags; do
		printf '%s' "$tag"
		return
	done
}

display_core_name() {
	local path="$1"
	local name
	name="${path##*/}"
	name="${name%.rbf}"
	name="$(printf '%s' "$name" | sed -E 's/_(unstable_)?20[0-9]{6}(_[A-Za-z0-9]+)?$//; s/_DualSDRAM$/ Dual SDRAM/; s/_/ /g')"
	printf '%s' "$name"
}

resolve_db_tags() {
	local raw_tags="$1"
	local tag_map="$2"
	local tags=()
	local tag mapped
	for tag in $raw_tags; do
		tag="$(trim "$tag")"
		[ -n "$tag" ] || continue
		case "$tag" in
			*[!0-9]*)
				tags+=("$tag")
				;;
			*)
				mapped="$(awk -F '\t' -v id="$tag" '$1 == id { print $2; exit }' "$tag_map" 2>/dev/null)"
				[ -n "$mapped" ] && tags+=("$mapped")
				;;
		esac
	done
	printf '%s' "${tags[*]}"
}

write_tag_map() {
	local json="$1"
	local tag_map="$2"
	local dict
	: > "$tag_map"
	dict="$(tr -d '\n\r' < "$json" | sed -n 's/.*"tag_dictionary"[[:space:]]*:[[:space:]]*{\([^}]*\)}.*/\1/p')"
	[ -n "$dict" ] || return 0
	printf '%s' "$dict" | tr ',' '\n' | sed -n 's/[[:space:]]*"\([^"]*\)"[[:space:]]*:[[:space:]]*\([0-9][0-9]*\).*/\2\t\1/p' > "$tag_map"
}

append_db_cores_to_cache() {
	local section="$1"
	local json="$2"
	local tag_map="$3"
	local path raw_tags tags primary category name filterable

	tr -d '\n\r' < "$json" | sed 's/},[[:space:]]*"/},\
"/g' | grep -i '\.rbf"' | while IFS= read -r line; do
		path="$(printf '%s\n' "$line" | sed -n 's/.*"files"[[:space:]]*:[[:space:]]*{[[:space:]]*"\([^"]*\.rbf\)".*/\1/p; t done; s/^[[:space:]]*"\([^"]*\.rbf\)".*/\1/p; :done')"
		[ -n "$path" ] || continue
		raw_tags="$(printf '%s\n' "$line" | sed -n 's/.*"tags"[[:space:]]*:[[:space:]]*\[\([^]]*\)\].*/\1/p' | tr -d '"' | tr ',' ' ')"
		tags="$(resolve_db_tags "$raw_tags" "$tag_map")"
		primary="$(pick_primary_tag "$tags")"
		filterable="yes"
		if [ -z "$primary" ]; then
			primary="$(normalize_tag "${path##*/}")"
			primary="${primary%.rbf}"
			filterable="no"
		fi
		category="$(infer_core_category "$section" "$path" "$tags")"
		name="$(display_core_name "$path")"
		printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$section" "$category" "$primary" "$name" "$path" "$tags" "$filterable" >> "$CACHE_CORES"
	done
}

effective_filter_for_section() {
	local section="$1"
	local filter="${DB_FILTERS[$section]}"
	if [ -z "$filter" ]; then
		filter="$GLOBAL_FILTER"
	else
		filter="${filter//\[mister\]/$GLOBAL_FILTER}"
		filter="${filter//\[MiSTer\]/$GLOBAL_FILTER}"
		filter="${filter//\[MISTER\]/$GLOBAL_FILTER}"
	fi
	printf '%s' "$filter"
}

filter_term_matches_core() {
	local term="$1"
	local category="$2"
	local primary="$3"
	local tags="$4"
	local wanted
	wanted="$(normalize_match_tag "$term")"
	[ -n "$wanted" ] || return 1
	[ "$wanted" = "$(normalize_match_tag "$category")" ] && return 0
	[ "$wanted" = "$(normalize_match_tag "$primary")" ] && return 0
	tag_list_has_match "$tags" "$term"
}

core_enabled_by_existing_filter() {
	local section="$1"
	local category="$2"
	local primary="$3"
	local tags="$4"
	local filter terms term clean has_positive matched_positive
	filter="$(effective_filter_for_section "$section")"
	[ -z "$filter" ] && return 0

	# shellcheck disable=SC2206
	terms=($filter)
	has_positive="false"
	matched_positive="false"
	for term in "${terms[@]}"; do
		case "$term" in
			\[*\]) continue ;;
			!*) ;;
			*)
				has_positive="true"
				if filter_term_matches_core "$term" "$category" "$primary" "$tags"; then
					matched_positive="true"
				fi
				;;
		esac
	done
	if [ "$has_positive" = "true" ] && [ "$matched_positive" != "true" ]; then
		return 1
	fi

	for term in "${terms[@]}"; do
		case "$term" in
			!*)
				clean="${term#!}"
				if filter_term_matches_core "$clean" "$category" "$primary" "$tags"; then
					return 1
				fi
				;;
		esac
	done
	return 0
}

load_core_cache() {
	local section category tag name path tags filterable filter term clean match_blob enabled
	local positives negatives wanted
	local -A FILTER_POSITIVE
	local -A FILTER_NEGATIVE
	CORE_COUNT=0
	CORE_SECTION=()
	CORE_CATEGORY=()
	CORE_TAG=()
	CORE_NAME=()
	CORE_PATH=()
	CORE_TAGS=()
	CORE_FILTERABLE=()
	CORE_ENABLED=()
	DB_HAS_CORES=()

	[ -f "$CACHE_CORES" ] || {
		CORE_CACHE_LOADED="false"
		return 1
	}

	load_database_sections
	for section in "${DB_ORDER[@]}"; do
		filter="$(effective_filter_for_section "$section")"
		FILTER_POSITIVE[$section]=""
		FILTER_NEGATIVE[$section]=""
		[ -n "$filter" ] || continue
		# shellcheck disable=SC2206
		for term in $filter; do
			case "$term" in
				\[*\]) continue ;;
				!*)
					clean="${term#!}"
					wanted="$(normalize_match_tag "$clean")"
					[ -n "$wanted" ] && FILTER_NEGATIVE[$section]="${FILTER_NEGATIVE[$section]} $wanted"
					;;
				*)
					wanted="$(normalize_match_tag "$term")"
					[ -n "$wanted" ] && FILTER_POSITIVE[$section]="${FILTER_POSITIVE[$section]} $wanted"
					;;
			esac
		done
	done

	while IFS=$'\t' read -r section category tag name path tags filterable; do
		[ -n "$section" ] || continue
		CORE_SECTION[$CORE_COUNT]="$section"
		CORE_CATEGORY[$CORE_COUNT]="$category"
		CORE_TAG[$CORE_COUNT]="$tag"
		CORE_NAME[$CORE_COUNT]="$name"
		CORE_PATH[$CORE_COUNT]="$path"
		CORE_TAGS[$CORE_COUNT]="$tags"
		CORE_FILTERABLE[$CORE_COUNT]="$filterable"
		DB_HAS_CORES[$section]="true"
		enabled="true"
		match_blob=" $(normalize_match_tag "$category $tag $tags") "
		positives="${FILTER_POSITIVE[$section]}"
		negatives="${FILTER_NEGATIVE[$section]}"
		if [ -n "$positives" ]; then
			enabled="false"
			for wanted in $positives; do
				case "$match_blob" in
					*" $wanted "*) enabled="true"; break ;;
				esac
			done
		fi
		for wanted in $negatives; do
			case "$match_blob" in
				*" $wanted "*) enabled="false"; break ;;
			esac
		done
		case "${path##*/}:$tag" in
			menu.rbf:*|*:menu) enabled="true" ;;
		esac
		CORE_ENABLED[$CORE_COUNT]="$enabled"
		CORE_COUNT=$((CORE_COUNT + 1))
	done < "$CACHE_CORES"

	CORE_CACHE_LOADED="true"
	return 0
}

build_core_cache() {
	local tmp section url name raw json tag_map count db_count included_total processed percent
	mkdir -p "$CACHE_DIR" || {
		echo "Cannot create $CACHE_DIR"
		return 1
	}
	: > "$CACHE_CORES"
	: > "$CACHE_DBS"
	tmp="$(mktemp -d)"

	cache_progress 0 "Reading Downloader database list..."
	load_database_sections
	included_total="$(included_database_count)"
	db_count=0
	processed=0
	if [ "$included_total" -eq 0 ]; then
		echo "No databases are included for the core manager cache."
		cache_progress 100 "No databases selected."
	fi
	for section in "${DB_ORDER[@]}"; do
		if ! database_is_included "$section"; then
			echo "Skipping $section"
			echo "  ${DB_REASON[$section]}"
			continue
		fi
		processed=$((processed + 1))
		url="${DB_URLS[$section]}"
		[ -n "$url" ] || continue
		name="$(safe_cache_name "$section")"
		raw="${tmp}/${name}.raw"
		json="${CACHE_DIR}/${name}.json"
		tag_map="${tmp}/${name}.tags"
		percent=$(( (processed - 1) * 100 / included_total ))
		cache_progress "$percent" "Fetching ${processed}/${included_total}: ${section}"
		echo "Fetching [$processed/$included_total] $section"
		if ! fetch_url_to_file "$url" "$raw"; then
			echo "  failed: $url"
			percent=$(( processed * 100 / included_total ))
			cache_progress "$percent" "Failed ${processed}/${included_total}: ${section}"
			continue
		fi
		cache_progress "$percent" "Parsing ${processed}/${included_total}: ${section}"
		if ! extract_db_json "$raw" "$json"; then
			echo "  not a Downloader DB: $url"
			percent=$(( processed * 100 / included_total ))
			cache_progress "$percent" "Skipped ${processed}/${included_total}: ${section}"
			continue
		fi
		write_tag_map "$json" "$tag_map"
		append_db_cores_to_cache "$section" "$json" "$tag_map"
		printf '%s\t%s\n' "$section" "$url" >> "$CACHE_DBS"
		db_count=$((db_count + 1))
		percent=$(( processed * 100 / included_total ))
		cache_progress "$percent" "Cached ${processed}/${included_total}: ${section}"
	done
	cache_progress 98 "Indexing installed Arcade MRAs..."
	build_mra_cache || true
	rm -rf "$tmp"
	count="$(wc -l < "$CACHE_CORES" | tr -d ' ')"
	echo
	echo "Cached $count core entries from $db_count database(s)."
	if [ -f "$CACHE_MRAS" ]; then
		echo "Indexed $(wc -l < "$CACHE_MRAS" | tr -d ' ') installed Arcade MRA link(s)."
	fi
	cache_progress 100 "Cached $count core entries from $db_count database(s)."
	load_core_cache
	DIRTY="true"
}

validate_seed_core_cache() {
	local file="$1"
	[ -s "$file" ] || return 1
	awk -F '\t' 'NF >= 7 { found = 1 } END { exit(found ? 0 : 1) }' "$file"
}

download_seed_cache() {
	local tmp file count mra_count
	mkdir -p "$CACHE_DIR" || {
		echo "Cannot create $CACHE_DIR"
		return 1
	}
	tmp="$(mktemp -d)"
	for file in cores.tsv databases.tsv; do
		echo "Fetching seed ${file}..."
		if ! fetch_url_to_file "${CACHE_SEED_BASE_URL}/${file}" "${tmp}/${file}"; then
			echo "  failed: ${CACHE_SEED_BASE_URL}/${file}"
			rm -rf "$tmp"
			return 1
		fi
	done
	if ! validate_seed_core_cache "${tmp}/cores.tsv"; then
		echo "Downloaded seed cores.tsv is not valid."
		rm -rf "$tmp"
		return 1
	fi
	echo "Fetching seed mras.tsv..."
	if ! fetch_url_to_file "${CACHE_SEED_BASE_URL}/mras.tsv" "${tmp}/mras.tsv"; then
		echo "  mras.tsv not available; continuing without seeded MRA links."
		: > "${tmp}/mras.tsv"
	fi
	for file in cores.tsv databases.tsv mras.tsv; do
		mv "${tmp}/${file}" "${CACHE_DIR}/${file}"
	done
	rm -rf "$tmp"
	load_database_sections
	load_database_selection_file
	load_core_cache || return 1
	count="$(wc -l < "$CACHE_CORES" | tr -d ' ')"
	mra_count=0
	[ -f "$CACHE_MRAS" ] && mra_count="$(wc -l < "$CACHE_MRAS" | tr -d ' ')"
	echo "Installed seed cache: $count core entries, $mra_count MRA link(s)."
	echo "Use local rebuild if you need the cache to exactly match this MiSTer's installed files."
	DIRTY="true"
}

set_ini_key_in_file() {
	local ini_file="$1"
	local section="$2"
	local key="$3"
	local value="$4"
	local tmp
	tmp="$(mktemp)"
	mkdir -p "$(dirname "$ini_file")" || return 1
	[ -f "$ini_file" ] || : > "$ini_file"

	awk -v section="$section" -v key="$key" -v value="$value" '
		function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
		function is_section(line) { return line ~ /^[ \t]*\[[^]]+\][ \t]*$/ }
		function section_name(line) {
			line = trim(line)
			sub(/^\[/, "", line)
			sub(/\]$/, "", line)
			return tolower(line)
		}
		function emit_key() {
			if (!key_done) {
				print key " = " value
				key_done = 1
			}
		}
		BEGIN { target = tolower(section); in_target = 0; saw_section = 0; key_done = 0 }
		{
			if (is_section($0)) {
				if (in_target) emit_key()
				in_target = (section_name($0) == target)
				if (in_target) saw_section = 1
				print
				next
			}

			if (in_target) {
				line = $0
				sub(/[;#].*$/, "", line)
				if (index(line, "=") > 0) {
					name = trim(substr(line, 1, index(line, "=") - 1))
					if (tolower(name) == tolower(key)) {
						emit_key()
						next
					}
				}
			}

			print
		}
		END {
			if (in_target) emit_key()
			if (!saw_section) {
				print ""
				print "[" section "]"
				print key " = " value
			}
		}
	' "$ini_file" > "$tmp" && mv "$tmp" "$ini_file"
}

set_ini_key() {
	set_ini_key_in_file "$DOWNLOADER_INI" "$1" "$2" "$3"
}

remove_ini_key_in_file() {
	local ini_file="$1"
	local section="$2"
	local key="$3"
	local tmp
	tmp="$(mktemp)"
	[ -f "$ini_file" ] || return 0

	awk -v section="$section" -v key="$key" '
		function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
		function is_section(line) { return line ~ /^[ \t]*\[[^]]+\][ \t]*$/ }
		function section_name(line) {
			line = trim(line)
			sub(/^\[/, "", line)
			sub(/\]$/, "", line)
			return tolower(line)
		}
		{
			if (is_section($0)) {
				in_target = (section_name($0) == tolower(section))
				print
				next
			}
			if (in_target) {
				line = $0
				sub(/[;#].*$/, "", line)
				if (index(line, "=") > 0) {
					name = trim(substr(line, 1, index(line, "=") - 1))
					if (tolower(name) == tolower(key)) next
				}
			}
			print
		}
	' "$ini_file" > "$tmp" && mv "$tmp" "$ini_file"
}

remove_ini_key() {
	remove_ini_key_in_file "$DOWNLOADER_INI" "$1" "$2"
}

remove_ini_section_in_file() {
	local ini_file="$1"
	local section="$2"
	local tmp
	tmp="$(mktemp)"
	[ -f "$ini_file" ] || return 0

	awk -v section="$section" '
		function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
		function is_section(line) { return line ~ /^[ \t]*\[[^]]+\][ \t]*$/ }
		function section_name(line) {
			line = trim(line)
			sub(/^\[/, "", line)
			sub(/\]$/, "", line)
			return tolower(line)
		}
		{
			if (is_section($0)) skip = (section_name($0) == tolower(section))
			if (!skip) print
		}
	' "$ini_file" > "$tmp" && mv "$tmp" "$ini_file"
}

remove_ini_section() {
	remove_ini_section_in_file "$DOWNLOADER_INI" "$1"
}

set_defaults() {
	local key
	for key in "${CATEGORY_ORDER[@]}"; do
		CATEGORY_ENABLED[$key]="true"
	done
	for key in "${FEATURE_ORDER[@]}"; do
		if [ "${FEATURE_AVAILABLE[$key]:-true}" = "false" ]; then
			FEATURE_ENABLED[$key]="false"
		else
			FEATURE_ENABLED[$key]="true"
		fi
	done
	CUSTOM_INCLUDE_TAGS=()
	CUSTOM_EXCLUDE_TAGS=()
	MISTERCDE_PROFILE_SELECTED="off"
	for key in "${ADDON_ORDER[@]}"; do
		ADDON_ENABLED[$key]="false"
	done
	UNSTABLE_CORES_ENABLED="false"
	UNSTABLE_MAIN_HELPER_ENABLED="false"
}

load_filter_state() {
	local filters filter terms term raw key feature_key known parse_categories
	filters=("$(strip_quotes "$(get_ini_value "mister" "filter")")")
	if [ ! -f "$CACHE_CORES" ]; then
		filters+=("$(strip_quotes "$(get_ini_value "distribution_mister" "filter")")")
	fi

	for filter in "${filters[@]}"; do
		[ -n "$filter" ] || continue
		parse_categories="false"
		[ "$filter" != "${filters[0]}" ] && parse_categories="true"

		# shellcheck disable=SC2206
		terms=($filter)
		for raw in "${terms[@]}"; do
			case "$raw" in \[*\]) continue ;; esac
			term="$(normalize_tag "$raw")"
			[ -z "$term" ] && continue
			known="false"

			if [ "${raw#!}" != "$raw" ]; then
				if [ "$parse_categories" = "true" ]; then
					for key in "${CATEGORY_ORDER[@]}"; do
						if [ "$term" = "$key" ]; then
							CATEGORY_ENABLED[$key]="false"
							known="true"
						fi
					done
				fi
				for feature_key in "${FEATURE_ORDER[@]}"; do
					if [ "$term" = "${FEATURE_TAGS[$feature_key]}" ]; then
						FEATURE_ENABLED[$feature_key]="false"
						known="true"
					fi
				done
				if [ "$known" = "false" ]; then
					CUSTOM_EXCLUDE_TAGS+=("$term")
				fi
			else
				if [ "$parse_categories" = "true" ]; then
					for key in "${CATEGORY_ORDER[@]}"; do
						[ "$term" = "$key" ] && known="true"
					done
				fi
				for feature_key in "${FEATURE_ORDER[@]}"; do
					[ "$term" = "${FEATURE_TAGS[$feature_key]}" ] && known="true"
				done
				if [ "$known" = "false" ] && [ "$filter" = "${filters[0]}" ]; then
					CUSTOM_INCLUDE_TAGS+=("$term")
				fi
			fi
		done
	done
}

mistercade_downloader_ini() {
	printf '%s/MiSTercade_downloader.ini' "$DOWNLOADER_DROPIN_DIR"
}

profile_for_mistercade_section() {
	local section="$1"
	local profile
	for profile in "${MISTERCDE_PROFILE_ORDER[@]}"; do
		[ "$profile" = "off" ] && continue
		if [ "$section" = "${MISTERCDE_PROFILE_SECTION[$profile]}" ]; then
			printf '%s' "$profile"
			return 0
		fi
	done
	return 1
}

load_mistercade_state() {
	local file section profile
	MISTERCDE_PROFILE_SELECTED="off"
	load_config_files
	for file in "${CONFIG_FILES[@]}"; do
		[ -f "$file" ] || continue
		while IFS= read -r section; do
			profile="$(profile_for_mistercade_section "$section" || true)"
			if [ -n "$profile" ]; then
				MISTERCDE_PROFILE_SELECTED="$profile"
				return
			fi
		done < <(awk '
			function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
			/^[ \t]*\[[^]]+\][ \t]*$/ {
				current = trim($0)
				sub(/^\[/, "", current)
				sub(/\]$/, "", current)
				print current
			}
		' "$file")
	done
}

managed_stamp_path() {
	printf '%s.downloader-manager' "$1"
}

disabled_path_for() {
	local file="$1"
	local disabled="${file}.disabled"
	local stamp
	if [ -e "$disabled" ]; then
		stamp="$(date +%Y%m%d_%H%M%S)"
		disabled="${file}.disabled.${stamp}"
	fi
	printf '%s' "$disabled"
}

disable_file_by_rename() {
	local file="$1"
	local disabled
	[ -e "$file" ] || return 0
	disabled="$(disabled_path_for "$file")"
	mv "$file" "$disabled"
	echo "Disabled: ${file#$FAT_ROOT/} -> ${disabled#$FAT_ROOT/}"
}

backup_file_if_present() {
	local file="$1"
	local stamp backup
	[ -f "$file" ] || return 0
	stamp="$(date +%Y%m%d_%H%M%S)"
	backup="${file}.bak.${stamp}"
	cp -p "$file" "$backup"
	echo "Backup: ${backup#$FAT_ROOT/}"
}

mistercade_file_is_known() {
	local file="$1"
	local profile section
	[ -f "$file" ] || return 1
	grep -q "Managed by downloader_manager.sh" "$file" 2>/dev/null && return 0
	for profile in "${MISTERCDE_PROFILE_ORDER[@]}"; do
		[ "$profile" = "off" ] && continue
		section="${MISTERCDE_PROFILE_SECTION[$profile]}"
		[ -n "$section" ] || continue
		section_exists_in_file "$file" "$section" && return 0
	done
	return 1
}

write_mistercade_downloader_file() {
	local profile="$MISTERCDE_PROFILE_SELECTED"
	local file section url tmp
	file="$(mistercade_downloader_ini)"

	if [ "$profile" = "off" ]; then
		mistercade_file_is_known "$file" && disable_file_by_rename "$file"
		return 0
	fi

	section="${MISTERCDE_PROFILE_SECTION[$profile]}"
	url="${MISTERCDE_PROFILE_DB_URL[$profile]}"
	[ -n "$section" ] && [ -n "$url" ] || return 0
	mkdir -p "$(dirname "$file")" || return 1
	tmp="$(mktemp)"
	{
		echo "; Managed by downloader_manager.sh"
		echo "; Drop-in database file for MiSTer Downloader."
		echo
		echo "[$section]"
		echo "db_url = $url"
	} > "$tmp"
	if [ -f "$file" ] && cmp -s "$tmp" "$file"; then
		rm -f "$tmp"
		return 0
	fi
	backup_file_if_present "$file"
	mv "$tmp" "$file"
	echo "Wrote: ${file#$FAT_ROOT/}"
}

load_file_addon_state() {
	local key target
	for key in "${ADDON_ORDER[@]}"; do
		ADDON_ENABLED[$key]="false"
		[ "${ADDON_AVAILABLE[$key]:-true}" = "false" ] && continue
		target="${ADDON_TARGETS[$key]}"
		[ -n "$target" ] && [ -f "$target" ] && ADDON_ENABLED[$key]="true"
	done
}

download_managed_addon() {
	local key="$1"
	local url="${ADDON_URLS[$key]}"
	local target="${ADDON_TARGETS[$key]}"
	local stamp tmp
	[ -n "$url" ] && [ -n "$target" ] || return 0
	mkdir -p "$(dirname "$target")" || return 1
	tmp="$(mktemp)"
	echo "Fetching ${ADDON_LABELS[$key]}"
	if ! fetch_url_to_file "$url" "$tmp"; then
		echo "  failed: $url"
		rm -f "$tmp"
		return 1
	fi
	backup_file_if_present "$target"
	mv "$tmp" "$target"
	case "$target" in
		*.sh) chmod +x "$target" ;;
	esac
	stamp="$(managed_stamp_path "$target")"
	echo "Managed by downloader_manager.sh" > "$stamp"
	echo "Wrote: ${target#$FAT_ROOT/}"
}

disable_managed_addon() {
	local key="$1"
	local target="${ADDON_TARGETS[$key]}"
	local stamp disabled_stamp
	[ -n "$target" ] || return 0
	stamp="$(managed_stamp_path "$target")"
	disable_file_by_rename "$target"
	[ -f "$stamp" ] || return 0
	disabled_stamp="$(disabled_path_for "$stamp")"
	mv "$stamp" "$disabled_stamp"
}

save_managed_addons() {
	local key
	write_mistercade_downloader_file || return 1
	for key in "${ADDON_ORDER[@]}"; do
		[ "${ADDON_AVAILABLE[$key]:-true}" = "false" ] && continue
		if [ "${ADDON_ENABLED[$key]}" = "true" ]; then
			download_managed_addon "$key" || return 1
		else
			disable_managed_addon "$key"
		fi
	done
}

load_state() {
	set_defaults
	load_filter_state
	load_mistercade_state
	load_file_addon_state

	if section_exists "unstable_nightlies_folder"; then
		UNSTABLE_CORES_ENABLED="true"
	fi
	if [ -f "$UNSTABLE_MAIN_SCRIPT" ] && grep -q "Managed by downloader_manager.sh" "$UNSTABLE_MAIN_SCRIPT" 2>/dev/null; then
		UNSTABLE_MAIN_HELPER_ENABLED="true"
	fi
	GLOBAL_FILTER="$(strip_quotes "$(get_ini_value "mister" "filter")")"
	load_database_sections
	load_database_selection_file
	load_core_cache >/dev/null 2>&1 || true
}

build_distribution_filter() {
	local terms=()
	local key tag
	for key in "${CATEGORY_ORDER[@]}"; do
		if [ "${CATEGORY_ENABLED[$key]}" = "false" ]; then
			terms+=("!$key")
		fi
	done
	for key in "${FEATURE_ORDER[@]}"; do
		[ -n "${FEATURE_TAGS[$key]}" ] || continue
		if [ "${FEATURE_ENABLED[$key]}" = "false" ]; then
			terms+=("!${FEATURE_TAGS[$key]}")
		fi
	done
	for tag in "${CUSTOM_EXCLUDE_TAGS[@]}"; do
		terms+=("!$tag")
	done
	for tag in "${CUSTOM_INCLUDE_TAGS[@]}"; do
		terms+=("$tag")
	done
	printf '%s' "${terms[*]}"
}

build_global_filter() {
	local terms=()
	local key tag
	for key in "${FEATURE_ORDER[@]}"; do
		[ -n "${FEATURE_TAGS[$key]}" ] || continue
		if [ "${FEATURE_ENABLED[$key]}" = "false" ]; then
			terms+=("!${FEATURE_TAGS[$key]}")
		fi
	done
	for tag in "${CUSTOM_EXCLUDE_TAGS[@]}"; do
		terms+=("!$tag")
	done
	for tag in "${CUSTOM_INCLUDE_TAGS[@]}"; do
		terms+=("$tag")
	done
	printf '%s' "${terms[*]}"
}

core_tag_already_listed() {
	local needle="$1"
	shift
	local tag
	for tag in "$@"; do
		[ "$tag" = "$needle" ] && return 0
	done
	return 1
}

build_section_core_filter() {
	local section="$1"
	local positives=()
	local total=0
	local enabled=0
	local i tag prefix global_filter
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_SECTION[$i]}" = "$section" ] || continue
		[ "${CORE_FILTERABLE[$i]}" = "yes" ] || continue
		total=$((total + 1))
		if [ "${CORE_ENABLED[$i]}" = "true" ]; then
			enabled=$((enabled + 1))
			tag="${CORE_TAG[$i]}"
			if ! core_tag_already_listed "$tag" "${positives[@]}"; then
				positives+=("$tag")
			fi
		fi
	done

	global_filter="$(build_global_filter)"
	if [ "$total" -eq 0 ]; then
		if [ "$section" = "unstable_nightlies_folder" ]; then
			printf '%s' "$UNSTABLE_ALLOW_ALL_FILTER"
		else
			printf '%s' "$global_filter"
		fi
		return
	fi
	if [ "$enabled" -eq "$total" ]; then
		if [ "$section" = "unstable_nightlies_folder" ]; then
			printf '%s' "$UNSTABLE_ALLOW_ALL_FILTER"
		else
			printf '%s' "$global_filter"
		fi
		return
	fi

	prefix=""
	[ -n "$global_filter" ] && prefix="[mister] "
	printf '%s%s' "$prefix" "${positives[*]}"
}

core_path_is_safe() {
	local path="$1"
	[ -n "$path" ] || return 1
	[ "${path#/}" = "$path" ] || return 1
	case "$path" in
		*../*|../*|*/..|..|menu.rbf|./menu.rbf) return 1 ;;
		*.rbf) return 0 ;;
	esac
	return 1
}

core_is_protected() {
	local index="$1"
	local path="${CORE_PATH[$index]}"
	local tag="${CORE_TAG[$index]}"
	local base="${path##*/}"
	[ "$base" = "menu.rbf" ] && return 0
	[ "$tag" = "menu" ] && return 0
	return 1
}

core_versionless_stem() {
	local name="$1"
	name="${name%.rbf}"
	printf '%s' "$name" | sed -E 's/_(unstable_)?20[0-9]{6}(_[A-Za-z0-9]+)?$//'
}

normalized_core_stem() {
	local value="$1"
	value="${value##*/}"
	value="${value%.bak}"
	value="${value%.rbf}"
	value="$(core_versionless_stem "$value")"
	normalize_match_tag "$value"
}

core_candidate_files() {
	local path="$1"
	local dir base stem
	core_path_is_safe "$path" || return 0
	dir="${path%/*}"
	base="${path##*/}"
	[ "$dir" = "$path" ] && dir="."
	stem="$(core_versionless_stem "$base")"

	(
		shopt -s nullglob
		if [ "$dir" = "." ]; then
			printf '%s\n' "${FAT_ROOT}/${base}"
			printf '%s\n' "${FAT_ROOT}/${stem}"_*.rbf
			printf '%s\n' "${FAT_ROOT}/${stem}.rbf"
		else
			printf '%s\n' "${FAT_ROOT}/${dir}/${base}"
			printf '%s\n' "${FAT_ROOT}/${dir}/${stem}"_*.rbf
			printf '%s\n' "${FAT_ROOT}/${dir}/${stem}.rbf"
		fi
	)
}

rename_disabled_core_file() {
	local file="$1"
	[ -f "$file" ] || return 1
	case "$file" in
		*.rbf) ;;
		*) return 1 ;;
	esac
	[ "${file##*/}" = "menu.rbf" ] && return 1
	[ -e "${file}.bak" ] && return 2
	mv "$file" "${file}.bak" || return 1
	echo "Disabled: ${file#$FAT_ROOT/} -> ${file#$FAT_ROOT/}.bak"
	return 0
}

restore_enabled_core_file() {
	local bak="$1"
	local file
	[ -f "$bak" ] || return 1
	case "$bak" in
		*.rbf.bak) ;;
		*) return 1 ;;
	esac
	file="${bak%.bak}"
	[ "${file##*/}" = "menu.rbf" ] && return 1
	[ -e "$file" ] && return 2
	mv "$bak" "$file" || return 1
	echo "Restored: ${bak#$FAT_ROOT/} -> ${file#$FAT_ROOT/}"
	return 0
}

mra_path_is_safe() {
	local path="$1"
	local lower
	[ -n "$path" ] || return 1
	[ "${path#/}" = "$path" ] || return 1
	case "$path" in
		*../*|../*|*/..|..) return 1 ;;
	esac
	lower="${path,,}"
	case "$lower" in
		_arcade/*.mra|_arcade/*.mra.bak) return 0 ;;
	esac
	return 1
}

extract_mra_rbf() {
	local file="$1"
	local line rbf
	line="$(grep -im1 '<rbf' "$file" 2>/dev/null || true)"
	[ -n "$line" ] || return 1
	rbf="$(printf '%s' "$line" | sed -n 's/.*<[Rr][Bb][Ff][^>]*>[[:space:]]*\([^<]*\)<\/[Rr][Bb][Ff]>.*/\1/p')"
	rbf="$(trim "$rbf")"
	[ -n "$rbf" ] || return 1
	normalized_core_stem "$rbf"
}

build_mra_cache() {
	local tmp file rel rbf
	mkdir -p "$CACHE_DIR" || return 1
	tmp="$(mktemp)"
	: > "$tmp"
	if [ -d "${FAT_ROOT}/_Arcade" ]; then
		while IFS=$'\t' read -r file rbf; do
			[ -n "$file" ] && [ -n "$rbf" ] || continue
			rel="${file#${FAT_ROOT}/}"
			mra_path_is_safe "$rel" || continue
			rbf="$(normalized_core_stem "$rbf")"
			[ -n "$rbf" ] || continue
			printf '%s\t%s\n' "$rbf" "$rel" >> "$tmp"
		done < <(
			find "${FAT_ROOT}/_Arcade" -type f \( -iname '*.mra' -o -iname '*.mra.bak' \) -exec awk '
				{
					if (seen[FILENAME]) next
					low = tolower($0)
					start = index(low, "<rbf")
					if (!start) next
					part = substr($0, start)
					lowpart = tolower(part)
					gt = index(part, ">")
					closepos = index(lowpart, "</rbf>")
					if (!gt || !closepos || closepos <= gt) next
					rbf = substr(part, gt + 1, closepos - gt - 1)
					gsub(/^[ \t\r\n]+|[ \t\r\n]+$/, "", rbf)
					if (rbf != "") print FILENAME "\t" rbf
					seen[FILENAME] = 1
				}
			' {} + 2>/dev/null
		)
	fi
	mv "$tmp" "$CACHE_MRAS"
}

mra_is_alternative() {
	local lower="${1,,}"
	case "$lower" in
		_arcade/_alternatives/*) return 0 ;;
	esac
	return 1
}

mra_allowed_by_features() {
	local rel="$1"
	[ "${FEATURE_ENABLED[mras]}" = "true" ] || return 1
	if mra_is_alternative "$rel" && [ "${FEATURE_ENABLED[alternatives]}" != "true" ]; then
		return 1
	fi
	return 0
}

rename_disabled_mra_file() {
	local file="$1"
	local rel="${file#${FAT_ROOT}/}"
	[ -f "$file" ] || return 1
	mra_path_is_safe "$rel" || return 1
	case "${file,,}" in
		*.mra) ;;
		*) return 1 ;;
	esac
	[ -e "${file}.bak" ] && return 2
	mv "$file" "${file}.bak" || return 1
	echo "Disabled MRA: ${file#$FAT_ROOT/} -> ${file#$FAT_ROOT/}.bak"
	return 0
}

restore_enabled_mra_file() {
	local bak="$1"
	local file rel
	[ -f "$bak" ] || return 1
	case "${bak,,}" in
		*.mra.bak) ;;
		*) return 1 ;;
	esac
	file="${bak%.bak}"
	rel="${file#${FAT_ROOT}/}"
	mra_path_is_safe "$rel" || return 1
	[ -e "$file" ] && return 2
	mv "$bak" "$file" || return 1
	echo "Restored MRA: ${bak#$FAT_ROOT/} -> ${file#$FAT_ROOT/}"
	return 0
}

apply_mra_feature_state() {
	local rbf rel file
	[ -f "$CACHE_MRAS" ] || build_mra_cache >/dev/null 2>&1 || return 0
	while IFS=$'\t' read -r rbf rel; do
		[ -n "$rel" ] || continue
		mra_path_is_safe "$rel" || continue
		file="${FAT_ROOT}/${rel}"
		if ! mra_allowed_by_features "$rel"; then
			case "${file,,}" in
				*.mra) rename_disabled_mra_file "$file" || true ;;
			esac
		fi
	done < "$CACHE_MRAS"
}

core_mra_key_matches() {
	local index="$1"
	local rbf="$2"
	local key tag stripped
	[ -n "$rbf" ] || return 1
	key="$(normalized_core_stem "${CORE_PATH[$index]}")"
	[ "$rbf" = "$key" ] && return 0
	key="$(normalize_match_tag "${CORE_NAME[$index]}")"
	[ "$rbf" = "$key" ] && return 0
	tag="$(normalize_match_tag "${CORE_TAG[$index]}")"
	[ "$rbf" = "$tag" ] && return 0
	stripped="${tag#arcade}"
	[ "$stripped" != "$tag" ] && [ "$rbf" = "$stripped" ] && return 0
	return 1
}

core_mra_keys_for_index() {
	local index="$1"
	local key tag stripped seen=""
	for key in "$(normalized_core_stem "${CORE_PATH[$index]}")" "$(normalize_match_tag "${CORE_NAME[$index]}")"; do
		[ -n "$key" ] || continue
		case " $seen " in *" $key "*) ;; *) seen="${seen} ${key}"; printf '%s\n' "$key" ;; esac
	done
	tag="$(normalize_match_tag "${CORE_TAG[$index]}")"
	if [ -n "$tag" ]; then
		case " $seen " in *" $tag "*) ;; *) seen="${seen} ${tag}"; printf '%s\n' "$tag" ;; esac
		stripped="${tag#arcade}"
		if [ "$stripped" != "$tag" ] && [ -n "$stripped" ]; then
			case " $seen " in *" $stripped "*) ;; *) printf '%s\n' "$stripped" ;; esac
		fi
	fi
}

apply_mra_link_state() {
	local i key rbf rel state file lower
	local -A MRA_CORE_STATE
	[ "${FEATURE_ENABLED[mras]}" = "true" ] || return 0
	[ -f "$CACHE_MRAS" ] || build_mra_cache >/dev/null 2>&1 || return 0
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_CATEGORY[$i]}" = "arcade" ] || continue
		while IFS= read -r key; do
			[ -n "$key" ] || continue
			if [ "${CORE_ENABLED[$i]}" = "false" ]; then
				MRA_CORE_STATE[$key]="false"
			elif [ "${MRA_CORE_STATE[$key]:-}" != "false" ]; then
				MRA_CORE_STATE[$key]="true"
			fi
		done < <(core_mra_keys_for_index "$i")
	done
	while IFS=$'\t' read -r rbf rel; do
		[ -n "$rbf" ] && [ -n "$rel" ] || continue
		state="${MRA_CORE_STATE[$rbf]:-}"
		[ -n "$state" ] || continue
		file="${FAT_ROOT}/${rel}"
		lower="${file,,}"
		if [ "$state" = "true" ]; then
			mra_allowed_by_features "$rel" || continue
			case "$lower" in
				*.mra.bak) restore_enabled_mra_file "$file" || true ;;
			esac
		else
			case "$lower" in
				*.mra) rename_disabled_mra_file "$file" || true ;;
			esac
		fi
	done < "$CACHE_MRAS"
}

apply_core_file_state() {
	local index="$1"
	local path="${CORE_PATH[$index]}"
	local enabled="${CORE_ENABLED[$index]}"
	local candidate
	core_is_protected "$index" && return 0
	core_path_is_safe "$path" || return 0

	if [ "$enabled" = "true" ]; then
		while IFS= read -r candidate; do
			restore_enabled_core_file "${candidate}.bak" || true
		done < <(core_candidate_files "$path")
	else
		while IFS= read -r candidate; do
			rename_disabled_core_file "$candidate" || true
		done < <(core_candidate_files "$path")
	fi
}

apply_installed_core_state() {
	local i
	[ "$CORE_CACHE_LOADED" = "true" ] || return 0
	[ "$APPLY_INSTALLED_CORES" = "true" ] || return 0
	echo
	echo "Applying installed core state..."
	[ -f "$CACHE_MRAS" ] || build_mra_cache >/dev/null 2>&1 || true
	apply_mra_feature_state
	for ((i = 0; i < CORE_COUNT; i++)); do
		apply_core_file_state "$i"
	done
	apply_mra_link_state
}

backup_downloader_ini() {
	local stamp backup
	[ -f "$DOWNLOADER_INI" ] || return 0
	stamp="$(date +%Y%m%d-%H%M%S)"
	backup="${DOWNLOADER_INI}.bak.${stamp}"
	cp -p "$DOWNLOADER_INI" "$backup"
	echo "Backup: $backup"
}

write_unstable_main_helper() {
	local script_dir
	script_dir="$(dirname "$UNSTABLE_MAIN_SCRIPT")"
	mkdir -p "$script_dir" || return 1
	cat > "$UNSTABLE_MAIN_SCRIPT" <<'UNSTABLE_MAIN_EOF'
#!/bin/bash
# Managed by downloader_manager.sh

set -u

ROOT_DIR="__FAT_ROOT__"
API_URL="__UNSTABLE_MAIN_API_URL__"
TMP_DIR="$(mktemp -d)"

cleanup() {
	rm -rf "$TMP_DIR"
}
trap cleanup EXIT

fetch_url() {
	local url="$1"
	if command -v curl >/dev/null 2>&1; then
		curl -fsL "$url"
	else
		wget -q -O - "$url"
	fi
}

download_url() {
	local url="$1"
	local output="$2"
	if command -v curl >/dev/null 2>&1; then
		curl -fL "$url" -o "$output"
	else
		wget -q -O "$output" "$url"
	fi
}

echo "Fetching latest unstable MiSTer main..."
json="$(fetch_url "$API_URL")" || {
	echo "Unable to reach GitHub."
	exit 1
}

download="$(printf '%s\n' "$json" | grep -o 'https://[^"]*MiSTer_unstable_202[^"]*' | sort -r | head -n 1)"
if [ -z "$download" ]; then
	echo "No MiSTer_unstable_202* asset found."
	exit 1
fi

name="${download##*/}"
tmp_file="$TMP_DIR/$name"

echo "Downloading $name..."
download_url "$download" "$tmp_file" || {
	echo "Download failed."
	exit 1
}

if [ ! -s "$tmp_file" ]; then
	echo "Downloaded file is empty."
	exit 1
fi

if [ -f "$ROOT_DIR/MiSTer" ]; then
	backup="$ROOT_DIR/MiSTer.backup.$(date +%Y%m%d-%H%M%S)"
	cp -p "$ROOT_DIR/MiSTer" "$backup" || {
		echo "Could not back up current MiSTer binary."
		exit 1
	}
	echo "Backup: $backup"
fi

cp "$tmp_file" "$ROOT_DIR/MiSTer" || {
	echo "Could not install unstable MiSTer binary."
	exit 1
}
chmod +x "$ROOT_DIR/MiSTer" 2>/dev/null || true
sync

echo "Installed $name as $ROOT_DIR/MiSTer."
echo "Reboot to use it."
UNSTABLE_MAIN_EOF
	sed -i "s|__FAT_ROOT__|${FAT_ROOT}|g" "$UNSTABLE_MAIN_SCRIPT"
	sed -i "s|__UNSTABLE_MAIN_API_URL__|${UNSTABLE_MAIN_API_URL}|g" "$UNSTABLE_MAIN_SCRIPT"
	chmod +x "$UNSTABLE_MAIN_SCRIPT"
}

remove_unstable_main_helper() {
	if [ -f "$UNSTABLE_MAIN_SCRIPT" ] && grep -q "Managed by downloader_manager.sh" "$UNSTABLE_MAIN_SCRIPT" 2>/dev/null; then
		rm -f "$UNSTABLE_MAIN_SCRIPT"
	fi
}

save_state() {
	local filter global_filter section
	mkdir -p "$(dirname "$DOWNLOADER_INI")" || {
		echo "Cannot create $(dirname "$DOWNLOADER_INI")"
		return 1
	}
	[ -f "$DOWNLOADER_INI" ] || : > "$DOWNLOADER_INI"

	backup_downloader_ini

	save_managed_addons || return 1
	load_database_sections
	save_database_selection_file || return 1

	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		global_filter="$(build_global_filter)"
		if [ -n "$global_filter" ]; then
			set_ini_key "mister" "filter" "$global_filter"
		else
			remove_ini_key "mister" "filter"
		fi
		GLOBAL_FILTER="$global_filter"

		for section in "${DB_ORDER[@]}"; do
			[ "$section" = "unstable_nightlies_folder" ] && [ "$UNSTABLE_CORES_ENABLED" != "true" ] && continue
			database_is_included "$section" || continue
			set_ini_key_in_file "${DB_FILES[$section]:-$DOWNLOADER_INI}" "$section" "db_url" "${DB_URLS[$section]}"
			filter="$(build_section_core_filter "$section")"
			if [ -n "$filter" ]; then
				set_ini_key_in_file "${DB_FILES[$section]:-$DOWNLOADER_INI}" "$section" "filter" "$filter"
			else
				remove_ini_key_in_file "${DB_FILES[$section]:-$DOWNLOADER_INI}" "$section" "filter"
			fi
		done
	else
		set_ini_key "distribution_mister" "db_url" "$DISTRIBUTION_DB_URL"
		filter="$(build_distribution_filter)"
		if [ -n "$filter" ]; then
			set_ini_key "distribution_mister" "filter" "$filter"
		else
			remove_ini_key "distribution_mister" "filter"
		fi
	fi

	if [ "$UNSTABLE_CORES_ENABLED" = "true" ]; then
		set_ini_key "unstable_nightlies_folder" "db_url" "$UNSTABLE_DB_URL"
		[ "$CORE_CACHE_LOADED" = "true" ] || set_ini_key "unstable_nightlies_folder" "filter" "$UNSTABLE_ALLOW_ALL_FILTER"
		mkdir -p "${FAT_ROOT}/_Unstable" 2>/dev/null || true
	else
		remove_ini_section "unstable_nightlies_folder"
	fi

	if [ "$UNSTABLE_MAIN_HELPER_ENABLED" = "true" ]; then
		write_unstable_main_helper || {
			echo "Could not write $UNSTABLE_MAIN_SCRIPT"
			return 1
		}
	else
		remove_unstable_main_helper
	fi

	apply_installed_core_state

	sync
	DIRTY="false"
	echo "Saved: $DOWNLOADER_INI"
	return 0
}

updater_candidates() {
	local candidate seen=""
	for candidate in "$UPDATER_SCRIPT" "${FAT_ROOT}/Scripts/update.sh" "${FAT_ROOT}/Scripts/downloader.sh"; do
		[ -n "$candidate" ] || continue
		case " $seen " in
			*" $candidate "*) continue ;;
		esac
		seen="${seen} ${candidate}"
		printf '%s\n' "$candidate"
	done
}

find_updater_script() {
	local candidate
	while IFS= read -r candidate; do
		[ -f "$candidate" ] || continue
		printf '%s' "$candidate"
		return 0
	done < <(updater_candidates)
	return 1
}

pause_for_user() {
	if dialog_tty_available; then
		printf '\nPress enter to continue... ' > "$DIALOG_TTY"
		read -r _ < "$DIALOG_TTY"
	else
		pause
	fi
}

run_downloader_update() {
	local script rc
	script="$(find_updater_script || true)"
	if [ -z "$script" ]; then
		echo "No updater found. Expected ${FAT_ROOT}/Scripts/update.sh or downloader.sh."
		return 1
	fi
	if [ "$DIRTY" = "true" ]; then
		echo "Saving changes before update..."
		save_state || return 1
	fi
	chmod +x "$script" 2>/dev/null || true
	echo
	echo "Running: ${script#$FAT_ROOT/}"
	echo
	"$script"
	rc=$?
	echo
	echo "Updater exited with status $rc."
	return "$rc"
}

show_list() {
	local -n list_ref=$1
	if [ "${#list_ref[@]}" -eq 0 ]; then
		echo "(none)"
	else
		printf '%s ' "${list_ref[@]}"
		echo
	fi
}

category_status() {
	local category="$1"
	local total=0
	local enabled=0
	local i
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		status_word "${CATEGORY_ENABLED[$category]}"
		return
	fi
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_CATEGORY[$i]}" = "$category" ] || continue
		total=$((total + 1))
		[ "${CORE_ENABLED[$i]}" = "true" ] && enabled=$((enabled + 1))
	done
	if [ "$total" -eq 0 ]; then
		printf 'NONE'
	elif [ "$enabled" -eq "$total" ]; then
		printf 'ON %s/%s' "$enabled" "$total"
	elif [ "$enabled" -eq 0 ]; then
		printf 'OFF 0/%s' "$total"
	else
		printf 'MIX %s/%s' "$enabled" "$total"
	fi
}

set_category_core_state() {
	local category="$1"
	local state="$2"
	local i
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_CATEGORY[$i]}" = "$category" ] || continue
		if [ "$state" = "false" ] && core_is_protected "$i"; then
			CORE_ENABLED[$i]="true"
			continue
		fi
		CORE_ENABLED[$i]="$state"
	done
	DIRTY="true"
}

toggle_core_index() {
	local index="$1"
	if core_is_protected "$index"; then
		CORE_ENABLED[$index]="true"
		return 0
	fi
	if [ "${CORE_ENABLED[$index]}" = "true" ]; then
		CORE_ENABLED[$index]="false"
	else
		CORE_ENABLED[$index]="true"
	fi
	DIRTY="true"
}

render_core_browser_page() {
	local category="$1"
	local search="$2"
	local page="$3"
	local page_size=18
	local i shown skipped label needle
	needle="$(normalize_match_tag "$search")"
	shown=0
	skipped=$((page * page_size))
	BROWSER_INDEXES=()

	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "$category" = "all" ] || [ "${CORE_CATEGORY[$i]}" = "$category" ] || continue
		if [ -n "$needle" ]; then
			label="${CORE_NAME[$i]} ${CORE_TAG[$i]} ${CORE_SECTION[$i]} ${CORE_PATH[$i]}"
			printf '%s' "$label" | tr '[:upper:]' '[:lower:]' | tr -d '_-' | grep -Fq "$needle" || continue
		fi
		if [ "$skipped" -gt 0 ]; then
			skipped=$((skipped - 1))
			continue
		fi
		[ "$shown" -ge "$page_size" ] && break
		BROWSER_INDEXES+=("$i")
		printf '  %2d. [%s] %-28s %-18s %s\n' "$((shown + 1))" "$(status_word "${CORE_ENABLED[$i]}")" "${CORE_NAME[$i]}" "${CORE_SECTION[$i]}" "${CORE_TAG[$i]}"
		shown=$((shown + 1))
	done
	[ "$shown" -eq 0 ] && echo "  (no cores on this page)"
}

browse_cores_menu() {
	local category="$1"
	local page=0
	local search=""
	local choice index
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		echo "Build the core cache first."
		pause
		return
	fi

	while true; do
		show_status
		echo
		echo "Cores: $category"
		[ -n "$search" ] && echo "Search: $search"
		render_core_browser_page "$category" "$search" "$page"
		echo
		echo "Number toggles. n/p page. / search. a all on. x all off. b back."
		printf 'Choice: '
		read -r choice
		case "$choice" in
			n|N) page=$((page + 1)) ;;
			p|P) [ "$page" -gt 0 ] && page=$((page - 1)) ;;
			/)
				printf 'Search: '
				read -r search
				page=0
				;;
			a|A)
				if [ "$category" = "all" ]; then
					for ((index = 0; index < CORE_COUNT; index++)); do CORE_ENABLED[$index]="true"; done
					DIRTY="true"
				else
					set_category_core_state "$category" "true"
				fi
				;;
			x|X)
				if [ "$category" = "all" ]; then
					for ((index = 0; index < CORE_COUNT; index++)); do
						if core_is_protected "$index"; then
							CORE_ENABLED[$index]="true"
						else
							CORE_ENABLED[$index]="false"
						fi
					done
					DIRTY="true"
				else
					set_category_core_state "$category" "false"
				fi
				;;
			b|B|"") return ;;
			*[!0-9]*) ;;
			*)
				if [ "$choice" -ge 1 ] && [ "$choice" -le "${#BROWSER_INDEXES[@]}" ]; then
					index="${BROWSER_INDEXES[$((choice - 1))]}"
					toggle_core_index "$index"
				fi
				;;
		esac
	done
}

repository_status() {
	local section="$1"
	local total=0
	local enabled=0
	local i
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_SECTION[$i]}" = "$section" ] || continue
		total=$((total + 1))
		[ "${CORE_ENABLED[$i]}" = "true" ] && enabled=$((enabled + 1))
	done
	if [ "$total" -eq 0 ]; then
		printf 'NONE'
	elif [ "$enabled" -eq "$total" ]; then
		printf 'ON %s/%s' "$enabled" "$total"
	elif [ "$enabled" -eq 0 ]; then
		printf 'OFF 0/%s' "$total"
	else
		printf 'MIX %s/%s' "$enabled" "$total"
	fi
}

set_repository_state() {
	local section="$1"
	local state="$2"
	local i
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_SECTION[$i]}" = "$section" ] || continue
		if [ "$state" = "false" ] && core_is_protected "$i"; then
			CORE_ENABLED[$i]="true"
			continue
		fi
		CORE_ENABLED[$i]="$state"
	done
	DIRTY="true"
}

repositories_menu() {
	local choice section index
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		echo "Build the core cache first."
		pause
		return
	fi
	while true; do
		show_status
		echo
		echo "Repositories"
		index=1
		for section in "${DB_ORDER[@]}"; do
			printf '  %d. %-28s [%s]\n' "$index" "$section" "$(repository_status "$section")"
			index=$((index + 1))
		done
		echo "  b. Back"
		echo
		echo "Select a repo, then use a/x in the browser to enable/disable all."
		printf 'Choice: '
		read -r choice
		case "$choice" in
			b|B|"") return ;;
			*[!0-9]*) ;;
			*)
				if [ "$choice" -ge 1 ] && [ "$choice" -le "${#DB_ORDER[@]}" ]; then
					section="${DB_ORDER[$((choice - 1))]}"
					browse_repository_cores "$section"
				fi
				;;
		esac
	done
}

browse_repository_cores() {
	local section="$1"
	local page=0
	local choice i shown skipped index page_size
	page_size=18
	while true; do
		show_status
		echo
		echo "Repository: $section"
		BROWSER_INDEXES=()
		shown=0
		skipped=$((page * page_size))
		for ((i = 0; i < CORE_COUNT; i++)); do
			[ "${CORE_SECTION[$i]}" = "$section" ] || continue
			if [ "$skipped" -gt 0 ]; then
				skipped=$((skipped - 1))
				continue
			fi
			[ "$shown" -ge "$page_size" ] && break
			BROWSER_INDEXES+=("$i")
			printf '  %2d. [%s] %-28s %-14s %s\n' "$((shown + 1))" "$(status_word "${CORE_ENABLED[$i]}")" "${CORE_NAME[$i]}" "${CORE_CATEGORY[$i]}" "${CORE_TAG[$i]}"
			shown=$((shown + 1))
		done
		[ "$shown" -eq 0 ] && echo "  (no cores on this page)"
		echo
		echo "Number toggles. n/p page. a all on. x all off. b back."
		printf 'Choice: '
		read -r choice
		case "$choice" in
			n|N) page=$((page + 1)) ;;
			p|P) [ "$page" -gt 0 ] && page=$((page - 1)) ;;
			a|A) set_repository_state "$section" "true" ;;
			x|X) set_repository_state "$section" "false" ;;
			b|B|"") return ;;
			*[!0-9]*) ;;
			*)
				if [ "$choice" -ge 1 ] && [ "$choice" -le "${#BROWSER_INDEXES[@]}" ]; then
					index="${BROWSER_INDEXES[$((choice - 1))]}"
					toggle_core_index "$index"
				fi
				;;
		esac
	done
}

show_status() {
	local key filter
	filter="$(build_distribution_filter)"
	clear 2>/dev/null || true
	echo "MiSTer Download Manager"
	echo
	echo "INI: $DOWNLOADER_INI"
	echo "Drop-ins: $DOWNLOADER_DROPIN_DIR"
	echo "Databases: $(included_database_count)/${#DB_ORDER[@]} included for core manager"
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		echo "Core cache: $CORE_COUNT entries"
	else
		echo "Core cache: not built"
	fi
	echo
	echo "Stable core groups:"
	for key in "${CATEGORY_ORDER[@]}"; do
		printf '  %-18s %s\n' "${CATEGORY_LABELS[$key]}" "$(category_status "$key")"
	done
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		printf '  %-18s %s\n' "Uncategorized" "$(category_status "uncategorized")"
	fi
	echo
	echo "Extras:"
	for key in "${FEATURE_ORDER[@]}"; do
		printf '  %-18s %s\n' "${FEATURE_LABELS[$key]}" "$(status_word "${FEATURE_ENABLED[$key]}")"
	done
	echo
	echo "MiSTerAddons:"
	printf '  %-18s %s\n' "MiSTercade" "${MISTERCDE_PROFILE_LABELS[$MISTERCDE_PROFILE_SELECTED]}"
	for key in "${ADDON_ORDER[@]}"; do
		printf '  %-18s %s\n' "${ADDON_LABELS[$key]}" "$(status_word "${ADDON_ENABLED[$key]}")"
	done
	echo
	printf '  %-18s %s\n' "Unstable cores" "$(status_word "$UNSTABLE_CORES_ENABLED")"
	printf '  %-18s %s\n' "Unstable main" "$(status_word "$UNSTABLE_MAIN_HELPER_ENABLED")"
	printf '  %-18s %s\n' "Local RBF/MRA rename" "$(status_word "$APPLY_INSTALLED_CORES")"
	echo
	echo "Advanced include-only tags:"
	echo -n "  "
	show_list CUSTOM_INCLUDE_TAGS
	echo "Advanced exclude tags:"
	echo -n "  "
	show_list CUSTOM_EXCLUDE_TAGS
	echo
	if [ -n "$filter" ]; then
		echo "[distribution_mister] filter:"
		echo "  $filter"
	else
		echo "[distribution_mister] filter: (none, downloads all official content)"
	fi
	if [ -n "$GLOBAL_FILTER" ]; then
		echo
		echo "Notice: existing [mister] global filter remains active:"
		echo "  $GLOBAL_FILTER"
	fi
	if [ "$DIRTY" = "true" ]; then
		echo
		echo "Unsaved changes."
	fi
}

toggle_category_menu() {
	local index=1 choice key
	while true; do
		show_status
		echo
		echo "Core groups"
		if [ "$CORE_CACHE_LOADED" = "true" ]; then
			echo "  0. Browse all cores"
		fi
		index=1
		for key in "${CATEGORY_ORDER[@]}"; do
			printf '  %d. Toggle/Browse %-18s [%s]\n' "$index" "${CATEGORY_LABELS[$key]}" "$(category_status "$key")"
			index=$((index + 1))
		done
		if [ "$CORE_CACHE_LOADED" = "true" ]; then
			echo "  6. Toggle/Browse Uncategorized [$(category_status "uncategorized")]"
		fi
		echo "  b. Back"
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			0)
				[ "$CORE_CACHE_LOADED" = "true" ] && browse_cores_menu "all"
				;;
			[1-5])
				key="${CATEGORY_ORDER[$((choice - 1))]}"
				if [ "$CORE_CACHE_LOADED" = "true" ]; then
					browse_cores_menu "$key"
				else
					if [ "${CATEGORY_ENABLED[$key]}" = "true" ]; then
						CATEGORY_ENABLED[$key]="false"
					else
						CATEGORY_ENABLED[$key]="true"
					fi
					DIRTY="true"
				fi
				;;
			6)
				[ "$CORE_CACHE_LOADED" = "true" ] && browse_cores_menu "uncategorized"
				;;
			b|B|"")
				return
				;;
		esac
	done
}

toggle_features_menu() {
	local index=1 choice key max
	max="${#FEATURE_ORDER[@]}"
	while true; do
		show_status
		echo
		echo "Extras"
		index=1
		for key in "${FEATURE_ORDER[@]}"; do
			printf '  %d. Toggle %-18s [%s]\n' "$index" "${FEATURE_LABELS[$key]}" "$(status_word "${FEATURE_ENABLED[$key]}")"
			index=$((index + 1))
		done
		echo "  b. Back"
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			''|b|B)
				return
				;;
			*[!0-9]*)
				;;
			*)
				if [ "$choice" -ge 1 ] && [ "$choice" -le "$max" ]; then
					key="${FEATURE_ORDER[$((choice - 1))]}"
					if [ "${FEATURE_AVAILABLE[$key]:-true}" = "false" ]; then
						echo "${FEATURE_LABELS[$key]} is a placeholder. Downloader repositories do not expose a reliable filter for it yet."
						pause
						FEATURE_ENABLED[$key]="false"
						continue
					fi
					if [ "${FEATURE_ENABLED[$key]}" = "true" ]; then
						FEATURE_ENABLED[$key]="false"
					else
						FEATURE_ENABLED[$key]="true"
					fi
					DIRTY="true"
				fi
				;;
		esac
	done
}

mistercade_profile_menu() {
	local index choice profile max
	max="${#MISTERCDE_PROFILE_ORDER[@]}"
	while true; do
		show_status
		echo
		echo "MiSTercade mappings"
		index=1
		for profile in "${MISTERCDE_PROFILE_ORDER[@]}"; do
			printf '  %d. %-36s [%s]\n' "$index" "${MISTERCDE_PROFILE_LABELS[$profile]}" "$( [ "$MISTERCDE_PROFILE_SELECTED" = "$profile" ] && echo ON || echo OFF )"
			index=$((index + 1))
		done
		echo "  b. Back"
		echo
		echo "Writes ${DOWNLOADER_DROPIN_DIR}/MiSTercade_downloader.ini."
		printf 'Choice: '
		read -r choice
		case "$choice" in
			''|b|B) return ;;
			*[!0-9]*) ;;
			*)
				if [ "$choice" -ge 1 ] && [ "$choice" -le "$max" ]; then
					MISTERCDE_PROFILE_SELECTED="${MISTERCDE_PROFILE_ORDER[$((choice - 1))]}"
					DIRTY="true"
				fi
				;;
		esac
	done
}

addons_menu() {
	local choice key index max
	max="${#ADDON_ORDER[@]}"
	while true; do
		show_status
		echo
		echo "MiSTerAddons downloads"
		echo "  1. MiSTercade mappings [${MISTERCDE_PROFILE_LABELS[$MISTERCDE_PROFILE_SELECTED]}]"
		index=2
		for key in "${ADDON_ORDER[@]}"; do
			if [ "${ADDON_AVAILABLE[$key]:-true}" = "false" ]; then
				printf '  %d. %-28s [placeholder]\n' "$index" "${ADDON_LABELS[$key]}"
			else
				printf '  %d. Toggle %-21s [%s]\n' "$index" "${ADDON_LABELS[$key]}" "$(status_word "${ADDON_ENABLED[$key]}")"
			fi
			index=$((index + 1))
		done
		echo "  b. Back"
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			''|b|B) return ;;
			1) mistercade_profile_menu ;;
			*[!0-9]*) ;;
			*)
				if [ "$choice" -ge 2 ] && [ "$choice" -le $((max + 1)) ]; then
					key="${ADDON_ORDER[$((choice - 2))]}"
					if [ "${ADDON_AVAILABLE[$key]:-true}" = "false" ]; then
						echo "${ADDON_LABELS[$key]} is a placeholder. ${ADDON_NOTES[$key]}"
						pause
						continue
					fi
					if [ "${ADDON_ENABLED[$key]}" = "true" ]; then
						ADDON_ENABLED[$key]="false"
					else
						ADDON_ENABLED[$key]="true"
					fi
					DIRTY="true"
				fi
				;;
		esac
	done
}

database_selection_menu() {
	local choice section index max
	while true; do
		show_status
		echo
		echo "Downloader databases"
		echo "These are discovered from downloader.ini and drop-in files."
		echo "Only INCLUDED databases are fetched into the core manager cache."
		echo
		index=1
		for section in "${DB_ORDER[@]}"; do
			printf '  %2d. [%s] %-38s %s\n' "$index" "$( [ "${DB_INCLUDED[$section]:-false}" = "true" ] && echo INCLUDED || echo SKIPPED )" "$section" "${DB_REASON[$section]}"
			index=$((index + 1))
		done
		echo "  b. Back"
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			''|b|B) return ;;
			*[!0-9]*) ;;
			*)
				max="${#DB_ORDER[@]}"
				if [ "$choice" -ge 1 ] && [ "$choice" -le "$max" ]; then
					section="${DB_ORDER[$((choice - 1))]}"
					if [ "${DB_INCLUDED[$section]:-false}" = "true" ]; then
						DB_INCLUDED[$section]="false"
					else
						DB_INCLUDED[$section]="true"
					fi
					DIRTY="true"
				fi
				;;
		esac
	done
}

add_tag() {
	local mode="$1"
	local tag
	echo
	printf 'Tag to %s: ' "$mode"
	read -r tag
	tag="$(normalize_tag "$tag")"
	if ! tag_is_valid "$tag"; then
		echo "Invalid tag. Use one downloader tag, no spaces."
		pause
		return
	fi

	if [ "$mode" = "include" ]; then
		if ! contains_tag "$tag" "${CUSTOM_INCLUDE_TAGS[@]}"; then
			CUSTOM_INCLUDE_TAGS+=("$tag")
		fi
	else
		if ! contains_tag "$tag" "${CUSTOM_EXCLUDE_TAGS[@]}"; then
			CUSTOM_EXCLUDE_TAGS+=("$tag")
		fi
	fi
	DIRTY="true"
}

remove_tag_menu() {
	local mode="$1"
	local choice tag index max new_tags
	local -n tags_ref=$2

	if [ "${#tags_ref[@]}" -eq 0 ]; then
		echo "No $mode tags."
		pause
		return
	fi

	while true; do
		show_status
		echo
		echo "Remove $mode tag"
		index=1
		for tag in "${tags_ref[@]}"; do
			printf '  %d. %s\n' "$index" "$tag"
			index=$((index + 1))
		done
		echo "  b. Back"
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			''|b|B)
				return
				;;
			*[!0-9]*)
				;;
			*)
				max="${#tags_ref[@]}"
				if [ "$choice" -ge 1 ] && [ "$choice" -le "$max" ]; then
					tag="${tags_ref[$((choice - 1))]}"
					mapfile -t new_tags < <(remove_tag_from_array "$tag" "${tags_ref[@]}")
					tags_ref=("${new_tags[@]}")
					DIRTY="true"
					return
				fi
				;;
		esac
	done
}

advanced_tags_menu() {
	local choice
	while true; do
		show_status
		echo
		echo "Advanced tags"
		echo "  1. Add include-only tag"
		echo "  2. Remove include-only tag"
		echo "  3. Add exclude tag"
		echo "  4. Remove exclude tag"
		echo "  b. Back"
		echo
		echo "Only use this if you know the exact Downloader tag."
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			1) add_tag "include" ;;
			2) remove_tag_menu "include" CUSTOM_INCLUDE_TAGS ;;
			3) add_tag "exclude" ;;
			4) remove_tag_menu "exclude" CUSTOM_EXCLUDE_TAGS ;;
			b|B|"") return ;;
		esac
	done
}

unstable_menu() {
	local choice
	while true; do
		show_status
		echo
		echo "Unstable"
		echo "  1. Toggle unstable cores DB     [$(status_word "$UNSTABLE_CORES_ENABLED")]"
		echo "  2. Toggle unstable main helper  [$(status_word "$UNSTABLE_MAIN_HELPER_ENABLED")]"
		echo "  b. Back"
		echo
		echo "Unstable cores use Downloader and install under ${FAT_ROOT}/_Unstable."
		echo "Unstable main writes ${UNSTABLE_MAIN_SCRIPT}; run it manually when wanted."
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			1)
				if [ "$UNSTABLE_CORES_ENABLED" = "true" ]; then
					UNSTABLE_CORES_ENABLED="false"
				else
					UNSTABLE_CORES_ENABLED="true"
				fi
				DIRTY="true"
				;;
			2)
				if [ "$UNSTABLE_MAIN_HELPER_ENABLED" = "true" ]; then
					UNSTABLE_MAIN_HELPER_ENABLED="false"
				else
					if confirm_unstable_main_console; then
						UNSTABLE_MAIN_HELPER_ENABLED="true"
					fi
				fi
				DIRTY="true"
				;;
			b|B|"")
				return
				;;
		esac
	done
}

confirm_quit() {
	local choice
	if [ "$DIRTY" != "true" ]; then
		return 0
	fi
	echo
	printf 'Quit without saving? [y/N] '
	read -r choice || return 1
	case "$choice" in
		y|Y|yes|YES) return 0 ;;
	esac
	return 1
}

main_menu() {
	local choice
	while true; do
		show_status
		echo
		echo "Menu"
		echo "  1. Download GitHub seed cache"
		echo "  2. Build/rebuild exact local cache"
		echo "  3. Core groups and individual cores"
		echo "  4. Downloader databases"
		echo "  5. MiSTerAddons downloads"
		echo "  6. Extras"
		echo "  7. Advanced tags"
		echo "  8. Unstable"
		echo "  9. Toggle local RBF/MRA rename [$(status_word "$APPLY_INSTALLED_CORES")]"
		echo "  s. Save"
		echo "  u. Save and run update"
		echo "  q. Quit"
		echo
		printf 'Choice: '
		read -r choice || break
		case "$choice" in
			1)
				clear 2>/dev/null || true
				download_seed_cache
				pause
				;;
			2)
				clear 2>/dev/null || true
				build_core_cache
				pause
				;;
			3) toggle_category_menu ;;
			4) database_selection_menu ;;
			5) addons_menu ;;
			6) toggle_features_menu ;;
			7) advanced_tags_menu ;;
			8) unstable_menu ;;
			9)
				if [ "$APPLY_INSTALLED_CORES" = "true" ]; then
					APPLY_INSTALLED_CORES="false"
				else
					APPLY_INSTALLED_CORES="true"
				fi
				DIRTY="true"
				;;
			s|S)
				clear 2>/dev/null || true
				if save_state; then
					pause
				else
					echo "Save failed."
					pause
				fi
				;;
			u|U)
				clear 2>/dev/null || true
				run_downloader_update
				pause
				;;
			q|Q)
				confirm_quit && break
				;;
		esac
	done
}

dialog_onoff() {
	[ "$1" = "true" ] && printf 'on' || printf 'off'
}

dialog_status_text() {
	local line key
	line="INI: ${DOWNLOADER_INI}"
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		line="${line}\nCore cache: ${CORE_COUNT} entries"
	else
		line="${line}\nCore cache: not built"
	fi
	line="${line}\nDrop-ins: ${DOWNLOADER_DROPIN_DIR}"
	line="${line}\nDatabases: $(included_database_count)/${#DB_ORDER[@]} included for core manager"
	[ "$DIRTY" = "true" ] && line="${line}\nUnsaved changes."
	line="${line}\n\nMiSTerAddons:"
	line="${line}\n  MiSTercade: ${MISTERCDE_PROFILE_LABELS[$MISTERCDE_PROFILE_SELECTED]}"
	for key in "${ADDON_ORDER[@]}"; do
		line="${line}\n  ${ADDON_LABELS[$key]}: $(status_word "${ADDON_ENABLED[$key]}")"
	done
	line="${line}\n\nCore groups:"
	for key in "${CATEGORY_ORDER[@]}"; do
		line="${line}\n  ${CATEGORY_LABELS[$key]}: $(category_status "$key")"
	done
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		line="${line}\n  Uncategorized: $(category_status "uncategorized")"
	fi
	line="${line}\n\nUnstable cores: $(status_word "$UNSTABLE_CORES_ENABLED")"
	line="${line}\nUnstable main helper: $(status_word "$UNSTABLE_MAIN_HELPER_ENABLED")"
	line="${line}\nLocal RBF/MRA rename: $(status_word "$APPLY_INSTALLED_CORES")"
	printf '%b' "$line"
}

dialog_main_summary() {
	local line
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		line="Cache: ${CORE_COUNT} entries"
	else
		line="Cache: not built"
	fi
	line="${line} | Databases: $(included_database_count)/${#DB_ORDER[@]}"
	line="${line}\nMiSTercade: ${MISTERCDE_PROFILE_LABELS[$MISTERCDE_PROFILE_SELECTED]}"
	line="${line} | Unstable: cores $(status_word "$UNSTABLE_CORES_ENABLED"), main $(status_word "$UNSTABLE_MAIN_HELPER_ENABLED")"
	line="${line}\nLocal RBF/MRA rename: $(status_word "$APPLY_INSTALLED_CORES")"
	[ "$DIRTY" = "true" ] && line="${line} | Unsaved changes"
	printf '%b' "$line"
}

dialog_build_cache() {
	local log tmp rc
	tmp="/tmp/downloader_manager_cache.$$"
	( BUILD_CACHE_PROGRESS_FD=3 build_core_cache 3>&1 > "$tmp" 2>&1 ) | run_dialog dialog --backtitle "$__backtitle" --title "Core Cache" --gauge "Preparing core cache..." 10 74 0
	rc=${PIPESTATUS[0]}
	if [ "$rc" -eq 0 ]; then
		load_core_cache >/dev/null 2>&1 || true
		DIRTY="true"
	fi
	log="$(tail -n 22 "$tmp" 2>/dev/null)"
	rm -f "$tmp"
	if [ "$rc" -eq 0 ]; then
		dialog_msg "Core cache complete.\n\n${log}"
	else
		dialog_msg "Core cache failed.\n\n${log}"
	fi
}

dialog_download_seed_cache() {
	local log tmp rc
	tmp="/tmp/downloader_manager_seed_cache.$$"
	dialog_info "Downloading GitHub seed cache..."
	download_seed_cache > "$tmp" 2>&1
	rc=$?
	if [ "$rc" -eq 0 ]; then
		load_core_cache >/dev/null 2>&1 || true
	fi
	log="$(tail -n 22 "$tmp" 2>/dev/null)"
	rm -f "$tmp"
	if [ "$rc" -eq 0 ]; then
		dialog_msg "Seed cache installed.\n\n${log}"
	else
		dialog_msg "Seed cache download failed.\n\n${log}"
	fi
}

core_matches_scope() {
	local index="$1"
	local category="$2"
	local search="$3"
	local needle label
	[ "$category" = "all" ] || [ "${CORE_CATEGORY[$index]}" = "$category" ] || return 1
	needle="$(normalize_match_tag "$search")"
	[ -z "$needle" ] && return 0
	label="${CORE_NAME[$index]} ${CORE_TAG[$index]} ${CORE_SECTION[$index]} ${CORE_PATH[$index]}"
	printf '%s' "$label" | tr '[:upper:]' '[:lower:]' | tr -d '_-' | grep -Fq "$needle"
}

set_core_scope_state() {
	local category="$1"
	local search="$2"
	local state="$3"
	local i
	for ((i = 0; i < CORE_COUNT; i++)); do
		core_matches_scope "$i" "$category" "$search" || continue
		if [ "$state" = "false" ] && core_is_protected "$i"; then
			CORE_ENABLED[$i]="true"
			continue
		fi
		CORE_ENABLED[$i]="$state"
	done
	DIRTY="true"
}

prepare_core_page_options() {
	local category="$1"
	local search="$2"
	local page="$3"
	local page_size=14
	local i skipped shown state label
	MENU_OPTIONS=()
	BROWSER_INDEXES=()
	MENU_OPTIONS+=("search" "Search: ${search:-none}")
	MENU_OPTIONS+=("all_on" "Enable all matching cores")
	MENU_OPTIONS+=("all_off" "Disable all matching cores")
	[ "$page" -gt 0 ] && MENU_OPTIONS+=("prev" "Previous page")
	MENU_OPTIONS+=("next" "Next page")

	skipped=$((page * page_size))
	shown=0
	for ((i = 0; i < CORE_COUNT; i++)); do
		core_matches_scope "$i" "$category" "$search" || continue
		if [ "$skipped" -gt 0 ]; then
			skipped=$((skipped - 1))
			continue
		fi
		[ "$shown" -ge "$page_size" ] && break
		BROWSER_INDEXES+=("$i")
		state="$(status_word "${CORE_ENABLED[$i]}")"
		label="[$state] ${CORE_NAME[$i]} | ${CORE_SECTION[$i]} | ${CORE_TAG[$i]}"
		MENU_OPTIONS+=("core:$i" "$label")
		shown=$((shown + 1))
	done
}

dialog_browse_cores_menu() {
	local category="$1"
	local page=0
	local search=""
	local choice index title prompt new_search default_item
	default_item="search"
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		dialog_msg "Build the core cache first."
		return
	fi

	while true; do
		prepare_core_page_options "$category" "$search" "$page"
		title="Cores: ${category}"
		prompt="Select a core to toggle it. Use Search to filter the list."
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "$title" --cancel-label "Back" --default-item "$default_item" --menu "$prompt" 0 0 0 "${MENU_OPTIONS[@]}")" || return
		default_item="$choice"
		case "$choice" in
			search)
				new_search="$(capture_dialog dialog --backtitle "$__backtitle" --title "$title" --inputbox "Search by name, tag, repository, or path:" 9 68 "$search")" || true
				search="$new_search"
				page=0
				default_item="search"
				;;
			all_on)
				set_core_scope_state "$category" "$search" "true"
				;;
			all_off)
				set_core_scope_state "$category" "$search" "false"
				;;
			next)
				page=$((page + 1))
				default_item="next"
				;;
			prev)
				[ "$page" -gt 0 ] && page=$((page - 1))
				default_item="prev"
				;;
			core:*)
				index="${choice#core:}"
				toggle_core_index "$index"
				;;
		esac
	done
}

dialog_core_groups_menu() {
	local choice key options=() default_item
	default_item="all"
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		while true; do
			options=("all" "Browse all cores")
			for key in "${CATEGORY_ORDER[@]}"; do
				options+=("$key" "${CATEGORY_LABELS[$key]} [$(category_status "$key")]")
			done
			options+=("uncategorized" "Uncategorized [$(category_status "uncategorized")]")
			choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Core Groups" --cancel-label "Back" --default-item "$default_item" --menu "Browse and toggle cores by group." 0 0 0 "${options[@]}")" || return
			default_item="$choice"
			dialog_browse_cores_menu "$choice"
		done
	fi

	while true; do
		options=()
		for key in "${CATEGORY_ORDER[@]}"; do
			options+=("$key" "${CATEGORY_LABELS[$key]}" "$(dialog_onoff "${CATEGORY_ENABLED[$key]}")")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Core Groups" --separate-output --default-item "${CATEGORY_ORDER[0]}" --checklist "Build the core cache for individual core selection." 0 0 0 "${options[@]}")" || return
		for key in "${CATEGORY_ORDER[@]}"; do
			CATEGORY_ENABLED[$key]="false"
		done
		while IFS= read -r key; do
			[ -n "$key" ] && CATEGORY_ENABLED[$key]="true"
		done <<EOF
$choice
EOF
		DIRTY="true"
		return
	done
}

dialog_repositories_menu() {
	local choice section options=() default_item
	default_item="${DB_ORDER[0]:-}"
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		dialog_msg "Build the core cache first."
		return
	fi
	while true; do
		options=()
		for section in "${DB_ORDER[@]}"; do
			options+=("$section" "$section [$(repository_status "$section")]")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Repositories" --cancel-label "Back" --default-item "$default_item" --menu "Select a repository to browse its cores." 0 0 0 "${options[@]}")" || return
		default_item="$choice"
		dialog_browse_repository_cores "$choice"
	done
}

prepare_repository_page_options() {
	local section="$1"
	local page="$2"
	local page_size=15
	local i skipped shown state label
	MENU_OPTIONS=("all_on" "Enable all in repository" "all_off" "Disable all in repository")
	[ "$page" -gt 0 ] && MENU_OPTIONS+=("prev" "Previous page")
	MENU_OPTIONS+=("next" "Next page")
	BROWSER_INDEXES=()
	skipped=$((page * page_size))
	shown=0
	for ((i = 0; i < CORE_COUNT; i++)); do
		[ "${CORE_SECTION[$i]}" = "$section" ] || continue
		if [ "$skipped" -gt 0 ]; then
			skipped=$((skipped - 1))
			continue
		fi
		[ "$shown" -ge "$page_size" ] && break
		BROWSER_INDEXES+=("$i")
		state="$(status_word "${CORE_ENABLED[$i]}")"
		label="[$state] ${CORE_NAME[$i]} | ${CORE_CATEGORY[$i]} | ${CORE_TAG[$i]}"
		MENU_OPTIONS+=("core:$i" "$label")
		shown=$((shown + 1))
	done
}

dialog_browse_repository_cores() {
	local section="$1"
	local page=0
	local choice index default_item
	default_item="all_on"
	while true; do
		prepare_repository_page_options "$section" "$page"
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Repository: $section" --cancel-label "Back" --default-item "$default_item" --menu "Select a core to toggle it." 0 0 0 "${MENU_OPTIONS[@]}")" || return
		default_item="$choice"
		case "$choice" in
			all_on) set_repository_state "$section" "true" ;;
			all_off) set_repository_state "$section" "false" ;;
			next) page=$((page + 1)); default_item="next" ;;
			prev) [ "$page" -gt 0 ] && page=$((page - 1)); default_item="prev" ;;
			core:*)
				index="${choice#core:}"
				toggle_core_index "$index"
				;;
		esac
	done
}

dialog_features_menu() {
	local choice key options=() unavailable_selected default_item
	local -A old_state new_state
	default_item="${FEATURE_ORDER[0]}"
	while true; do
		options=()
		for key in "${FEATURE_ORDER[@]}"; do
			options+=("$key" "${FEATURE_LABELS[$key]}" "$(dialog_onoff "${FEATURE_ENABLED[$key]}")")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Extras" --separate-output --default-item "$default_item" --checklist "Toggle extra content filters." 0 0 0 "${options[@]}")" || return
		for key in "${FEATURE_ORDER[@]}"; do
			old_state[$key]="${FEATURE_ENABLED[$key]}"
			new_state[$key]="false"
		done
		for key in "${FEATURE_ORDER[@]}"; do
			FEATURE_ENABLED[$key]="false"
		done
		unavailable_selected="false"
		while IFS= read -r key; do
			[ -n "$key" ] || continue
			if [ "${FEATURE_AVAILABLE[$key]:-true}" = "false" ]; then
				unavailable_selected="true"
				FEATURE_ENABLED[$key]="false"
				new_state[$key]="false"
			else
				FEATURE_ENABLED[$key]="true"
				new_state[$key]="true"
			fi
		done <<EOF
$choice
EOF
		for key in "${FEATURE_ORDER[@]}"; do
			if [ "${old_state[$key]}" != "${new_state[$key]}" ]; then
				default_item="$key"
			fi
		done
		if [ "$unavailable_selected" = "true" ]; then
			dialog_msg "Dual SDRAM cores are shown as a placeholder only.\n\nDownloader repositories do not expose a reliable filter for these yet, so this option stays disabled."
		fi
		DIRTY="true"
		return
	done
}

dialog_database_selection_menu() {
	local choice section options=() default_item
	local -A old_state new_state
	default_item="${DB_ORDER[0]:-}"
	while true; do
		options=()
		for section in "${DB_ORDER[@]}"; do
			options+=("$section" "$section - ${DB_REASON[$section]}" "$(dialog_onoff "${DB_INCLUDED[$section]:-false}")")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Downloader Databases" --separate-output --default-item "$default_item" --checklist "Only selected databases are fetched into the core manager cache. This does not remove entries from downloader.ini." 0 0 0 "${options[@]}")" || return
		for section in "${DB_ORDER[@]}"; do
			old_state[$section]="${DB_INCLUDED[$section]:-false}"
			new_state[$section]="false"
		done
		for section in "${DB_ORDER[@]}"; do
			DB_INCLUDED[$section]="false"
		done
		while IFS= read -r section; do
			[ -n "$section" ] || continue
			DB_INCLUDED[$section]="true"
			new_state[$section]="true"
		done <<EOF
$choice
EOF
		for section in "${DB_ORDER[@]}"; do
			if [ "${old_state[$section]}" != "${new_state[$section]}" ]; then
				default_item="$section"
			fi
		done
		DIRTY="true"
		return
	done
}

dialog_mistercade_profile_menu() {
	local choice profile options=()
	while true; do
		options=()
		for profile in "${MISTERCDE_PROFILE_ORDER[@]}"; do
			options+=("$profile" "${MISTERCDE_PROFILE_LABELS[$profile]}" "$(dialog_onoff "$( [ "$MISTERCDE_PROFILE_SELECTED" = "$profile" ] && echo true || echo false )")")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "MiSTercade Mappings" --default-item "$MISTERCDE_PROFILE_SELECTED" --radiolist "Writes ${DOWNLOADER_DROPIN_DIR}/MiSTercade_downloader.ini." 0 0 0 "${options[@]}")" || return
		[ -n "$choice" ] || continue
		MISTERCDE_PROFILE_SELECTED="$choice"
		DIRTY="true"
		return
	done
}

dialog_addons_menu() {
	local choice key options=() default_item
	default_item="mistercade"
	while true; do
		options=("mistercade" "MiSTercade mappings [${MISTERCDE_PROFILE_LABELS[$MISTERCDE_PROFILE_SELECTED]}]")
		for key in "${ADDON_ORDER[@]}"; do
			if [ "${ADDON_AVAILABLE[$key]:-true}" = "false" ]; then
				options+=("$key" "${ADDON_LABELS[$key]} [placeholder]")
			else
				options+=("$key" "${ADDON_LABELS[$key]} [$(status_word "${ADDON_ENABLED[$key]}")]")
			fi
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "MiSTerAddons Downloads" --cancel-label "Back" --default-item "$default_item" --menu "First-party downloads and drop-in Downloader files." 0 0 0 "${options[@]}")" || return
		default_item="$choice"
		case "$choice" in
			mistercade) dialog_mistercade_profile_menu ;;
			*)
				key="$choice"
				if [ "${ADDON_AVAILABLE[$key]:-true}" = "false" ]; then
					dialog_msg "${ADDON_LABELS[$key]} is a placeholder.\n\n${ADDON_NOTES[$key]}"
					continue
				fi
				if [ "${ADDON_ENABLED[$key]}" = "true" ]; then
					ADDON_ENABLED[$key]="false"
				else
					ADDON_ENABLED[$key]="true"
				fi
				DIRTY="true"
				;;
		esac
	done
}

dialog_add_tag() {
	local mode="$1"
	local tag
	tag="$(capture_dialog dialog --backtitle "$__backtitle" --title "Advanced Tags" --inputbox "Exact Downloader tag to ${mode}:" 9 64)" || return
	tag="$(normalize_tag "$tag")"
	if ! tag_is_valid "$tag"; then
		dialog_msg "Invalid tag. Use one Downloader tag with no spaces."
		return
	fi
	if [ "$mode" = "include" ]; then
		contains_tag "$tag" "${CUSTOM_INCLUDE_TAGS[@]}" || CUSTOM_INCLUDE_TAGS+=("$tag")
	else
		contains_tag "$tag" "${CUSTOM_EXCLUDE_TAGS[@]}" || CUSTOM_EXCLUDE_TAGS+=("$tag")
	fi
	DIRTY="true"
}

dialog_remove_tag() {
	local mode="$1"
	local array_name="$2"
	local -n tags_ref=$array_name
	local tag new_tags=() options=()
	if [ "${#tags_ref[@]}" -eq 0 ]; then
		dialog_msg "No ${mode} tags."
		return
	fi
	for tag in "${tags_ref[@]}"; do
		options+=("$tag" "$tag")
	done
	tag="$(capture_dialog dialog --backtitle "$__backtitle" --title "Remove ${mode} Tag" --cancel-label "Back" --menu "Select a tag to remove." 0 0 0 "${options[@]}")" || return
	mapfile -t new_tags < <(remove_tag_from_array "$tag" "${tags_ref[@]}")
	tags_ref=("${new_tags[@]}")
	DIRTY="true"
}

dialog_advanced_tags_menu() {
	local choice default_item
	default_item="add_include"
	while true; do
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Advanced Tags" --cancel-label "Back" --default-item "$default_item" --menu "Only use this if you know the exact Downloader tag. Include-only tags switch Downloader into explicit include mode." 0 0 0 \
			"add_include" "Add include-only tag" \
			"remove_include" "Remove include-only tag" \
			"add_exclude" "Add exclude tag" \
			"remove_exclude" "Remove exclude tag")" || return
		default_item="$choice"
		case "$choice" in
			add_include) dialog_add_tag "include" ;;
			remove_include) dialog_remove_tag "include" CUSTOM_INCLUDE_TAGS ;;
			add_exclude) dialog_add_tag "exclude" ;;
			remove_exclude) dialog_remove_tag "exclude" CUSTOM_EXCLUDE_TAGS ;;
		esac
	done
}

dialog_unstable_menu() {
	local choice key options=() old_main selected_main default_item
	local -A old_state new_state
	default_item="cores"
	while true; do
		old_main="$UNSTABLE_MAIN_HELPER_ENABLED"
		options=(
			"cores" "Unstable cores DB -> ${FAT_ROOT}/_Unstable" "$(dialog_onoff "$UNSTABLE_CORES_ENABLED")"
			"main" "Unstable MiSTer main helper script" "$(dialog_onoff "$UNSTABLE_MAIN_HELPER_ENABLED")"
		)
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Unstable" --separate-output --default-item "$default_item" --checklist "Toggle unstable sources." 0 0 0 "${options[@]}")" || return
		old_state[cores]="$UNSTABLE_CORES_ENABLED"
		old_state[main]="$UNSTABLE_MAIN_HELPER_ENABLED"
		new_state[cores]="false"
		new_state[main]="false"
		UNSTABLE_CORES_ENABLED="false"
		UNSTABLE_MAIN_HELPER_ENABLED="false"
		selected_main="false"
		while IFS= read -r key; do
			case "$key" in
				cores) UNSTABLE_CORES_ENABLED="true"; new_state[cores]="true" ;;
				main) selected_main="true"; new_state[main]="true" ;;
			esac
		done <<EOF
$choice
EOF
		for key in cores main; do
			if [ "${old_state[$key]}" != "${new_state[$key]}" ]; then
				default_item="$key"
			fi
		done
		if [ "$selected_main" = "true" ]; then
			if [ "$old_main" = "true" ] || confirm_unstable_main_dialog; then
				UNSTABLE_MAIN_HELPER_ENABLED="true"
			fi
		fi
		DIRTY="true"
		return
	done
}

dialog_save_state() {
	local tmp log rc
	tmp="/tmp/downloader_manager_save.$$"
	dialog_info "Saving Downloader settings..."
	save_state > "$tmp" 2>&1
	rc=$?
	log="$(tail -n 20 "$tmp" 2>/dev/null)"
	rm -f "$tmp"
	if [ "$rc" -eq 0 ]; then
		dialog_msg "Saved.\n\n${log}"
	else
		dialog_msg "Save failed.\n\n${log}"
	fi
}

dialog_run_update() {
	close_dialog_screen
	run_downloader_update
	pause_for_user
}

dialog_confirm_quit() {
	[ "$DIRTY" = "true" ] || return 0
	run_dialog dialog --backtitle "$__backtitle" --defaultno --yesno "Quit without saving?" 7 44
}

dialog_main_menu() {
	local choice prompt default_item
	default_item="cache"
	while true; do
		prompt="$(dialog_main_summary)"
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Download Manager" --cancel-label "Quit" --default-item "$default_item" --menu "$prompt" 0 0 0 \
			"seed_cache" "Download GitHub seed cache" \
			"cache" "Build/rebuild exact local cache" \
			"cores" "Core groups and individual cores" \
			"databases" "Downloader databases for core manager" \
			"addons" "MiSTerAddons downloads" \
			"extras" "Cheats, filters, BIOS, docs, MRAs" \
			"tags" "Advanced exact Downloader tags" \
			"unstable" "Unstable cores and main helper" \
			"local" "Toggle local .rbf/.mra rename" \
			"save" "Save downloader.ini" \
			"run_update" "Save and run MiSTer update")"
		case $? in
			0)
				default_item="$choice"
				case "$choice" in
					seed_cache) dialog_download_seed_cache ;;
					cache) dialog_build_cache ;;
					cores) dialog_core_groups_menu ;;
					databases) dialog_database_selection_menu ;;
					addons) dialog_addons_menu ;;
					extras) dialog_features_menu ;;
					tags) dialog_advanced_tags_menu ;;
					unstable) dialog_unstable_menu ;;
					local)
						if [ "$APPLY_INSTALLED_CORES" = "true" ]; then
							APPLY_INSTALLED_CORES="false"
						else
							APPLY_INSTALLED_CORES="true"
						fi
						DIRTY="true"
						;;
					save) dialog_save_state ;;
					run_update) dialog_run_update ;;
				esac
				;;
			*)
				dialog_confirm_quit && return
				;;
		esac
	done
}

load_state
if dialog_ui_available; then
	dialog_main_menu
	close_dialog_screen
else
	main_menu
	clear 2>/dev/null || true
fi
exit 0
