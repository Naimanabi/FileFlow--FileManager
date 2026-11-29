# FileFlow

A lightweight, interactive command-line file manager written as a single Bash script. Items are listed as a numbered table, so you act on them by number instead of typing long file names. No dependencies beyond standard Unix tools, and the code uses only basic Bash so it is easy to read.

## Features

- Numbered listing (folders first, then files, alphabetical) with sizes
- Hidden files and folders are always shown
- Navigate, copy, move, rename, create files and folders
- Delete with a confirmation prompt
- Names with spaces work for `make`, `rename`, `copy` and `move`
- Input validation; errors never crash the program

## Requirements

Bash and standard Unix utilities (`cp`, `mv`, `rm`, `touch`, `mkdir`, `du`, `tr`).

## Usage

```bash
git clone https://github.com/Naimanabi/FileFlow--FileManager.git
cd fileflow
chmod +x fileflow.sh
./fileflow.sh [start_directory]
```

Run it with `./fileflow.sh` or `bash fileflow.sh`, not `sh fileflow.sh`: the script uses Bash features that `sh` does not support.

Type commands at the `>` prompt. `N` is the item number shown in the listing. Commands are not case-sensitive.

| Command | Description |
|---|---|
| `cd N` / `cd PATH` | Open folder N or go to a path (`cd` or `cd ~` goes home) |
| `back` | Go to the parent folder (also `cd ..`) |
| `copy N [DEST]` | Copy item N (folders with their contents) |
| `move N [DEST]` | Move item N |
| `rename N NEWNAME` | Rename item N |
| `delete N` | Delete item N after confirmation |
| `make file NAME` | Create an empty file |
| `make folder NAME` | Create a folder |
| `help` | Show the help screen |
| `quit` | Exit (also `exit`) |

If `DEST` or `NEWNAME` is left out, FileFlow asks for it.

## Safety

- `delete N` always asks for confirmation; only `y` or `yes` (any case) deletes. For a folder, it first warns that everything inside will also be deleted.
- Deletion is permanent: there is no trash folder.
- Copy/move asks before overwriting an existing file; rename never overwrites.

## Limitations

- `cd PATH` does not accept paths containing spaces.
- Item numbers change when the folder changes; read the number from the refreshed list before each command. There is no refresh command; `cd .` reloads the list.
