# The steps of durability-ping's in-game run, for amml's runner (docs/ingame.md in amml). A damaged pickaxe in the
# hand plays the alert; the clicks on the block under the player are printed, not checked.

# Types one chat command: `/` opens the chat with the slash, then the text and Enter
chat_command() {
  local text="$1" i
  post_key 191
  sleep 1
  for (( i = 0; i < ${#text}; i++ )); do
    post_char "${text:$i:1}" > /dev/null
  done
  post_key 13
  sleep 1
}

# The settings of the run: every tool is low, so the alert plays for the given pickaxe and the guard refuses its hit
ingame_setup() {
  local config
  config="$(mod_dir @alaydriem/durability-ping)/config"
  mkdir -p "$config"
  printf 'alert {\n  enabled = true\n  percent = 0\n  uses = 2000\n  volume = 0\n}\nblock {\n  enabled = true\n  percent = 0\n  uses = 2000\n}\n' \
    > "$config/config.hcl"
}

ingame_play() {
  wait_line modmanager "manager enabled" 180 || true
  wait_line durability-ping "durability-ping enabled" 60 || true
  wait_line durability-ping "attached to the mod manager" 120 || true
  wait_line loader 'top screen name .*hud_screen' 120 || return 0
  sleep 5
  alive || return 0
  # The steps: a damaged pickaxe into the hand (the alert), the view straight down, then left clicks on the block
  # under the player (the guard refuses each hit)
  echo "--- pickaxe"
  wait_line durability-ping "held read slot=" 20 || true
  chat_command "replaceitem entity @s slot.weapon.mainhand 0 iron_pickaxe 1 245"
  wait_line durability-ping "alert played" 20 || true
  # A hit on a block needs the game's mouse feed: a posted mouse message does not reach it in play, and the loader's
  # mouse injection waits for a real mouse feed, so the BlockBreakStart raise and the guard refusal are attended rows
  # (P2-18); the clicks are posted anyway and their lines are printed, not checked
  echo "--- hit (attended rows; printed, not checked)"
  chat_command "tp @s ~ ~ ~ 0 90"
  local try
  for try in 1 2 3; do
    alive || break
    post_click 0.5 0.5 > /dev/null
    sleep 2
  done
}

ingame_check() {
  local event
  check durability-ping "@alaydriem/durability-ping enabled" "load"
  check durability-ping "@alaydriem/durability-ping attached to the mod manager" "manager link"
  for event in block_break_start block_break_continue item_use attack item_use_on_block; do
    check loader "event offered .*\"player\.$event\"" "event offered player.$event"
  done
  check loader 'area adapter .*"inventory\.read"' "area adapter inventory.read"
  check durability-ping "held read slot=[0-8] " "held read (alert)"
  check durability-ping "alert played slot=[0-8] item=minecraft:iron_pickaxe remaining=5" "alert played for the given pickaxe (name and damage read)"
  info "attended: BlockBreakStart raise and guard refusal (P2-18)" "$(count_lines durability-ping 'action seen kind=player\.block_break_start') action seen, $(count_lines durability-ping 'guard refused') guard refused"
  return 0
}
