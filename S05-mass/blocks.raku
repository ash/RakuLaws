# Laws behind roast/S05-mass/properties-block.t, and the block names in properties-general.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Every block Roast names: its first code, its last, and codes Roast tries on it (Unicode's Blocks.txt; a block never changes).
my @blocks = q:to/END/.lines.map(*.words.List).eager;
    BasicLatin                               0000 007F  0000 46EA
    Latin1Supplement                         0080 00FF  0080 D062
    LatinExtendedA                           0100 017F  0100 319E
    LatinExtendedB                           0180 024F  0180 7544
    IPAExtensions                            0250 02AF  0250 3180
    SpacingModifierLetters                   02B0 02FF  02B0 5326
    CombiningDiacriticalMarks                0300 036F  0300 76DA
    GreekAndCoptic                           0370 03FF  0370 7197
    Cyrillic                                 0400 04FF  0400 51B2
    CyrillicSupplementary                    0500 052F  0500 7BD9
    Armenian                                 0530 058F  0530 3B0D
    Hebrew                                   0590 05FF  0590 0777
    Arabic                                   0600 06FF  0600 7315
    Syriac                                   0700 074F  0700 A2F3
    Thaana                                   0780 07BF  0780 BB8F
    Devanagari                               0900 097F  0900 BB12
    Bengali                                  0980 09FF  0980 A0AA
    Gurmukhi                                 0A00 0A7F  0A00 10C8
    Gujarati                                 0A80 0AFF  0A80 3B63
    Oriya                                    0B00 0B7F  0B00 A227
    Tamil                                    0B80 0BFF  0B80 B58F
    Telugu                                   0C00 0C7F  0C00 8AC5
    Kannada                                  0C80 0CFF  0C80 B614
    Malayalam                                0D00 0D7F  0D00 3457
    Sinhala                                  0D80 0DFF  0D80 1060
    Thai                                     0E00 0E7F  0E00 9395
    Lao                                      0E80 0EFF  0E80 07BF
    Tibetan                                  0F00 0FFF  0F00 957A
    Myanmar                                  1000 109F  1000 1DDB
    Georgian                                 10A0 10FF  10A0 3359
    HangulJamo                               1100 11FF  1100 3B72
    Ethiopic                                 1200 137F  1200 BBAE
    Cherokee                                 13A0 13FF  13A0 985F
    UnifiedCanadianAboriginalSyllabics       1400 167F  1400 9470
    Ogham                                    1680 169F  1680 768C
    Runic                                    16A0 16FF  16A0 0D9B
    Tagalog                                  1700 171F  1700 10D1
    Hanunoo                                  1720 173F  1720 6F4F
    Buhid                                    1740 175F  1740 D208
    Tagbanwa                                 1760 177F  1760 5776
    Khmer                                    1780 17FF  1780 CAFA
    Mongolian                                1800 18AF  1800 AFB4
    LatinExtendedAdditional                  1E00 1EFF  1E00 9A44
    GreekExtended                            1F00 1FFF  1F00 B9B7
    GeneralPunctuation                       2000 206F  2000 2769
    SuperscriptsAndSubscripts                2070 209F  2070 3E71
    CurrencySymbols                          20A0 20CF  20A0 8596
    CombiningDiacriticalMarksforSymbols      20D0 20FF  20D0 7345
    LetterlikeSymbols                        2100 214F  2100 1E8A
    NumberForms                              2150 218F  2150 25B8
    Arrows                                   2190 21FF  2190 C401
    MathematicalOperators                    2200 22FF  2200 BBC6
    MiscellaneousTechnical                   2300 23FF  2300 2EFC
    ControlPictures                          2400 243F  2400 BCE2
    OpticalCharacterRecognition              2440 245F  2440 BE80
    EnclosedAlphanumerics                    2460 24FF  2460 C3A2
    BoxDrawing                               2500 257F  2500 7865
    BlockElements                            2580 259F  2580 5F41
    GeometricShapes                          25A0 25FF  25A0 B700
    MiscellaneousSymbols                     2600 26FF  2600 3EE7
    Dingbats                                 2700 27BF  2700 D7A8
    MiscellaneousMathematicalSymbolsA        27C0 27EF  27C0 065D
    SupplementalArrowsA                      27F0 27FF  27F0 03CC
    BraillePatterns                          2800 28FF  2800 0E02
    SupplementalArrowsB                      2900 297F  2900 C1A9
    MiscellaneousMathematicalSymbolsB        2980 29FF  2980 56A6
    SupplementalMathematicalOperators        2A00 2AFF  2A00 9EBD
    CJKRadicalsSupplement                    2E80 2EFF  2E80 37B4
    KangxiRadicals                           2F00 2FDF  2F00 891A
    IdeographicDescriptionCharacters         2FF0 2FFF  2FF0 9160
    CJKSymbolsAndPunctuation                 3000 303F  3000 80AA
    Hiragana                                 3040 309F  3040 AC7C
    Katakana                                 30A0 30FF  30A0 7EB8
    Bopomofo                                 3100 312F  3100 9F8E
    HangulCompatibilityJamo                  3130 318F  3130 225E
    Kanbun                                   3190 319F  3190 A80C
    BopomofoExtended                         31A0 31BF  31A0 43A6
    KatakanaPhoneticExtensions               31F0 31FF  31F0 97C2
    EnclosedCJKLettersAndMonths              3200 32FF  3200 5B44
    CJKCompatibility                         3300 33FF  3300 B8A5
    CJKUnifiedIdeographsExtensionA           3400 4DBF  3400 3341
    CJKUnifiedIdeographs                     4E00 9FFF  4E00 3613
    YiSyllables                              A000 A48F  A000 2AF2
    YiRadicals                               A490 A4CF  A490 3A4E
    HangulSyllables                          AC00 D7AF  CD95 D7B0
    HighSurrogates                           D800 DB7F  D085
    HighPrivateUseSurrogates                 DB80 DBFF  D04F
    LowSurrogates                            DC00 DFFF  5ECC
    PrivateUseArea                           E000 F8FF  B6B1
    CJKCompatibilityIdeographs               F900 FAFF  69F7
    AlphabeticPresentationForms              FB00 FB4F  531A
    ArabicPresentationFormsA                 FB50 FDFF  8340
    VariationSelectors                       FE00 FE0F  764D
    CombiningHalfMarks                       FE20 FE2F  6C2E
    CJKCompatibilityForms                    FE30 FE4F  3528
    SmallFormVariants                        FE50 FE6F  5285
    ArabicPresentationFormsB                 FE70 FEFF  BEEC
    HalfwidthAndFullwidthForms               FF00 FFEF  CA55
    Specials                                 FFF0 FFFF  3DF1
    OldItalic                                10300 1032F  C597
    Gothic                                   10330 1034F  4825
    Deseret                                  10400 1044F  0BEA
    ByzantineMusicalSymbols                  1D000 1D0FF  9B1D
    MusicalSymbols                           1D100 1D1FF  0CE4
    MathematicalAlphanumericSymbols          1D400 1D7FF  6B79
    CJKUnifiedIdeographsExtensionB           20000 2A6DF  AC3B
    CJKCompatibilityIdeographsSupplement     2F800 2FA1F  1577
    Tags                                     E0000 E007F  3674
    SupplementaryPrivateUseAreaA             F0000 FFFFF  07E3
    SupplementaryPrivateUseAreaB             100000 10FFFF  4C48
    END
# Codes to try on every block: one from inside each of these, and a few that no listed block holds.
my @everywhere = (|@blocks.map({ .[1].parse-base(16) + 5 }).grep({ !(0xD800 <= $_ <= 0xDFFF) && .chr.ord == $_ }), 0x10920, 0x12000, 0x1F600, 0x30000).eager;

# No string is a surrogate, and none is a compatibility ideograph that is another spelling of an ordinary one (U+F900 is U+8C48).
sub chars-for($first, $last, @tried) { (|($first, ($first + $last) div 2, $last, $first - 1, $last + 1), |@tried).grep({ $_ >= 0 && $_ < 0x110000 && !(0xD800 <= $_ <= 0xDFFF) && .chr.ord == $_ }).unique }
my %in      = @blocks.map(*[0]) Z=> (EVAL '[' ~ @blocks.map({ "rx/ <:In{ .[0] }> /" }).join(', ') ~ ']').list;
my %not-in  = @blocks.map(*[0]) Z=> (EVAL '[' ~ @blocks.map({ "rx/ ^ <:!In{ .[0] }> \$ /" }).join(', ') ~ ']').list;
my %outside = @blocks.map(*[0]) Z=> (EVAL '[' ~ @blocks.map({ "rx/ ^ <-:In{ .[0] }> \$ /" }).join(', ') ~ ']').list;

law 'a block holds its first code, its last and those between, assigned or not, and nothing else', @blocks, -> @b {
    my ($name, $first, $last) = @b[0], |@b[1, 2].map(*.parse-base(16)); my @c = chars-for($first, $last, @b.skip(3).map(*.parse-base(16)));
    my $want = @c.grep({ $first <= $_ <= $last }).map(*.base(16)).List;
    ('<:InX>' => alike(@c.grep({ .chr ~~ %in{$name} }).map(*.base(16)).List, $want), '<:!InX>' => alike(@c.grep({ !(.chr ~~ %not-in{$name}) }).map(*.base(16)).List, $want),
     '<-:InX>' => alike(@c.grep({ !(.chr ~~ %outside{$name}) }).map(*.base(16)).List, $want)) };
law 'a character is in one block at most', @everywhere, -> $code {
    alike(@blocks.map(*[0]).grep(-> $name { $code.chr ~~ %in{$name} }).List, @blocks.grep({ .[1].parse-base(16) <= $code <= .[2].parse-base(16) }).map(*[0]).List) };
law 'and is found among characters of other blocks', @blocks, -> @b {
    my ($name, $first, $last) = @b[0], |@b[1, 2].map(*.parse-base(16)); my $other = $name eq 'BasicLatin' ?? '日' !! 'x';
    my $c = 0xD800 <= $first <= 0xDFFF ?? '' !! ($first + 5 .. $last).first({ .chr.ord == $_ }).chr; my $end = $name eq 'BasicLatin' ?? '' !! "\n"; my $m = ($other ~ "\x[1F600]" ~ $end ~ $c ~ $end ~ $other) ~~ %in{$name};
    $c ?? ('found' => ?$m, 'it' => $m && same-str(~$m, $c)) !! !$m };
law 'ASCII is the block of the first 128', (0 .. 255).list, -> $code { alike(so($code.chr ~~ / <:InASCII> /), $code < 128) };
law 'a run of characters of a block is matched whole', (0x80, 0x100, 0x200).list, -> $n { my $all = (^$n).map(*.chr).join; my $ascii = (^0x80).map(*.chr).join; my @runs = ('é' ~ $ascii ~ $all.substr(0x80)).comb(/ <:InASCII>+ /); same-str(@runs.join('|'), $ascii) };

done-laws;
