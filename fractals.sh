#!/usr/bin/env bash

### GLOBAL VARIBLES ###
# The characters to draw with. They are encoded in binary so they can be combined easily, one bit per possible direction:
# 0001 = 1 -> "╺" (left), 0010 = 2 -> "╻" (down), 0100 = 4 -> "╸" (right), 1000 = 8 -> "╹" (up)
# The rest of the characters are sums of these
chars_90_light=(" " "╶" "╷" "┌" "╴" "─" "┐" "┬" "╵" "└" "│" "├" "┘" "┴" "┤" "┼")
chars_90_heavy=(" " "╺" "╻" "┏" "╸" "━" "┓" "┳" "╹" "┗" "┃" "┣" "┛" "┻" "┫" "╋")
chars_90_rounded=(" " "╶" "╷" "╭" "╴" "─" "╮" "┬" "╵" "╰" "│" "├" "╯" "┴" "┤" "┼")
chars_90_double=(" " "╞" "╥" "╔" "╡" "═" "╗" "╦" "╨" "╚" "║" "╠" "╝" "╩" "╣" "╬")
chars_90_ascii=(" " "-" "|" "+" "-" "-" "+" "+" "|" "+" "|" "+" "+" "+" "+" "+")

# Same idea for fractals with 60 degree turns, using one bit per direction (6 bits, 64 characters):
# 1 -> right, 2 -> down-right, 4 -> down-left, 8 -> left, 16 -> up-left, 32 -> up-right
# There are no box-drawing characters for corners between a diagonal and a horizontal line (or between
# the two diagonals, other than "╳" when they cross), so those combinations are drawn as a point for now.
chars_60_light=(
  " " "╶" "╲" "•" "╱" "•" "•" "•" # 0-7
  "╴" "─" "•" "•" "•" "•" "•" "•" # 8-15
  "╲" "•" "╲" "•" "•" "•" "•" "•" # 16-23
  "•" "•" "•" "•" "•" "•" "•" "•" # 24-31
  "╱" "•" "•" "•" "╱" "•" "•" "•" # 32-39
  "•" "•" "•" "•" "•" "•" "•" "•" # 40-47
  "•" "•" "•" "•" "•" "•" "╳" "•" # 48-55
  "•" "•" "•" "•" "•" "•" "•" "•" # 56-63
)
chars_60_ascii=(
  " " "-" "\\" "*" "/" "*" "*" "*" # 0-7
  "-" "-" "*" "*" "*" "*" "*" "*" # 8-15
  "\\" "*" "\\" "*" "*" "*" "*" "*" # 16-23
  "*" "*" "*" "*" "*" "*" "*" "*" # 24-31
  "/" "*" "*" "*" "/" "*" "*" "*" # 32-39
  "*" "*" "*" "*" "*" "*" "*" "*" # 40-47
  "*" "*" "*" "*" "*" "*" "X" "*" # 48-55
  "*" "*" "*" "*" "*" "*" "*" "*" # 56-63
)

# Available values for each option
fractals=(hilbert levy carpet triangle snowflake antisnowflake gosper)
line_types=(heavy light rounded double ascii)
frame_rates=(5 10 20 50 100 200 500 1000 2000 5000)
orders=(0 1 2 3 4 5 6 7 8)
colors=(default red green yellow blue magenta cyan)

# Escape sequences associated with each color
declare -A color_esc_codes
color_esc_codes[red]="\e[31m"
color_esc_codes[green]="\e[32m"
color_esc_codes[yellow]="\e[33m"
color_esc_codes[blue]="\e[34m"
color_esc_codes[magenta]="\e[35m"
color_esc_codes[cyan]="\e[36m"
color_esc_codes[default]="\e[0m"

# Matrix that stores the code of the character currently printed at each x,y location. Needed so characters can be "summed up" when writing over them.
declare -A screen_chars

# This variable holds the entire fractal drawn so far so it can be reprinted when the color changes
full_string=""

### FUNCTION DEFINITIONS ###
show_help() {
  cat <<'EOF'
Usage: fractals.sh [OPTIONS] [FRACTAL]
       fractals.sh [OPTIONS] < definition.lsys
       cat definition.lsys | fractals.sh [OPTIONS]

Terminal screensaver that draws animated fractals. To cycle through all of
them, run: fractals.sh --cycle --reverse --gradient

The drawing is sized to fit the terminal; when it finishes, it stays on
screen until you restart or quit.

Provide either a built-in FRACTAL name or one custom definition on standard
input, not both. FRACTAL defaults to hilbert. Use random to choose a
fractal at startup.

Options:
  -h, --help              Show this help and exit.
  -o, --order N           Set the requested recursion depth (0-8).
                         Higher orders add detail. Values above 8 are capped;
                         the order is reduced further if needed to fit.
                         Default: the highest order that fits, up to 8.
  -c, --color COLOR       Set the drawing color (default: default).
                         Values: default, red, green, yellow, blue, magenta,
                         cyan, random. default uses the terminal's normal
                         text color; random chooses a color at startup.
  -g, --gradient          Draw with a truecolor rainbow gradient across the
                         fractal. Overrides --color while enabled.
  -l, --line-type TYPE    Set the line style (default: light).
                         Values: light (thin), heavy (thick), rounded
                         (rounded corners), double (double lines), ascii
                         (plain ASCII characters).
                         Fractals with 60° turns (eg. triangle, snowflake,
                         antisnowflake, gosper) support only light and ascii.
                         Use either when cycling through all fractals.
  -s, --segment-length N  Set the length of each drawn segment (positive
                         integer). Values below the minimum are clamped up.
                         Defaults to the minimum in print mode, or auto-sized
                         to fit the terminal otherwise.
  -f, --frame-rate N      Set the animation rate (default: 20).
                         Accepts integers from 1 to 5000. Each character
                         drawn or erased waits 1/N seconds for input;
                         actual speed also depends on rendering overhead.
  -i, --instant           Draw without animation delays. Keyboard controls
                         are available after the drawing finishes.
                         Cannot be combined with --cycle or --reverse.
  -p, --print             Print the compact fractal to standard output and
                         exit (default order: 2). Enabled automatically when
                         standard output is piped or redirected. Cannot be
                         combined with --cycle or --reverse.
  -C, --cycle             Draw each fractal in turn, then loop back to the
                         first. Starts with the selected fractal.
  -r, --reverse           After drawing, erase one character at a time in
                         reverse drawing order, then draw again. With
                         --cycle, erase before moving to the next fractal.

Fractals:
  hilbert        Hilbert curve (default).
                 Described by David Hilbert in 1891, following Giuseppe
                 Peano's 1890 space-filling curve. Its repeated right-angle
                 turns approach a curve that fills a square in the limit.

  levy           Levy C curve.
                 Named after Paul Levy, who studied its self-similarity in
                 1938, following work by Ernesto Cesaro (1906) and Georg
                 Faber (1910). Repeated bends form a curling, C-like shape.
                 Here we use a modified version that skips every other step,
                 since the steps in between need 45° turns.

  carpet         Sierpinski carpet.
                 Described by Waclaw Sierpinski in 1916. Divide a square
                 into nine smaller squares, remove the center, and repeat
                 on the remaining eight to create a lace-like pattern.

  triangle       Sierpinski triangle (also called the Sierpinski gasket).
                 Described by Waclaw Sierpinski in 1915, though similar
                 patterns appeared in art centuries earlier. Repeatedly
                 removing central triangles leaves three smaller copies.

  snowflake      Koch snowflake.
                 Based on Helge von Koch's 1904 curve, an early example of
                 a continuous curve with no tangent anywhere. Adding
                 triangular bumps gives infinite perimeter but finite area
                 in the limit.

  antisnowflake  Koch antisnowflake.
                 An inward-facing variant of Koch's 1904 construction:
                 triangular notches point into the original triangle
                 instead of outward, producing a snowflake's counterpart.

  gosper         Gosper curve (also called the flowsnake).
                 Discovered by Bill Gosper and popularized by Martin Gardner
                 in 1976. Each segment is replaced by seven smaller ones,
                 filling a region with a fractal boundary.

  random         Choose one of the seven fractals at startup.

Custom definitions:
  A definition describes an L-system: a starting text (the axiom) and rules
  that replace its symbols. The rules are applied once per order, plus one
  extra time if the axiom has no F or G. The result is then read from left
  to right as drawing instructions, starting out facing right.

  Symbols:
    F, G         Draw one segment forward.
    f, g         Move one segment forward without drawing.
    +            Turn clockwise by turn_angle.
    -            Turn counterclockwise by turn_angle.
    A to E       Draw nothing; they only exist to be replaced.

  Fields, written as key=value, one per line (case-sensitive):
    axiom                 Starting text. Required.
    A to G, f, g          Rule for that symbol. Without a rule, A to E are
                          removed and the others stay as they are.
    turn_angle            60 or 90 degrees (default: 90). For 120° turns,
                          use 60 and write ++ or --. Alias: angle.
    initial_angle         Starting direction, in degrees clockwise from
                          facing right. Must be a multiple of turn_angle
                          (default: 0).
    initial_x, initial_y  Starting point, measured from the top left corner
                          (default: 0.0). A single number is a fraction of
                          the drawing's size; an array is a distance in
                          segments for each order.
    scale                 Size of the drawing. A single whole number is how
                          much it grows with each order; an array is the
                          size in segments for each order. Required, unless
                          scale_x and scale_y set the width and height.

  Arrays are nine whole numbers in parentheses, separated by spaces, for
  orders 0 to 8. Comments start with # or ;. Values may be quoted. The
  branching symbols [ and ] are not supported.

  Example (Hilbert curve):
    axiom=A
    A=+BF-AFA-FB+
    B=-AF+BFB+FA-
    turn_angle=90
    initial_angle=0
    initial_x=0.0
    initial_y=0.0
    scale=(1 3 7 15 31 63 127 255 511)

  For a longer explanation, see CUSTOM DEFINITIONS in the man page.

Keyboard controls:
  Left / Right   Switch to the previous / next fractal, resetting its order
                 to the highest that fits the terminal (up to 8). A custom
                 definition on standard input is added to the end of the
                 fractal list for the session.
  Up / Down      Increase / decrease the order and redraw (subject to fit).
  + / -          Increase / decrease the animation rate through presets:
                 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000.
  c              Cycle through colors without restarting the drawing.
                 Exits gradient mode if active.
  g              Toggle gradient mode without restarting the drawing.
  p              Pause / resume animation.
  r              Restart the current fractal with the current options.
  q              Quit, clear the screen, and restore the cursor and echo.
                 Letter controls also accept uppercase.

Examples:
  fractals.sh
  fractals.sh --order 3 --color cyan hilbert
  fractals.sh --instant --line-type ascii triangle
  fractals.sh --cycle --reverse --gradient
  fractals.sh --cycle --reverse --frame-rate 100
  fractals.sh --color random random
  fractals.sh --instant < definition.lsys
  cat definition.lsys | fractals.sh --order 4
  fractals.sh --print --order 2 hilbert

Requires bash 4.3 or later, awk, tput and stty.
EOF
}

definition_error() {
  printf 'Invalid stdin definition (line %s): %s\n' "$definition_line" "$1" >&2
  return 1
}

parse_custom_definition() {
  local line field value quote
  local definition_line=0
  local -A seen=()
  unset axiom A B C D E F G f g scale scale_x scale_y initial_x initial_y initial_angle turn_angle
  initial_x=0.0
  initial_y=0.0
  initial_angle=0
  turn_angle=90
  while IFS= read -r line || [[ -n $line ]]; do
    (( definition_line++ ))
    line=${line%%[;#]*}
    line=${line#"${line%%[![:space:]]*}"}
    line=${line%"${line##*[![:space:]]}"}
    [[ -z $line ]] && continue
    if [[ $line != *=* ]]; then
      definition_error 'Expected key=value.'
      return 1
    fi
    field=${line%%=*}
    field=${field%"${field##*[![:space:]]}"}
    value=${line#*=}
    value=${value#"${value%%[![:space:]]*}"}
    case $field in
      angle) field=turn_angle ;;
      axiom|turn_angle|initial_angle|initial_x|initial_y|scale|scale_x|scale_y|A|B|C|D|E|F|G|f|g) ;;
      *) definition_error "Unknown field: $field."; return 1 ;;
    esac
    if [[ ${seen[$field]+present} ]]; then
      definition_error "Duplicate field: $field."
      return 1
    fi
    seen[$field]=$definition_line
    quote=${value:0:1}
    if [[ $quote == \" || $quote == \' ]]; then
      if (( ${#value} < 2 )) || [[ ${value: -1} != "$quote" ]]; then
        definition_error "Unterminated quoted value for $field."
        return 1
      fi
      value=${value:1:${#value}-2}
    fi
    case $field in
      axiom|A|B|C|D|E|F|G|f|g)
        [[ $value =~ ^[A-Gfg+-]+$ ]] || { definition_error "$field must be a nonempty string of A-G, f, g, + and -."; return 1; }
        printf -v "$field" '%s' "$value"
        ;;
      turn_angle)
        [[ $value == 60 || $value == 90 ]] || { definition_error 'turn_angle (or angle) must be 60 or 90 degrees.'; return 1; }
        turn_angle=$value
        ;;
      initial_angle)
        [[ $value =~ ^-?[0-9]+$ ]] || { definition_error 'initial_angle must be an integer.'; return 1; }
        initial_angle=$(( (value % 360 + 360) % 360 ))
        ;;
      scale|scale_x|scale_y)
        if [[ $value =~ ^\([[:space:]]*([1-9][0-9]*([[:space:]]+[1-9][0-9]*){8})[[:space:]]*\)$ ]]; then
          read -r -a "$field" <<< "${BASH_REMATCH[1]}"
        elif [[ $value =~ ^[1-9][0-9]*$ ]]; then
          printf -v "$field" '%s' "$value"
        else
          definition_error "$field must be a positive integer or a nine-entry array."
          return 1
        fi
        ;;
      initial_x|initial_y)
        if [[ $value =~ ^\([[:space:]]*(-?[0-9]+([[:space:]]+-?[0-9]+){8})[[:space:]]*\)$ ]]; then
          read -r -a "$field" <<< "${BASH_REMATCH[1]}"
        elif [[ $value =~ ^-?[0-9]+(\.[0-9]+)?$ ]]; then
          printf -v "$field" '%s' "$value"
        else
          definition_error "$field must be a decimal number or a nine-entry integer array."
          return 1
        fi
        ;;
    esac
  done <<< "$1"
  [[ -n $axiom ]] || { definition_error 'A nonempty axiom is required.'; return 1; }
  if [[ ! ${seen[scale]+present} ]] && { [[ ! ${seen[scale_x]+present} ]] || [[ ! ${seen[scale_y]+present} ]]; }; then
    definition_error 'Provide scale, or both scale_x and scale_y.'
    return 1
  fi
  if (( initial_angle % turn_angle != 0 )); then
    definition_line=${seen[initial_angle]}
    definition_error 'initial_angle must be a multiple of turn_angle.'
    return 1
  fi
  return 0
}

# Function that checks if a variable is an array
is_array() {
  [[ $(declare -p "$1" 2>/dev/null) == "declare -a"* ]]
}

# Function that extracts a random element from an array
get_random() {
  local -n array=$1
  random_item="${array[RANDOM % ${#array[@]}]}"
  echo $random_item
}

# Function that gets the next or previous element of an array.
# For strings, it finds the index of the current value and adds (or substracts) 1 to it with wrapping.
# For numbers, it returns the first value that is greater (or less than) the current one and doesn't wrap.
cycle() {
  local -n array=$2
  local -n current=$3
  if [[ "$current" =~ ^-?[0-9]+$ ]]; then
   case $1 in 
      +)
        for item in "${array[@]}"; do
          if (( item > current )); then
            current=$item
            break
          fi
        done
      ;;
      -)
        for (( idx=${#array[@]}-1; idx>=0; idx-- )); do
          item=${array[idx]}
          if (( item < current )); then
            current=$item
            break
          fi
        done
      ;;
    esac
  else
    case $1 in 
      +)
        for idx in "${!array[@]}"; do
          if [[ "${array[$idx]}" == "$current" ]]; then
            next_idx=$(( (idx + 1) % ${#array[@]} ))
            current="${array[$next_idx]}"
            break
          fi
        done
      ;;
      -)
        for idx in "${!array[@]}"; do
          if [[ "${array[$idx]}" == "$current" ]]; then
            next_idx=$(( (idx - 1) % ${#array[@]} ))
            current="${array[$next_idx]}"
            break
          fi
        done
      ;;
    esac
  fi
}

# Function that expands the axiom string based on the rules
expand(){
  local i char replacement
  local expanded=""
  for (( i=0; i < ${#axiom}; i++ )); do
    char=${axiom:i:1}
    case $char in
      A|B|C|D|E)
        replacement=${!char}
        expanded+=${replacement} ;;
      F|G|f|g)
        replacement=${!char}
        expanded+=${replacement:-$char} ;;
      *)
        expanded+=${char} ;;
    esac
  done
  axiom=$expanded
}

# Function that rotates the character one turn (90 or 60 degrees) clockwise or counterclockwise
# Since the chracters are encoded in binary, this is achieved by multiplying or dividing by 2
rotate_char(){
  local -n char=$2
  case $1 in
    +) 
      (( char *= 2 ))
      (( char = char >= 2 ** num_directions ? 1 : char ));;
    -)
      (( char /= 2 ))
      (( char = char < 1 ? 2 ** ($num_directions - 1) : char ));;
  esac
}

# Function that rotates the character 180 degre i.e. half a full turn (two 90° tuns or three 60° turns)
opposite_char(){
  local i
  local -n char=$2
  char=$1
  for ((i=0; i<num_directions/2; i++)); do
    rotate_char '+' "$2"
  done
}

# Function that draws the fractal based on the expanded axiom string
draw(){
  x=$initial_x
  y=$initial_y
  in_char=0
  out_char=$(( 2 ** ( $initial_angle / turn_angle) ))
  local i
  for ((i = 0; i < ${#axiom}; i++)); do
    case "${axiom:i:1}" in
      +)
        rotate_char '+' out_char
        ;;
      -)
        rotate_char '-' out_char
        ;;
      F|G)
        forward true
        ;;
      f|g)
        forward false
    esac
  done
  out_char=0
  print_char
}

# Moves forward, optionally drawing
forward(){
  local draw_edge=$1 # whether to print an edge or only move

  # Complete previous edge if necessary
  if [[ $draw_edge == true ]]; then
    print_char
    opposite_char "$out_char" in_char
  else
    if (( in_char != 0 )); then
      out_char=0 print_char
    fi
    in_char=0
  fi

  local i
  if (( turn_angle == 90 )); then
    case $out_char in
      1)
        (( x ++ ))
        for ((i = 0; i < 2*segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x ++ ))
        done;;
      2)
        (( y ++ ))
        for ((i = 0; i < segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( y ++ ))
        done;;
      4)
        (( x -- ))
        for ((i = 0; i < 2*segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x -- ))
        done;;
      8)
        (( y -- ))
        for ((i = 0; i < segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( y -- ))
        done;;
    esac
  elif (( turn_angle == 60 )); then
    case $out_char in
      1)
        (( x++ ))
        for ((i = 0; i < 2*segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x ++ ))
        done;;
      2)
        (( x++, y++ ))
        for ((i = 0; i < segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x++, y++ ))
        done;;
      4)
        (( x--, y++ ))
        for ((i = 0; i < segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x--, y++ ))
        done;;
      8)
        (( x-- ))
        for ((i = 0; i < 2*segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x-- ))
        done;;
      16)
        (( x--, y-- ))
        for ((i = 0; i < segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x--, y-- ))
        done;;
      32)
        (( x++, y-- ))
        for ((i = 0; i < segment_length-1; i++)); do
          if [[ $draw_edge == true ]]; then
            print_char
          fi
          (( x++, y-- ))
        done;;
    esac
  fi
}

# Function that prints a character with a certain color in the given position
print_char(){
  # Handle keyboard input
  if [[ ! $instant && ! $print_mode ]]; then
    handle_controls
  fi

  # Get the character currently at the given screen position
  position="$x,$y"
  current_char=${screen_chars[$position]:-0}

  # Get the character to print by adding up the "in character", the "out character" and the current character.
  # Since the characters are encoded in binary, this is achieved by using the bitwise OR operator
  char_code=$(( $in_char | $out_char | $current_char ))
  char=${chars[$char_code]}

  # Record the new char code in the screen matrix
  screen_chars[$position]=$char_code

  # Get the escape code for the current color
  if [[ $gradient ]]; then
    set_gradient_esc_code "$x" "$y"
  else
    esc_code="${color_esc_codes[$color]}"
  fi
  
  # Store the character in the full_string variable
  full_string+=$'\e['"${y};${x}H${char}"
  
  # Print the character at the specified position. If instant mode or print mode is enabled
  # this is skipped so the whole fractal can be printed all at once at the end
  if [[ ! $instant && ! $print_mode ]]; then
    printf "\e[%d;%dH%b%s" "$y" "$x" "$esc_code" "$char"
  fi
}

# Gets the color at a particular point for the rainbow gradient mode. It averages the
# colors of the 6 anchor points weighted by their squared distance to the current point.
set_gradient_esc_code(){
  local px=$1 py=$2
  local i dx dy d2 weight
  local sum_r=0 sum_g=0 sum_b=0 sum_weights=0
  local r g b max

  # Iterate over the anchor points
  for (( i = 0; i < 6; i++ )); do
    # Calculate the squared Euclidean distance between the anchor point and the current point
    (( dx = px - gradient_x[i] ))
    (( dy = (py - gradient_y[i]) * 2 ))
    (( d2 = dx * dx + dy * dy ))

    # If the distance is 0 the current point is exactly at the anchor point so we just copy
    # the color of the anchor.
    if (( d2 == 0 )); then  
      r=${gradient_r[i]}
      g=${gradient_g[i]}
      b=${gradient_b[i]}
      sum_weights=0
      break
    fi

    # Calculate the weight based on the distance. Bash does not support floating point
    # arithmetic, so we multiply by a factor of 100000000 and use integer arithmetic.
    (( weight = d2 > 100000000 ? 1 : 100000000 / d2 ))

    # Add the weighted color to the sum
    (( sum_r += weight * gradient_r[i] ))
    (( sum_g += weight * gradient_g[i] ))
    (( sum_b += weight * gradient_b[i] ))
    (( sum_weights += weight ))
  done

  # If the sum of weights is greater than 0 (meaning the current point is not exactly at
  # an anchor point), we calculate the weighted average
  if (( sum_weights > 0 )); then
    (( r = sum_r / sum_weights, g = sum_g / sum_weights, b = sum_b / sum_weights ))
  fi

  # Normalize the color values to the range [0, 255] to preserve brightness
  (( max = r > g ? r : g ))
  (( max = b > max ? b : max ))
  if (( max > 0 )); then
    (( r = r * 255 / max, g = g * 255 / max, b = b * 255 / max ))
  fi

  esc_code=$'\e'"[38;2;${r};${g};${b}m"
}

# Goes through the full string and updates the color of each character using set_gradient_esc_code
reprint_gradient(){
  local entry coords py px glyph esc_code out=""
  while IFS= read -r entry; do
    [[ -z $entry ]] && continue
    coords=${entry%%H*}
    glyph=${entry#*H}
    py=${coords%;*}
    px=${coords#*;}
    set_gradient_esc_code "$px" "$py"
    out+=$'\e['"${py};${px}H${esc_code}${glyph}"
  done <<< "${full_string//$'\e['/$'\n'}"
  printf '%s' "$out"
}

# Prints the whole fractal to stdout for print mode. It goes through the screen matrix
# and prints each character with its corresponding color line by line.
print_fractal_stdout(){
  local px py code glyph line out=""
  local esc_code solid_esc=""
  if [[ ! $gradient && $color != default ]]; then
    printf -v solid_esc '%b' "${color_esc_codes[$color]}"
  fi

  for (( py = box_top; py <= box_bottom; py++ )); do
    line=""
    for (( px = box_left; px <= box_right; px++ )); do
      code=${screen_chars["$px,$py"]:-0}
      glyph=${chars[$code]}
      if [[ $gradient && $code -ne 0 ]]; then
        set_gradient_esc_code "$px" "$py"
        line+="${esc_code}${glyph}"
      else
        line+="$glyph"
      fi
    done
    line=${line%"${line##*[![:space:]]}"}
    if [[ -n $line ]]; then
      if [[ $gradient ]]; then
        line+=$'\e[0m'
      elif [[ -n $solid_esc ]]; then
        line="${solid_esc}${line}"$'\e[0m'
      fi
    fi
    out+="${line}"$'\n'
  done

  # Strip trailing newlines
  while [[ $out == *$'\n\n' ]]; do
    out=${out%$'\n'}
  done

  printf '%s' "$out"
}

# Erase the fractal one character at a time, starting from the end 
reverse(){
  # This regular expresions matches the last character on the string, including its escape sequences (ie. \e[<y>;<x>H<glyph>)
  local item_re=$'(.*)\e\\[([0-9]+);([0-9]+)H(.)$' 

  while [[ $full_string =~ $item_re ]]; do
    local remaining=${BASH_REMATCH[1]} # full string witout the last character 
    
    # Position of the last character
    local y=${BASH_REMATCH[2]}
    local x=${BASH_REMATCH[3]}
    
    handle_controls
    full_string=$remaining
    
    # Print a space at the postion of the last character to erase it
    printf '\e[%d;%dH ' "$y" "$x"
  done
}

# Function that handles keyboard input. It is called every time a character is printed
handle_controls(){
  if [[ $pause ]]; then
    read -s -n 1 2>/dev/null # If pause is true we use read with no timeout
  else
    read -s -n 1 -t "$timeout" 2>/dev/null # Read input and pause according to frame rate
  fi

  # Handle escape character
  key=$REPLY
  if [[ $key == $'\e' ]]; then
    read -s -n 2 -t 0.05 key_suffix 2>/dev/null
    key+=$key_suffix
  fi

  case "$key" in
    c|C) 
      gradient=
      # Cycle to the next color in the colors array
      cycle + colors color
      # Reprint the fractal with the new color
      esc_code="${color_esc_codes[$color]}"
      printf '%b%s' "$esc_code" "$full_string";;
    g|G)
      if [[ $gradient ]]; then
        gradient=
        esc_code="${color_esc_codes[$color]}"
        printf '%b%s' "$esc_code" "$full_string"
      else
        gradient=true
        reprint_gradient
      fi;;
    $'\e[A')
      # Increase order
      cycle + orders order
      restart;;
    $'\e[B')
      # Decrease order
      cycle - orders order
      restart;;
    $'\e[C')
      # Switch to next fractal when pressing the right arrow key
      cycle + fractals fractal_name
      order=  # Unset order to use the default
      restart;;
    $'\e[D')
      # Switch to previous fractal when pressing the left arrow key
      cycle - fractals fractal_name
      order=  # Unset order to use the default
      restart;;
    +)
      # Increase frame rate
      cycle + frame_rates frame_rate
      timeout=$(awk -v frame_rate="$frame_rate" 'BEGIN { printf "%.6f", 1 / frame_rate }');;
    -)
      # Decrease frame rate
      cycle - frame_rates frame_rate
      timeout=$(awk -v frame_rate="$frame_rate" 'BEGIN { printf "%.6f", 1 / frame_rate }');;
    p|P)
      # Pause until p is pressed again
      if [[ ! $pause ]]; then
        pause=true
        while [[ $pause ]]; do
          handle_controls
        done
      else
        pause=
      fi
      ;;
    r|R)
      order=$requested_order
      restart;;
    q|Q)
      quit;;
  esac
}

# Clears the screen and starts redrawing from the begining, preserving all current options.
# Replaces the current process instead of returning and trying to call draw again.
restart() {
  exec "$BASH" "$0" \
    --color "$color" \
    --line-type "$line_type" \
    --frame-rate "$frame_rate" \
    ${order:+--order $order} \
    ${requested_segment_length:+--segment-length $requested_segment_length} \
    ${gradient:+--gradient} \
    ${instant:+--instant} \
    ${cycle:+--cycle} \
    ${reverse:+--reverse} \
    "$fractal_name"
}

# Quit the program
quit() {
  tput sgr0 # Reset color
  tput clear # Clear terminal
  tput cnorm # Restore cursor
  stty echo # Restore echo
  exit 0
}

### INPUT ARGUMENTS ###
# Parse command-line options
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help)
      show_help
      exit 0
      ;;
    -o|--order)
      order="$2"
      if [[ ! $order =~ ^(0|[1-9][0-9]*)$ ]]; then
        echo "Invalid order: $order. Order must be a non-negative integer." >&2
        exit 1
      fi
      shift 2
      ;;
    -c|--color)
      color="$2"
      if [[ $color == "random" ]]; then
        color=$(get_random colors)
      elif [[ ! " ${colors[*]} " =~ " $color " ]]; then
        echo "Invalid color: $color. Available colors: ${colors[*]}"
        exit 1
      fi
      shift 2
      ;;
    -g|--gradient)
      gradient=true
      shift 1
      ;;
    -l|--line-type)
      line_type="$2"
      if [[ ! " ${line_types[*]} " =~ " $line_type " ]]; then
        echo "Invalid line type: $line_type. Available line types: ${line_types[*]}"
        exit 1
      fi
      shift 2
      ;;
    -s|--segment-length)
      requested_segment_length="$2"
      if [[ ! $requested_segment_length =~ ^[1-9][0-9]*$ ]]; then
        echo "Invalid segment length: $requested_segment_length. Segment length must be a positive integer."
        exit 1
      fi
      shift 2
      ;;
    -f|--frame-rate)
      frame_rate="$2"
      shift 2
      ;;
    -i|--instant)
      if [[ $cycle || $reverse ]]; then
        echo "Invalid flag combination: --instant doesn't work with --cycle or --reverse"
        exit 1
      fi
      instant=true
      shift 1
      ;;
    -p|--print)
      print_mode=true
      shift 1
      ;;
    -C|--cycle)
      if [[ $instant ]]; then
        echo "Invalid flag combination: --instant doesn't work with --cycle or --reverse"
        exit 1
      fi
      cycle=true
      shift 1
      ;;
    -r|--reverse)
      if [[ $instant ]]; then
        echo "Invalid flag combination: --instant doesn't work with --cycle or --reverse"
        exit 1
      fi
      reverse=true
      shift 1
      ;;
    -*)
      echo "Unknown option: $1"
      exit 1
      ;;
    *) 
    # First non-option = positional argument
      if [[ -n ${fractal_name+x} ]]; then
        echo "Unexpected positional argument: $1. Only one fractal name may be provided."
        exit 1
      fi
      fractal_name="$1" 
      if [[ $fractal_name == "random" ]]; then
        fractal_name=$(get_random fractals)
      fi
      shift
      ;;
  esac
done

# If stdout is not a terminal (piped or redirected), enable print mode
if [[ ! -t 1 ]]; then
  print_mode=true
fi

# Quit properly on Ctrl+C. It has to be done while exiting because read, which is usually what gets
# interrupted, restores the terminal settings it found (without echo) after the trap runs
if [[ ! $print_mode ]]; then
  trap 'trap quit EXIT; exit' INT TERM
fi

if [[ $print_mode && ( $cycle || $reverse ) ]]; then
  echo "Invalid flag combination: --print doesn't work with --cycle or --reverse" >&2
  exit 1
fi

# Check if stdin is a pipe or file
if [[ -p /dev/stdin || -f /dev/stdin ]]; then
  if [[ -n ${fractal_name+x} ]]; then
    printf '%s\n' 'Provide either a definition on stdin or a positional fractal name, not both.' >&2
    exit 1
  fi
  custom_definition=
  if IFS= read -r -d '' custom_definition; then
    printf '%s\n' 'Invalid stdin definition: NUL bytes are not supported.' >&2
    exit 1
  fi
  # If not in print mode, reattach stdin to keyboard input
  if [[ ! $print_mode ]]; then
    exec </dev/tty
  fi
  export custom_definition
  fractal_name=custom
fi

if [[ -n ${custom_definition+x} ]]; then
  fractals+=(custom)
fi

requested_order=$order # Remember the order the user asked for, since it can be reduced below to fit the terminal

# Set default values
color=${color:-default}
line_type=${line_type:-light}
if [[ $print_mode ]]; then
  order=${order:-2} # In print mode, we use a lower default since order is not capped by terminal dimensions
else
  order=${order:-8} # If order is not defined the max value will be used
fi
[[ $order == [0-8] ]] || order=8 # Order can't be higher than 8. Compared as text so huge numbers don't overflow
frame_rate=${frame_rate:-20}
if [[ ! $frame_rate =~ ^[1-9][0-9]*$ ]]; then
  echo "Invalid frame rate: $frame_rate. Frame rate must be a positive integer."
  exit 1
fi
if [[ $frame_rate -gt 5000 ]]; then
  echo "Invalid frame rate: $frame_rate. Maximum frame rate is 5000."
  exit 1
fi
timeout=$(awk -v frame_rate="$frame_rate" 'BEGIN { printf "%.6f", 1 / frame_rate }')
fractal_name=${fractal_name:-hilbert}

# Set L-system related variables for each fractal name
case $fractal_name in
  hilbert)
    axiom="A"
    A="+BF-AFA-FB+"
    B="-AF+BFB+FA-"
    initial_angle=0
    initial_x="0.0"
    initial_y="0.0"
    scale=(1 3 7 15 31 63 127 255 511);;
  levy)
    axiom="+F-FF-F+"
    F="+F-FF-F+"
    initial_angle=0
    initial_y=(0 0 1 3 7 15 31 63 127)
    initial_x=(0 1 3 7 15 31 63 127 255)
    scale_x=(2 6 14 30 62 126 254 510 1022)
    scale_y=(1 3 8 18 38 78 158 318 638);;
  carpet)
    axiom="F"
    F="F-F+F+F+f-F-F-F+F"
    f="fff"
    initial_angle=0
    initial_x="0.0"
    initial_y="0.5"
    scale_x=3
    scale_y=(1 2 8 26 80 242 728 2186 6560);;
  triangle)
    axiom="F--G--G"
    F="F--G++F++G--F"
    G="GG"
    turn_angle=60
    initial_angle=0
    initial_x="0.0"
    initial_y="1.0"
    scale=2;;
  snowflake)
    axiom="F--F--F"
    F="F+F--F+F"
    turn_angle=60
    initial_angle=0
    initial_x="0.0"
    initial_y=(1 3 9 27 81 243 729 2187 6561)
    scale_x=3
    scale_y=(1 4 12 36 108 324 972 2916 8748);;
  antisnowflake)
    axiom="F--F--F"
    F="F-F++F-F"
    turn_angle=60
    initial_angle=0
    initial_x="0.0"
    initial_y="1.0"
    scale=3;;
  gosper)
    axiom="F"
    F="F-G--G+F++FF+G-"
    G="+F-GG--G-F++F+G"
    turn_angle=60
    initial_angle=0
    initial_x=(0 0 2 10 37 119 355 1038 2801)
    initial_y=(0 2 8 24 62 156 367 764 1521)
    scale_x=(1 3 8 21 58 151 387 1070 2833)
    scale_y=(1 2 8 24 62 172 470 1190 3202);;
  custom)
    if [[ -z ${custom_definition+x} ]]; then
      echo "Unknown fractal name: $fractal_name"
      exit 1
    fi
    parse_custom_definition "$custom_definition" || exit 1;;
  *) 
    echo "Unknown fractal name: $fractal_name"
    exit 1;;
esac

# Set the character table and number of possible directions based on the turn angle and line type
# Only 60 and 90 degrees are supported, for 120 degrees you can use '++' or '--' with 60 degrees
turn_angle=${turn_angle:-90}
num_directions=$(( 360 / turn_angle ))
case $turn_angle in
  90)
    case $line_type in
      light) chars=("${chars_90_light[@]}");;
      heavy) chars=("${chars_90_heavy[@]}");;
      rounded) chars=("${chars_90_rounded[@]}");;
      double) chars=("${chars_90_double[@]}");;
      ascii) chars=("${chars_90_ascii[@]}");;
    esac;;
  60)
    chars=("${chars_60_heavy[@]}")
    case $line_type in
      light) chars=("${chars_60_light[@]}");;
      heavy|rounded|double)
        echo "Wrong line type: $line_type. Only \"light\" and \"ascii\" are available for 60° fractals."
        exit 1;;
      ascii) chars=("${chars_60_ascii[@]}");;
    esac;;
esac

# If scale is defined it replaces the values for scale_x and scale_y
if [[ -n $scale ]]; then
  if $(is_array scale); then
    scale_x=("${scale[@]}")
    scale_y=("${scale[@]}")
  else
    scale_x=$scale
    scale_y=$scale
  fi
fi

### SIZE CALCULATION ###
# Get the min segment length based on the turn angle and line type. Since there are no proper corner characters for 60 degrees angles segment_length=1 looks wrong. Same goes for ASCII characters.
if [[ $turn_angle == 60 || $line_type == ascii ]]; then
  min_segment_length=2
else
  min_segment_length=1
fi

# If the user specified a segment length and it's greater than the minimumn use it as the new minimum
  if (( requested_segment_length > min_segment_length )); then
    min_segment_length=$requested_segment_length
fi

# In print mode, segment length is set as the minimum without needing size calculations
if [[ $print_mode ]]; then
  segment_length=$min_segment_length
else
  # Calculate size of terminal
  max_width=$(($(tput cols) - 1 ))
  max_height=$(($(tput lines) - 1 ))

  # Calculate segment length and order based on terminal size
  count=0
  len_y=$max_height
  len_x=$max_width/2
  while (( count <= order )); do
    # Divide height and width by the scale factor until one of them is smaller than min_segment_length, then break
    if $( is_array scale_y ); then
      (( new_len_y = $max_height / ${scale_y[$count]} ))
    else
      (( new_len_y = $max_height / $scale_y ** $count ))
    fi

    if $( is_array scale_x ); then
      (( new_len_x = $max_width/2 / ${scale_x[$count]} ))
    else
      (( new_len_x = $max_width/2 / $scale_x ** $count ))
    fi

    if (( (new_len_y < min_segment_length || new_len_x < min_segment_length) && count > 0 )); then
      break
    fi

    (( len_y = new_len_y ))
    (( len_x = new_len_x ))

    (( count ++ ))
  done
  (( order = count - 1 ))
  (( segment_length = len_x < len_y ? len_x : len_y ))

  # If the user specified a segment length and it's greater than the calculated segment length, use it
  if (( requested_segment_length && segment_length > min_segment_length )); then
    segment_length=$min_segment_length
  fi
fi

# Calculate size of fractal based on segment length
if $( is_array scale_x ); then
  width=$(( ${scale_x[$order]} * $segment_length))
else
  width=$(( $scale_x ** $order * $segment_length))
fi

if $( is_array scale_y ); then
  height=$(( ${scale_y[$order]} * $segment_length))
else
  height=$(( $scale_y ** $order * $segment_length))
fi

# In print mode, we don't have a fixed size of the terminal, so we set max_width and max_height to the size of the fractal
if [[ $print_mode ]]; then
  max_width=$(( width * 2 ))
  max_height=$height
fi

# Calculate initial position based on size of fractal. Have to use awk here because again bash does not support floating point arithmatic
if $( is_array initial_x ); then
  initial_x=$(( ($max_width - $width * 2) / 2 + ${initial_x[$order]} * $segment_length * 2 + 1 ))
else
  initial_x=$(( ($max_width - $width * 2) / 2 + $(awk "BEGIN { print int($initial_x * $width) }") * 2 + 1 ))
fi

if $( is_array initial_y ); then
  initial_y=$(( ($max_height - $height) / 2 + ${initial_y[$order]} * $segment_length + 1 ))
else
  initial_y=$(( ($max_height - $height) / 2 + $(awk "BEGIN { print int($initial_y * $height) }") + 1 ))
fi

# Calculate the position of the 6 color anchor points for the rainbow gradient functionality:
# top-left: red, top-middle: green, top-right: blue, bottom-left: yellow, bottom-middle: purple, bottom-right: cyan
box_left=$(( (max_width - width * 2) / 2 + 1 ))
box_right=$(( box_left + width * 2 ))
box_mid_x=$(( box_left + width ))
box_top=$(( (max_height - height) / 2 + 1 ))
box_bottom=$(( box_top + height ))
gradient_x=( "$box_left" "$box_mid_x" "$box_right" "$box_left" "$box_mid_x" "$box_right" )
gradient_y=( "$box_top" "$box_top" "$box_top" "$box_bottom" "$box_bottom" "$box_bottom" )

# Colors for the anchor points, separated per channel
gradient_r=( 255 0 0 255 0 255 )
gradient_g=( 0 255 0 255 255 0 )
gradient_b=( 0 0 255 0 255 255 )

### MAIN EXECUTION ###
if [[ ! $print_mode ]]; then
  tput clear # Clear the terminal
  tput civis # Hide cursor
  stty -echo # Prevent typed characters from being printed
fi

# Skip order 0 if there is nothing to print, i.e. the axiom has no drawing symbols (F or G)
if [[ $axiom != *[FG]* ]]; then
  expand
fi

# Expand the axiom
i=0
for ((i = 0; i < order; i++)); do
  expand
done

# Draw the fractal
draw

# If print mode or instant mode is enabled, the full fractal is printed all at once. In the
# case of print mode, the program exits, in instant mode it continues listening to controls.
if [[ $print_mode ]]; then
  print_fractal_stdout
  exit 0
fi
if [[ $instant ]]; then
  if [[ $gradient ]]; then
    reprint_gradient
  else
    printf '%b%s' "${color_esc_codes[$color]}" "$full_string"
  fi
fi

if [[ $reverse || $cycle ]]; then
  if [[ $reverse ]]; then
    reverse
  fi
  if [[ $cycle ]]; then
    cycle + fractals fractal_name
  fi
  order=$requested_order
  restart
fi

# Keep handling controls after done drawing
pause=true # The fractal has already finished drawing so we don't need to keep enforcing a timeout
while true; do
  handle_controls
done
