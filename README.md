# Game of Life in MIPS

Conway's Game of Life in MIPS-assembler, voor de Bitmap Display van de MARS-simulator.
Het raster is 32 kolommen breed en 16 rijen hoog, en de randen lopen door naar de overkant.

## Uitvoeren

1. Open `game_of_life.asm` in MARS en assembleer het.
2. Open **Tools > Bitmap Display** en stel in:
   - Unit Width en Unit Height: 16
   - Display Width: 512, Display Height: 256
   - Base address: `0x10008000 ($gp)`
3. Klik op **Connect to MIPS** en start het programma.
4. Typ de naam van een startbestand, of druk op Enter voor `input_1.txt`. Vindt MARS het bestand niet, geef dan het volledige pad.

Voor omgekeerde kleuren zet je **Settings > Program arguments provided to MIPS program** aan en geef je `r` mee als argument.

## Startbestanden

| Bestand | Patroon |
| --- | --- |
| `input_1.txt` | pulsar, herhaalt zich om de 3 generaties |
| `glider.txt` | glider, schuift schuin over het raster |
| `r_pentomino.txt` | R-pentomino, groeit onregelmatig |

Een eigen startbestand bestaat uit 16 regels van 32 tekens: `1` is levend, `0` is dood.

## Hoe het werkt

Elke generatie wordt eerst volledig berekend in `next_state` en pas daarna getekend, zodat elke cel naar de oude toestand van haar buren kijkt. `is_cell_alive` rekent rij en kolom modulo de afmetingen van het raster voor de doorlopende randen.

## Herkomst

Gemaakt als schoolproject. De basisdeclaraties in `.data` en het skelet van de game loop komen uit een startsjabloon van de cursus.
