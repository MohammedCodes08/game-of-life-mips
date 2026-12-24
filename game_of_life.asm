# Game of Life in MIPS

.globl main

.data
input:                .asciiz "input_1.txt"   # standaardbestand (bij lege invoer)
filename_buffer:      .space  256             # bestandsnaam die de gebruiker typt
buffer:               .space  4096            # inhoud van het startbestand
next_state:           .space  512             # volgende generatie, 1 byte per cel

rows:                 .word   16              # aantal rijen
columns:              .word   32              # aantal kolommen

dead_cell:            .byte   '0'             # teken voor een dode cel
alive_cell:           .byte   '1'             # teken voor een levende cel
new_line:             .byte   '\n'            # einde van een rij
reverse_argument:     .byte   'r'             # argument om kleuren om te draaien

                      .align 2                # words moeten op een veelvoud van 4 staan
color_dead_cell:      .word   0x005F5F5F      # grijs
color_alive_cell:     .word   0x00FFFFFF      # wit

current_alive_color:  .word   0               # kleur die nu "levend" betekent
current_dead_color:   .word   0               # kleur die nu "dood" betekent

prompt_file:          .asciiz "Geef de naam van het startbestand (Enter = input_1.txt): "
msg_file_error:       .asciiz "Fout: het bestand kon niet geopend worden.\n"

.text

# main: kiest de kleuren, leest het startbestand in, tekent het
# en doet daarna elke 100 ms een update.
main:
    jal   parse_arguments             # argument r? -> kleuren kiezen

    jal   ask_filename                # vraag de bestandsnaam
    move  $a0, $v0                    # $a0 = bestandsnaam
    la    $a1, buffer                 # $a1 = waar de inhoud moet komen
    li    $a2, 4095                   # $a2 = max aantal bytes
    jal   read_file                   # bestand inlezen
    bltz  $v0, file_error             # negatief = bestand niet gevonden

    jal   clear_screen                # hele scherm dood maken
    la    $a0, buffer
    jal   draw_start_state            # startpositie tekenen

game_loop:
    li    $a0, 100                    # 100 ms wachten
    li    $v0, 32                     # syscall 32 = sleep
    syscall

    jal   update                      # volgende generatie

    j     game_loop                   # oneindig herhalen

file_error:
    li    $v0, 4                      # foutmelding printen
    la    $a0, msg_file_error
    syscall

exit:
    li    $v0, 10                     # programma stoppen
    syscall

# parse_arguments: kijkt of het programma met "r" gestart is.
# Zonder r: levend = wit, dood = grijs. Met r: omgekeerd.
parse_arguments:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 12
    sw    $s0, -4($fp)
    sw    $s1, -8($fp)

    lw    $s0, color_alive_cell       # standaard: levend = wit
    lw    $s1, color_dead_cell        # standaard: dood = grijs

    blez  $a0, parse_arguments_store  # geen argumenten -> standaardkleuren
    lw    $t0, 0($a1)                 # adres van het eerste argument
    lb    $t1, 0($t0)                 # eerste teken van dat argument
    lb    $t2, reverse_argument
    bne   $t1, $t2, parse_arguments_store   # geen 'r' -> standaardkleuren

    lw    $s0, color_dead_cell        # reverse: levend = grijs
    lw    $s1, color_alive_cell       # reverse: dood = wit

parse_arguments_store:
    sw    $s0, current_alive_color    # gekozen kleuren opslaan
    sw    $s1, current_dead_color

    lw    $s1, -8($fp)                # epilog
    lw    $s0, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# ask_filename: vraagt welk bestand ingelezen moet worden.
# $v0 = adres van de naam (gewoon Enter = input_1.txt).
ask_filename:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 4

    li    $v0, 4                      # vraag printen
    la    $a0, prompt_file
    syscall

    li    $v0, 8                      # syscall 8 = tekst inlezen
    la    $a0, filename_buffer
    li    $a1, 256
    syscall

    la    $t0, filename_buffer        # enter achteraan weghalen
ask_filename_loop:
    lb    $t1, 0($t0)
    beq   $t1, $zero, ask_filename_done
    beq   $t1, 10, ask_filename_end   # '\n' gevonden
    beq   $t1, 13, ask_filename_end   # '\r' gevonden
    addi  $t0, $t0, 1
    j     ask_filename_loop
ask_filename_end:
    sb    $zero, 0($t0)               # vervang door '\0'
ask_filename_done:
    la    $v0, filename_buffer
    lb    $t1, 0($v0)
    bne   $t1, $zero, ask_filename_return
    la    $v0, input                  # niets getypt -> input_1.txt

ask_filename_return:
    move  $sp, $fp                    # epilog
    lw    $fp, ($sp)
    jr    $ra

# read_file: bestand openen, inlezen in de buffer en sluiten (deel 1).
# $a0 = naam, $a1 = buffer, $a2 = max bytes
# $v0 = aantal gelezen bytes, negatief als het bestand niet bestaat.
read_file:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 16
    sw    $s0, -4($fp)
    sw    $s1, -8($fp)
    sw    $s2, -12($fp)

    move  $s1, $a1                    # buffer bewaren
    move  $s2, $a2                    # max aantal bytes bewaren

    li    $v0, 13                     # syscall 13 = bestand openen
    li    $a1, 0                      # 0 = lezen
    li    $a2, 0
    syscall
    move  $s0, $v0                    # file descriptor
    bltz  $s0, read_file_return       # openen mislukt -> stoppen

    li    $v0, 14                     # syscall 14 = lezen
    move  $a0, $s0
    move  $a1, $s1
    move  $a2, $s2
    syscall

    add   $t0, $s1, $v0               # '\0' achter de tekst zetten
    sb    $zero, 0($t0)
    move  $t1, $v0                    # aantal bytes onthouden

    li    $v0, 16                     # syscall 16 = bestand sluiten
    move  $a0, $s0
    syscall
    move  $v0, $t1                    # aantal bytes teruggeven

read_file_return:
    lw    $s2, -12($fp)               # epilog
    lw    $s1, -8($fp)
    lw    $s0, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# clear_screen: maakt elke pixel dood, rij per rij en kolom per kolom.
clear_screen:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 20
    sw    $ra, -4($fp)
    sw    $s0, -8($fp)
    sw    $s1, -12($fp)
    sw    $s2, -16($fp)

    lw    $s2, current_dead_color     # kleur
    li    $s0, 0                      # rij = 0
clear_rows_loop:
    lw    $t0, rows
    bge   $s0, $t0, clear_screen_end  # alle rijen gedaan?
    li    $s1, 0                      # kolom = 0
clear_columns_loop:
    lw    $t0, columns
    bge   $s1, $t0, clear_next_row    # rij klaar?
    move  $a0, $s0
    move  $a1, $s1
    move  $a2, $s2
    jal   color_pixel                 # pixel inkleuren
    addi  $s1, $s1, 1                 # volgende kolom
    j     clear_columns_loop
clear_next_row:
    addi  $s0, $s0, 1                 # volgende rij
    j     clear_rows_loop

clear_screen_end:
    lw    $s2, -16($fp)               # epilog
    lw    $s1, -12($fp)
    lw    $s0, -8($fp)
    lw    $ra, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# draw_start_state: tekent de buffer ($a0) op het scherm.
# '1' = levend, '0' = dood, '\n' = volgende rij, andere tekens overslaan.
draw_start_state:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 20
    sw    $ra, -4($fp)
    sw    $s0, -8($fp)
    sw    $s1, -12($fp)
    sw    $s2, -16($fp)

    move  $s0, $a0                    # pointer naar huidig teken
    li    $s1, 0                      # rij
    li    $s2, 0                      # kolom

draw_loop:
    lb    $t0, 0($s0)                 # teken lezen
    beq   $t0, $zero, draw_end        # '\0' = einde

    lb    $t1, new_line
    beq   $t0, $t1, draw_new_row      # '\n' = nieuwe rij

    lb    $t1, alive_cell
    beq   $t0, $t1, draw_alive        # '1'
    lb    $t1, dead_cell
    beq   $t0, $t1, draw_dead         # '0'
    j     draw_next_char              # ander teken overslaan

draw_alive:
    lw    $a2, current_alive_color
    j     draw_cell
draw_dead:
    lw    $a2, current_dead_color
draw_cell:
    lw    $t1, rows                   # alleen tekenen binnen het raster
    bge   $s1, $t1, draw_next_column
    lw    $t1, columns
    bge   $s2, $t1, draw_next_column
    move  $a0, $s1
    move  $a1, $s2
    jal   color_pixel
draw_next_column:
    addi  $s2, $s2, 1                 # volgende kolom
    j     draw_next_char

draw_new_row:
    addi  $s1, $s1, 1                 # rij + 1
    li    $s2, 0                      # kolom terug naar 0

draw_next_char:
    addi  $s0, $s0, 1                 # volgend teken
    j     draw_loop

draw_end:
    lw    $s2, -16($fp)               # epilog
    lw    $s1, -12($fp)
    lw    $s0, -8($fp)
    lw    $ra, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# update: berekent de volgende generatie in 2 fases.
# Fase 1: nieuwe toestand van elke cel in next_state zetten, het scherm blijft hetzelfde.
# Fase 2: pas daarna next_state tekenen. Zo is er geen in-place update.
update:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 24
    sw    $ra, -4($fp)
    sw    $s0, -8($fp)
    sw    $s1, -12($fp)
    sw    $s2, -16($fp)
    sw    $s3, -20($fp)

    # Fase 1: berekenen
    la    $s2, next_state             # pointer in next_state
    li    $s0, 0                      # rij
update_rows_loop:
    lw    $t0, rows
    bge   $s0, $t0, update_draw
    li    $s1, 0                      # kolom
update_columns_loop:
    lw    $t0, columns
    bge   $s1, $t0, update_next_row

    move  $a0, $s0
    move  $a1, $s1
    jal   count_neighbours            # aantal levende buren
    move  $s3, $v0

    move  $a0, $s0
    move  $a1, $s1
    jal   is_cell_alive               # leeft de cel nu?

    move  $a0, $v0
    move  $a1, $s3
    jal   apply_rules                 # leeft de cel straks?
    sb    $v0, 0($s2)                 # opslaan, nog niet tekenen!

    addi  $s2, $s2, 1                 # volgende cel
    addi  $s1, $s1, 1
    j     update_columns_loop
update_next_row:
    addi  $s0, $s0, 1
    j     update_rows_loop

    # Fase 2: tekenen
update_draw:
    la    $s2, next_state
    li    $s0, 0                      # rij
update_draw_rows:
    lw    $t0, rows
    bge   $s0, $t0, update_end
    li    $s1, 0                      # kolom
update_draw_columns:
    lw    $t0, columns
    bge   $s1, $t0, update_draw_next_row

    lb    $t0, 0($s2)                 # 0 = dood, 1 = levend
    lw    $a2, current_dead_color
    beq   $t0, $zero, update_draw_pixel
    lw    $a2, current_alive_color
update_draw_pixel:
    move  $a0, $s0
    move  $a1, $s1
    jal   color_pixel

    addi  $s2, $s2, 1                 # volgende cel
    addi  $s1, $s1, 1
    j     update_draw_columns
update_draw_next_row:
    addi  $s0, $s0, 1
    j     update_draw_rows

update_end:
    lw    $s3, -20($fp)               # epilog
    lw    $s2, -16($fp)
    lw    $s1, -12($fp)
    lw    $s0, -8($fp)
    lw    $ra, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# apply_rules: de regels van Conway.
# $a0 = leeft nu (1/0), $a1 = aantal levende buren, $v0 = leeft straks (1/0).
# 3 buren = levend, 2 buren = blijft zoals het was, anders = dood.
# Roept niets op, dus geen stackframe nodig.
apply_rules:
    li    $v0, 1
    beq   $a1, 3, apply_rules_end     # 3 buren -> levend
    li    $v0, 0
    bne   $a1, 2, apply_rules_end     # niet 2 of 3 -> dood
    move  $v0, $a0                    # 2 buren -> blijft hetzelfde
apply_rules_end:
    jr    $ra

# count_neighbours: telt de levende buren van een cel (deel 1).
# $a0 = rij, $a1 = kolom, $v0 = aantal (0 tot 8).
# Loopt over de 9 vakjes rond de cel en slaat de cel zelf over.
count_neighbours:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 28
    sw    $ra, -4($fp)
    sw    $s0, -8($fp)
    sw    $s1, -12($fp)
    sw    $s2, -16($fp)
    sw    $s3, -20($fp)
    sw    $s4, -24($fp)

    move  $s0, $a0                    # rij van de cel
    move  $s1, $a1                    # kolom van de cel
    li    $s4, 0                      # teller

    li    $s2, -1                     # dr van -1 tot 1
count_dr_loop:
    bgt   $s2, 1, count_end
    li    $s3, -1                     # dc van -1 tot 1
count_dc_loop:
    bgt   $s3, 1, count_next_dr
    bne   $s2, $zero, count_check     # (0,0) is de cel zelf: overslaan
    beq   $s3, $zero, count_next_dc
count_check:
    add   $a0, $s0, $s2               # rij van de buur
    add   $a1, $s1, $s3               # kolom van de buur
    jal   is_cell_alive
    add   $s4, $s4, $v0               # 1 als levend, 0 als dood
count_next_dc:
    addi  $s3, $s3, 1
    j     count_dc_loop
count_next_dr:
    addi  $s2, $s2, 1
    j     count_dr_loop

count_end:
    move  $v0, $s4                    # resultaat
    lw    $s4, -24($fp)               # epilog
    lw    $s3, -20($fp)
    lw    $s2, -16($fp)
    lw    $s1, -12($fp)
    lw    $s0, -8($fp)
    lw    $ra, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# is_cell_alive: leeft deze cel? (deel 1)
# $a0 = rij, $a1 = kolom, $v0 = 1 als levend, 0 als dood.
# Wrap-around: rij mod 16 en kolom mod 32, zo loopt de rand door naar de overkant.
is_cell_alive:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 16
    sw    $ra, -4($fp)
    sw    $s0, -8($fp)
    sw    $s1, -12($fp)

    move  $s1, $a1                    # kolom bewaren, $a1 wordt zo de modulus

    lw    $a1, rows                   # rij = rij mod 16
    jal   modulo
    move  $s0, $v0

    move  $a0, $s1                    # kolom = kolom mod 32
    lw    $a1, columns
    jal   modulo
    move  $s1, $v0

    move  $a0, $s0
    move  $a1, $s1
    jal   translate_coordinates       # adres van de pixel

    lw    $t0, 0($v0)                 # kleur van de pixel
    lw    $t1, current_alive_color
    seq   $v0, $t0, $t1               # 1 als levend-kleur, anders 0

    lw    $s1, -12($fp)               # epilog
    lw    $s0, -8($fp)
    lw    $ra, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# modulo: $v0 = $a0 mod $a1, altijd tussen 0 en $a1 (deel 1).
# Roept niets op, dus geen stackframe nodig.
modulo:
    rem   $v0, $a0, $a1               # rest (kan negatief zijn)
    bgez  $v0, modulo_end
    add   $v0, $v0, $a1               # negatief -> modulus erbij optellen
modulo_end:
    jr    $ra

# color_pixel: kleurt een pixel (deel 1).
# $a0 = rij, $a1 = kolom, $a2 = kleur
color_pixel:
    sw    $fp, 0($sp)                 # prolog
    move  $fp, $sp
    subu  $sp, $sp, 12
    sw    $ra, -4($fp)
    sw    $s0, -8($fp)

    move  $s0, $a2                    # kleur in $s0, want jal mag $a2 overschrijven
    jal   translate_coordinates       # adres van de pixel
    sw    $s0, 0($v0)                 # kleur in het geheugen = pixel kleuren

    lw    $s0, -8($fp)                # epilog
    lw    $ra, -4($fp)
    move  $sp, $fp
    lw    $fp, ($sp)
    jr    $ra

# translate_coordinates: (rij, kolom) -> adres van de pixel (deel 1).
# $v0 = $gp + (rij * 32 + kolom) * 4
# Roept niets op, dus geen stackframe nodig.
translate_coordinates:
    lw    $t0, columns
    mul   $t0, $a0, $t0               # rij * 32
    add   $t0, $t0, $a1               # + kolom
    sll   $t0, $t0, 2                 # * 4 bytes per pixel
    add   $v0, $t0, $gp               # + beginadres van het scherm
    jr    $ra
