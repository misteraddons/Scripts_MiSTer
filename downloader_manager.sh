#!/bin/bash

# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.

# MiSTer Downloader Manager
# Console configurator for /media/fat/downloader.ini.

DISTRIBUTION_DB_URL="https://raw.githubusercontent.com/MiSTer-devel/Distribution_MiSTer/main/db.json.zip"
UNSTABLE_DB_URL="https://raw.githubusercontent.com/MiSTer-unstable-nightlies/Unstable_Folder_MiSTer/main/db_unstable_nightlies_folder.json"
UNSTABLE_MAIN_API_URL="https://api.github.com/repos/MiSTer-unstable-nightlies/Main_MiSTer/releases"
UNSTABLE_ALLOW_ALL_FILTER="!downloader-manager-never-match"

DOWNLOADER_INI="${DOWNLOADER_INI:-/media/fat/downloader.ini}"
FAT_ROOT="${FAT_ROOT:-/media/fat}"
CACHE_DIR_WAS_SET="${CACHE_DIR+x}"
CACHE_DIR="${CACHE_DIR:-${FAT_ROOT}/Scripts/.config/downloader_manager}"
CACHE_CORES="${CACHE_DIR}/cores.tsv"
CACHE_DBS="${CACHE_DIR}/databases.tsv"
UNSTABLE_MAIN_SCRIPT_WAS_SET="${UNSTABLE_MAIN_SCRIPT+x}"
UNSTABLE_MAIN_SCRIPT="${UNSTABLE_MAIN_SCRIPT:-${FAT_ROOT}/Scripts/update_unstable_main.sh}"

declare -A CATEGORY_LABELS
declare -A CATEGORY_ENABLED
declare -A FEATURE_LABELS
declare -A FEATURE_TAGS
declare -A FEATURE_ENABLED

CATEGORY_ORDER=(arcade computer console other utility)
CATEGORY_LABELS[arcade]="Arcade cores"
CATEGORY_LABELS[computer]="Computer cores"
CATEGORY_LABELS[console]="Console cores"
CATEGORY_LABELS[other]="Other cores"
CATEGORY_LABELS[utility]="Utility cores"

FEATURE_ORDER=(cheats filters_video filters_audio bios docs readme extra_utilities alternatives mras handheld2p)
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
FEATURE_LABELS[alternatives]="Alternatives"
FEATURE_TAGS[alternatives]="alternatives"
FEATURE_LABELS[mras]="Arcade MRA files"
FEATURE_TAGS[mras]="mra"
FEATURE_LABELS[handheld2p]="2P handheld cores"
FEATURE_TAGS[handheld2p]="handheld2p"

CUSTOM_INCLUDE_TAGS=()
CUSTOM_EXCLUDE_TAGS=()
UNSTABLE_CORES_ENABLED="false"
UNSTABLE_MAIN_HELPER_ENABLED="false"
GLOBAL_FILTER=""
DIRTY="false"
CORE_CACHE_LOADED="false"
CORE_COUNT=0
__backtitle="MiSTer Downloader Manager"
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

declare -A DB_URLS
declare -A DB_FILTERS
declare -A DB_HAS_CORES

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
			if [ -z "$UNSTABLE_MAIN_SCRIPT_WAS_SET" ]; then
				UNSTABLE_MAIN_SCRIPT="${FAT_ROOT}/Scripts/update_unstable_main.sh"
			fi
			if [ -z "$CACHE_DIR_WAS_SET" ]; then
				CACHE_DIR="${FAT_ROOT}/Scripts/.config/downloader_manager"
				CACHE_CORES="${CACHE_DIR}/cores.tsv"
				CACHE_DBS="${CACHE_DIR}/databases.tsv"
			fi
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

dialog_info() {
	local message="$1"
	run_dialog dialog --backtitle "$__backtitle" --infobox "\n$message" 5 60 || true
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
	tag="$(printf '%s' "$tag" | tr '[:upper:]' '[:lower:]')"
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

get_ini_value() {
	local section="$1"
	local key="$2"
	[ -f "$DOWNLOADER_INI" ] || return 1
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
	' "$DOWNLOADER_INI"
}

section_exists() {
	local section="$1"
	[ -f "$DOWNLOADER_INI" ] || return 1
	awk -v section="$section" '
		function trim(s) { sub(/^[ \t\r\n]+/, "", s); sub(/[ \t\r\n]+$/, "", s); return s }
		/^[ \t]*\[[^]]+\][ \t]*$/ {
			if (tolower(trim($0)) == "[" tolower(section) "]") found = 1
		}
		END { exit(found ? 0 : 1) }
	' "$DOWNLOADER_INI"
}

load_database_sections() {
	local section url
	DB_ORDER=()
	DB_URLS=()
	DB_FILTERS=()

	if [ -f "$DOWNLOADER_INI" ]; then
		while IFS=$'\t' read -r section url; do
			[ -n "$section" ] || continue
			url="$(strip_quotes "$url")"
			[ -n "$url" ] || continue
			DB_ORDER+=("$section")
			DB_URLS[$section]="$url"
			DB_FILTERS[$section]="$(strip_quotes "$(get_ini_value "$section" "filter")")"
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
		' "$DOWNLOADER_INI")
	fi

	if [ -z "${DB_URLS[distribution_mister]+x}" ]; then
		DB_ORDER=(distribution_mister "${DB_ORDER[@]}")
		DB_URLS[distribution_mister]="$DISTRIBUTION_DB_URL"
		DB_FILTERS[distribution_mister]="$(strip_quotes "$(get_ini_value "distribution_mister" "filter")")"
	fi

	if [ "$UNSTABLE_CORES_ENABLED" = "true" ] && [ -z "${DB_URLS[unstable_nightlies_folder]+x}" ]; then
		DB_ORDER+=("unstable_nightlies_folder")
		DB_URLS[unstable_nightlies_folder]="$UNSTABLE_DB_URL"
		DB_FILTERS[unstable_nightlies_folder]="$(strip_quotes "$(get_ini_value "unstable_nightlies_folder" "filter")")"
	fi
}

fetch_url_to_file() {
	local url="$1"
	local output="$2"
	if command -v curl >/dev/null 2>&1; then
		curl -fL --connect-timeout 15 --max-time 180 --retry 3 --retry-delay 3 "$url" -o "$output"
	else
		wget -q -O "$output" "$url"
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
		filter="${filter//[mister]/$GLOBAL_FILTER}"
		filter="${filter//[MiSTer]/$GLOBAL_FILTER}"
		filter="${filter//[MISTER]/$GLOBAL_FILTER}"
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
	local section category tag name path tags filterable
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
		if core_enabled_by_existing_filter "$section" "$category" "$tag" "$tags"; then
			CORE_ENABLED[$CORE_COUNT]="true"
		else
			CORE_ENABLED[$CORE_COUNT]="false"
		fi
		CORE_COUNT=$((CORE_COUNT + 1))
	done < "$CACHE_CORES"

	CORE_CACHE_LOADED="true"
	return 0
}

build_core_cache() {
	local tmp section url name raw json tag_map count db_count
	mkdir -p "$CACHE_DIR" || {
		echo "Cannot create $CACHE_DIR"
		return 1
	}
	: > "$CACHE_CORES"
	: > "$CACHE_DBS"
	tmp="$(mktemp -d)"

	load_database_sections
	db_count=0
	for section in "${DB_ORDER[@]}"; do
		url="${DB_URLS[$section]}"
		[ -n "$url" ] || continue
		name="$(safe_cache_name "$section")"
		raw="${tmp}/${name}.raw"
		json="${CACHE_DIR}/${name}.json"
		tag_map="${tmp}/${name}.tags"
		echo "Fetching $section"
		if ! fetch_url_to_file "$url" "$raw"; then
			echo "  failed: $url"
			continue
		fi
		if ! extract_db_json "$raw" "$json"; then
			echo "  not a Downloader DB: $url"
			continue
		fi
		write_tag_map "$json" "$tag_map"
		append_db_cores_to_cache "$section" "$json" "$tag_map"
		printf '%s\t%s\n' "$section" "$url" >> "$CACHE_DBS"
		db_count=$((db_count + 1))
	done
	rm -rf "$tmp"

	count="$(wc -l < "$CACHE_CORES" | tr -d ' ')"
	echo
	echo "Cached $count core entries from $db_count database(s)."
	load_core_cache
	DIRTY="true"
}

set_ini_key() {
	local section="$1"
	local key="$2"
	local value="$3"
	local tmp
	tmp="$(mktemp)"
	[ -f "$DOWNLOADER_INI" ] || : > "$DOWNLOADER_INI"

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
	' "$DOWNLOADER_INI" > "$tmp" && mv "$tmp" "$DOWNLOADER_INI"
}

remove_ini_key() {
	local section="$1"
	local key="$2"
	local tmp
	tmp="$(mktemp)"
	[ -f "$DOWNLOADER_INI" ] || return 0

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
	' "$DOWNLOADER_INI" > "$tmp" && mv "$tmp" "$DOWNLOADER_INI"
}

remove_ini_section() {
	local section="$1"
	local tmp
	tmp="$(mktemp)"
	[ -f "$DOWNLOADER_INI" ] || return 0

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
	' "$DOWNLOADER_INI" > "$tmp" && mv "$tmp" "$DOWNLOADER_INI"
}

set_defaults() {
	local key
	for key in "${CATEGORY_ORDER[@]}"; do
		CATEGORY_ENABLED[$key]="true"
	done
	for key in "${FEATURE_ORDER[@]}"; do
		FEATURE_ENABLED[$key]="true"
	done
	CUSTOM_INCLUDE_TAGS=()
	CUSTOM_EXCLUDE_TAGS=()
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

load_state() {
	set_defaults
	load_filter_state

	if section_exists "unstable_nightlies_folder"; then
		UNSTABLE_CORES_ENABLED="true"
	fi
	if [ -f "$UNSTABLE_MAIN_SCRIPT" ] && grep -q "Managed by downloader_manager.sh" "$UNSTABLE_MAIN_SCRIPT" 2>/dev/null; then
		UNSTABLE_MAIN_HELPER_ENABLED="true"
	fi
	GLOBAL_FILTER="$(strip_quotes "$(get_ini_value "mister" "filter")")"
	load_database_sections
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

	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		load_database_sections
		global_filter="$(build_global_filter)"
		if [ -n "$global_filter" ]; then
			set_ini_key "mister" "filter" "$global_filter"
		else
			remove_ini_key "mister" "filter"
		fi
		GLOBAL_FILTER="$global_filter"

		for section in "${DB_ORDER[@]}"; do
			[ "$section" = "unstable_nightlies_folder" ] && [ "$UNSTABLE_CORES_ENABLED" != "true" ] && continue
			set_ini_key "$section" "db_url" "${DB_URLS[$section]}"
			filter="$(build_section_core_filter "$section")"
			if [ -n "$filter" ]; then
				set_ini_key "$section" "filter" "$filter"
			else
				remove_ini_key "$section" "filter"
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

	sync
	DIRTY="false"
	echo "Saved: $DOWNLOADER_INI"
	return 0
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
		CORE_ENABLED[$i]="$state"
	done
	DIRTY="true"
}

toggle_core_index() {
	local index="$1"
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
					for ((index = 0; index < CORE_COUNT; index++)); do CORE_ENABLED[$index]="false"; done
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
	echo "MiSTer Downloader Manager"
	echo
	echo "INI: $DOWNLOADER_INI"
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
	printf '  %-18s %s\n' "Unstable cores" "$(status_word "$UNSTABLE_CORES_ENABLED")"
	printf '  %-18s %s\n' "Unstable main" "$(status_word "$UNSTABLE_MAIN_HELPER_ENABLED")"
	echo
	echo "Custom include tags:"
	echo -n "  "
	show_list CUSTOM_INCLUDE_TAGS
	echo "Custom exclude tags:"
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

custom_tags_menu() {
	local choice
	while true; do
		show_status
		echo
		echo "Custom tags"
		echo "  1. Add include tag"
		echo "  2. Remove include tag"
		echo "  3. Add exclude tag"
		echo "  4. Remove exclude tag"
		echo "  b. Back"
		echo
		echo "Note: include tags switch Downloader into explicit include mode."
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
					UNSTABLE_MAIN_HELPER_ENABLED="true"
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
	read -r choice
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
		echo "  1. Build/rebuild core cache"
		echo "  2. Core groups and individual cores"
		echo "  3. Repositories"
		echo "  4. Extras"
		echo "  5. Custom tags"
		echo "  6. Unstable"
		echo "  s. Save"
		echo "  q. Quit"
		echo
		printf 'Choice: '
		read -r choice
		case "$choice" in
			1)
				clear 2>/dev/null || true
				build_core_cache
				pause
				;;
			2) toggle_category_menu ;;
			3) repositories_menu ;;
			4) toggle_features_menu ;;
			5) custom_tags_menu ;;
			6) unstable_menu ;;
			s|S)
				clear 2>/dev/null || true
				if save_state; then
					pause
				else
					echo "Save failed."
					pause
				fi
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
	[ "$DIRTY" = "true" ] && line="${line}\nUnsaved changes."
	line="${line}\n\nCore groups:"
	for key in "${CATEGORY_ORDER[@]}"; do
		line="${line}\n  ${CATEGORY_LABELS[$key]}: $(category_status "$key")"
	done
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		line="${line}\n  Uncategorized: $(category_status "uncategorized")"
	fi
	line="${line}\n\nUnstable cores: $(status_word "$UNSTABLE_CORES_ENABLED")"
	line="${line}\nUnstable main helper: $(status_word "$UNSTABLE_MAIN_HELPER_ENABLED")"
	printf '%b' "$line"
}

dialog_build_cache() {
	local log tmp rc
	tmp="/tmp/downloader_manager_cache.$$"
	dialog_info "Building core cache..."
	build_core_cache > "$tmp" 2>&1
	rc=$?
	log="$(tail -n 22 "$tmp" 2>/dev/null)"
	rm -f "$tmp"
	if [ "$rc" -eq 0 ]; then
		dialog_msg "Core cache complete.\n\n${log}"
	else
		dialog_msg "Core cache failed.\n\n${log}"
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
	local choice index title prompt new_search
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		dialog_msg "Build the core cache first."
		return
	fi

	while true; do
		prepare_core_page_options "$category" "$search" "$page"
		title="Cores: ${category}"
		prompt="Select a core to toggle it. Use Search to filter the list."
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "$title" --cancel-label "Back" --menu "$prompt" 22 78 16 "${MENU_OPTIONS[@]}")" || return
		case "$choice" in
			search)
				new_search="$(capture_dialog dialog --backtitle "$__backtitle" --title "$title" --inputbox "Search by name, tag, repository, or path:" 9 68 "$search")" || true
				search="$new_search"
				page=0
				;;
			all_on)
				set_core_scope_state "$category" "$search" "true"
				;;
			all_off)
				set_core_scope_state "$category" "$search" "false"
				;;
			next)
				page=$((page + 1))
				;;
			prev)
				[ "$page" -gt 0 ] && page=$((page - 1))
				;;
			core:*)
				index="${choice#core:}"
				toggle_core_index "$index"
				;;
		esac
	done
}

dialog_core_groups_menu() {
	local choice key options=()
	if [ "$CORE_CACHE_LOADED" = "true" ]; then
		while true; do
			options=("all" "Browse all cores")
			for key in "${CATEGORY_ORDER[@]}"; do
				options+=("$key" "${CATEGORY_LABELS[$key]} [$(category_status "$key")]")
			done
			options+=("uncategorized" "Uncategorized [$(category_status "uncategorized")]")
			choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Core Groups" --cancel-label "Back" --menu "Browse and toggle cores by group." 20 74 12 "${options[@]}")" || return
			dialog_browse_cores_menu "$choice"
		done
	fi

	while true; do
		options=()
		for key in "${CATEGORY_ORDER[@]}"; do
			options+=("$key" "${CATEGORY_LABELS[$key]}" "$(dialog_onoff "${CATEGORY_ENABLED[$key]}")")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Core Groups" --separate-output --checklist "Build the core cache for individual core selection." 20 74 12 "${options[@]}")" || return
		for key in "${CATEGORY_ORDER[@]}"; do
			CATEGORY_ENABLED[$key]="false"
		done
		while IFS= read -r key; do
			[ -n "$key" ] && CATEGORY_ENABLED[$key]="true"
		done <<EOF
$choice
EOF
		DIRTY="true"
	done
}

dialog_repositories_menu() {
	local choice section options=()
	if [ "$CORE_CACHE_LOADED" != "true" ]; then
		dialog_msg "Build the core cache first."
		return
	fi
	while true; do
		options=()
		for section in "${DB_ORDER[@]}"; do
			options+=("$section" "$section [$(repository_status "$section")]")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Repositories" --cancel-label "Back" --menu "Select a repository to browse its cores." 20 78 12 "${options[@]}")" || return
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
	local choice index
	while true; do
		prepare_repository_page_options "$section" "$page"
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Repository: $section" --cancel-label "Back" --menu "Select a core to toggle it." 22 78 16 "${MENU_OPTIONS[@]}")" || return
		case "$choice" in
			all_on) set_repository_state "$section" "true" ;;
			all_off) set_repository_state "$section" "false" ;;
			next) page=$((page + 1)) ;;
			prev) [ "$page" -gt 0 ] && page=$((page - 1)) ;;
			core:*)
				index="${choice#core:}"
				toggle_core_index "$index"
				;;
		esac
	done
}

dialog_features_menu() {
	local choice key options=()
	while true; do
		options=()
		for key in "${FEATURE_ORDER[@]}"; do
			options+=("$key" "${FEATURE_LABELS[$key]}" "$(dialog_onoff "${FEATURE_ENABLED[$key]}")")
		done
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Extras" --separate-output --checklist "Toggle extra content filters." 22 74 14 "${options[@]}")" || return
		for key in "${FEATURE_ORDER[@]}"; do
			FEATURE_ENABLED[$key]="false"
		done
		while IFS= read -r key; do
			[ -n "$key" ] && FEATURE_ENABLED[$key]="true"
		done <<EOF
$choice
EOF
		DIRTY="true"
	done
}

dialog_add_tag() {
	local mode="$1"
	local tag
	tag="$(capture_dialog dialog --backtitle "$__backtitle" --title "Custom Tags" --inputbox "Tag to ${mode}:" 9 60)" || return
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
	tag="$(capture_dialog dialog --backtitle "$__backtitle" --title "Remove ${mode} Tag" --cancel-label "Back" --menu "Select a tag to remove." 18 64 10 "${options[@]}")" || return
	mapfile -t new_tags < <(remove_tag_from_array "$tag" "${tags_ref[@]}")
	tags_ref=("${new_tags[@]}")
	DIRTY="true"
}

dialog_custom_tags_menu() {
	local choice
	while true; do
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Custom Tags" --cancel-label "Back" --menu "Custom include tags switch Downloader into explicit include mode." 18 74 8 \
			"add_include" "Add include tag" \
			"remove_include" "Remove include tag" \
			"add_exclude" "Add exclude tag" \
			"remove_exclude" "Remove exclude tag" \
			"exclude_mra" "Exclude all MRA files")" || return
		case "$choice" in
			add_include) dialog_add_tag "include" ;;
			remove_include) dialog_remove_tag "include" CUSTOM_INCLUDE_TAGS ;;
			add_exclude) dialog_add_tag "exclude" ;;
			remove_exclude) dialog_remove_tag "exclude" CUSTOM_EXCLUDE_TAGS ;;
			exclude_mra)
				FEATURE_ENABLED[mras]="false"
				DIRTY="true"
				;;
		esac
	done
}

dialog_unstable_menu() {
	local choice key options=()
	while true; do
		options=(
			"cores" "Unstable cores DB -> ${FAT_ROOT}/_Unstable" "$(dialog_onoff "$UNSTABLE_CORES_ENABLED")"
			"main" "Unstable MiSTer main helper script" "$(dialog_onoff "$UNSTABLE_MAIN_HELPER_ENABLED")"
		)
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Unstable" --separate-output --checklist "Toggle unstable sources." 14 74 6 "${options[@]}")" || return
		UNSTABLE_CORES_ENABLED="false"
		UNSTABLE_MAIN_HELPER_ENABLED="false"
		while IFS= read -r key; do
			case "$key" in
				cores) UNSTABLE_CORES_ENABLED="true" ;;
				main) UNSTABLE_MAIN_HELPER_ENABLED="true" ;;
			esac
		done <<EOF
$choice
EOF
		DIRTY="true"
	done
}

dialog_save_state() {
	local tmp log rc
	tmp="/tmp/downloader_manager_save.$$"
	dialog_info "Saving downloader.ini..."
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

dialog_confirm_quit() {
	[ "$DIRTY" = "true" ] || return 0
	run_dialog dialog --backtitle "$__backtitle" --defaultno --yesno "Quit without saving?" 7 44
}

dialog_main_menu() {
	local choice prompt cache_text dirty_text
	while true; do
		if [ "$CORE_CACHE_LOADED" = "true" ]; then
			cache_text="Cache: ${CORE_COUNT} cores"
		else
			cache_text="Cache: not built"
		fi
		dirty_text=""
		[ "$DIRTY" = "true" ] && dirty_text=" | unsaved"
		prompt="${cache_text}${dirty_text}\n\n$(dialog_status_text)"
		choice="$(capture_dialog dialog --backtitle "$__backtitle" --title "Downloader Manager" --cancel-label "Quit" --menu "$prompt" 24 78 9 \
			"cache" "Build/rebuild core cache" \
			"cores" "Core groups and individual cores" \
			"repos" "Repositories" \
			"extras" "Cheats, filters, BIOS, docs, MRAs" \
			"tags" "Custom Downloader tags" \
			"unstable" "Unstable cores and main helper" \
			"save" "Save downloader.ini")"
		case $? in
			0)
				case "$choice" in
					cache) dialog_build_cache ;;
					cores) dialog_core_groups_menu ;;
					repos) dialog_repositories_menu ;;
					extras) dialog_features_menu ;;
					tags) dialog_custom_tags_menu ;;
					unstable) dialog_unstable_menu ;;
					save) dialog_save_state ;;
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
