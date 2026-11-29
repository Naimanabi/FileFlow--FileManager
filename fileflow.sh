#!/bin/bash

BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'
ITEMS=()
ITEM=""
MESSAGE=""

# Ask a yes/no question. Returns success only if the user types y or yes.
confirm() {
    read -rp "$1 (y/n): " answer
    if [ "$answer" = "y" ] || [ "$answer" = "Y" ] || [ "$answer" = "yes" ]; then
        return 0
    fi
    return 1
}

# Turn an item number into a name. The name is saved in ITEM.
get_item() {
    case "$1" in
        "")        MESSAGE="Error: Please give an item number, e.g. 'delete 2'."; return 1 ;;
        *[!0-9]*)  MESSAGE="Error: '$1' is not a number."; return 1 ;;
    esac
    if [ "$1" -lt 1 ] || [ "$1" -gt "${#ITEMS[@]}" ]; then
        MESSAGE="Error: Item $1 does not exist. Choose 1 to ${#ITEMS[@]}."
        return 1
    fi
    ITEM="${ITEMS[$1-1]}"
}

# Fill ITEMS with folders first, then files (hidden ones included)
load_items() {
    ITEMS=()
    shopt -s dotglob nullglob
    for entry in *; do
        if [ -d "$entry" ]; then
            ITEMS+=("$entry")
        fi
    done
    for entry in *; do
        if [ ! -d "$entry" ]; then
            ITEMS+=("$entry")
        fi
    done
    shopt -u dotglob nullglob
}

show_listing() {
    clear
    load_items
    echo -e "${BOLD}=================== FileFlow - File Manager ===================${NC}"
    echo " Current Directory: $(pwd)"
    echo -e "${BOLD}===============================================================${NC}"
    printf " ${BOLD}%-5s %-40s %s${NC}\n" "No." "Name" "Size"

    if [ "${#ITEMS[@]}" -eq 0 ]; then
        echo "   (this directory is empty)"
    fi

    for i in "${!ITEMS[@]}"; do
        item="${ITEMS[$i]}"
        if [ -d "$item" ]; then
            printf " %-5s %-40s %s\n" "$((i + 1))." "$item/" "-"
        else
            size=$(du -h "$item" 2>/dev/null | cut -f1)
            printf " %-5s %-40s %s\n" "$((i + 1))." "$item" "$size"
        fi
    done

    S="  ${DIM}|${NC}  "
    echo "---------------------------------------------------------------"
    echo -e " ${BOLD}COMMANDS:${NC}  ${DIM}(commands are not case-sensitive)${NC}"
    echo -e " CD ${DIM}N${NC}${S}COPY ${DIM}N${NC}${S}MOVE ${DIM}N${NC}${S}RENAME ${DIM}N NAME${NC}${S}DELETE ${DIM}N${NC}"
    echo -e " MAKE file ${DIM}NAME${NC}${S}MAKE folder ${DIM}NAME${NC}${S}BACK${S}HELP${S}QUIT"
    echo -e " ${DIM}N = item number  |  type \`help\` for full reference${NC}"
    if [ -n "$MESSAGE" ]; then
        echo
        echo " $MESSAGE"
        MESSAGE=""
    fi
    echo
}

show_help() {
    clear
    echo -e "${BOLD}============================ HELP ============================${NC}"
    echo " Commands are not case-sensitive. N = the item number in the list."
    echo " Hidden files and folders are always shown."
    echo
    echo -e "${BOLD} NAVIGATION${NC}"
    echo "  cd N               Open folder number N"
    echo "  cd PATH            Go to any path, e.g. 'cd /tmp' or 'cd ~'"
    echo "  back  or  cd ..    Go up to the parent folder"
    echo
    echo -e "${BOLD} FILE OPERATIONS${NC}"
    echo "  copy N [DEST]      Copy item N to DEST (asks for DEST if left out)"
    echo "  move N [DEST]      Move item N to DEST (asks for DEST if left out)"
    echo "  rename N NEWNAME   Rename item N in the same folder"
    echo "  delete N           Delete item N permanently (asks for confirmation)"
    echo "  make file NAME     Create a new empty file"
    echo "  make folder NAME   Create a new folder"
    echo
    echo -e "${BOLD} OTHER${NC}"
    echo "  help               Show this screen"
    echo "  quit  or  exit     Leave the file manager"
    echo
    read -rp " Press Enter to go back..."
}

do_cd() {
    target="$1"
    if [ -z "$target" ]; then
        target="$HOME"
    fi
    # If a number was given, use the item with that number
    case "$target" in
        *[!0-9]*) ;;
        *) get_item "$target" || return
           target="$ITEM" ;;
    esac
    if [ "$target" = "~" ]; then
        target="$HOME"
    fi

    if [ ! -d "$target" ]; then
        MESSAGE="Error: '$target' is not a directory."
    elif cd "$target" 2>/dev/null; then
        MESSAGE="Moved into $(pwd)"
    else
        MESSAGE="Error: Permission denied, cannot open '$target'."
    fi
}

do_copy() {
    get_item "$1" || return
    dest="$2"
    if [ -z "$dest" ]; then
        read -rp "Copy '$ITEM' to: " dest
    fi
    if [ -z "$dest" ]; then
        MESSAGE="Error: No destination given."
        return
    fi
    if cp -r -i -- "$ITEM" "$dest"; then
        MESSAGE="Copied '$ITEM' to '$dest'."
    else
        MESSAGE="Error: Could not copy '$ITEM'."
    fi
}

do_move() {
    get_item "$1" || return
    dest="$2"
    if [ -z "$dest" ]; then
        read -rp "Move '$ITEM' to: " dest
    fi
    if [ -z "$dest" ]; then
        MESSAGE="Error: No destination given."
        return
    fi
    if mv -i -- "$ITEM" "$dest"; then
        MESSAGE="Moved '$ITEM' to '$dest'."
    else
        MESSAGE="Error: Could not move '$ITEM'."
    fi
}

do_rename() {
    get_item "$1" || return
    new="$2"
    if [ -z "$new" ]; then
        read -rp "New name for '$ITEM': " new
    fi
    if [ -z "$new" ]; then
        MESSAGE="Error: No new name given."
    elif [ -e "$new" ]; then
        MESSAGE="Error: '$new' already exists."
    elif mv -- "$ITEM" "$new" 2>/dev/null; then
        MESSAGE="Renamed '$ITEM' to '$new'."
    else
        MESSAGE="Error: Could not rename '$ITEM'."
    fi
}

do_delete() {
    get_item "$1" || return
    if [ -d "$ITEM" ]; then
        echo "'$ITEM' is a folder. Everything inside it will also be deleted."
    fi
    if ! confirm "Delete '$ITEM' permanently?"; then
        MESSAGE="Delete cancelled."
        return
    fi
    if rm -rf -- "$ITEM" 2>/dev/null && [ ! -e "$ITEM" ]; then
        MESSAGE="'$ITEM' deleted."
    else
        MESSAGE="Error: Could not delete '$ITEM' (permission denied?)."
    fi
}

do_make() {
    type=$(echo "$1" | tr '[:upper:]' '[:lower:]')
    name="$2"
    if [ -z "$name" ]; then
        MESSAGE="Error: Usage is 'make file NAME' or 'make folder NAME'."
    elif [ -e "$name" ]; then
        MESSAGE="Error: '$name' already exists."
    elif [ "$type" = "file" ]; then
        touch -- "$name" 2>/dev/null && MESSAGE="File '$name' created." \
                                     || MESSAGE="Error: Could not create file '$name'."
    elif [ "$type" = "folder" ]; then
        mkdir -- "$name" 2>/dev/null && MESSAGE="Folder '$name' created." \
                                     || MESSAGE="Error: Could not create folder '$name'."
    else
        MESSAGE="Error: Unknown type '$1'. Use 'file' or 'folder'."
    fi
}

# Start in the folder given as an argument, if any
if [ -n "$1" ]; then
    cd "$1" 2>/dev/null || MESSAGE="Cannot open '$1'. Starting in $(pwd)."
fi

# Main loop: show the list, read a command, run it
while true; do
    show_listing
    read -rp " > " cmd arg1 arg2 || break
    cmd=$(echo "$cmd" | tr '[:upper:]' '[:lower:]')

    case "$cmd" in
        cd)         do_cd "$arg1" ;;
        back|..)    do_cd ".." ;;
        copy)       do_copy "$arg1" "$arg2" ;;
        move)       do_move "$arg1" "$arg2" ;;
        rename)     do_rename "$arg1" "$arg2" ;;
        delete)     do_delete "$arg1" ;;
        make)       do_make "$arg1" "$arg2" ;;
        help)       show_help ;;
        quit|exit)  echo "Goodbye!"; exit 0 ;;
        "")         ;;
        *)          MESSAGE="Error: Unknown command '$cmd'. Type 'help' to see all commands." ;;
    esac
done
