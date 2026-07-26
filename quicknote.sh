#!/bin/bash
NOTE_DIR="$HOME/notes"
mkdir -p "$NOTE_DIR"
FILE="$NOTE_DIR/$(date +%Y-%m-%d).md"
exec alacritty --class quicknote,quicknote -e micro "$FILE"
