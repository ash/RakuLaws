# Laws behind roast/S05-mass/properties-general.t, properties-derived.t, properties-script.t and properties-contributory.t
#
# Which characters a property holds comes from the tables below, not from uniprop: for each name Roast uses, a few codes
# that have the property and a few that have not, nearly all of them at the ends of a range. The codes were taken from the
# Unicode Character Database, with those that Roast tries among them.
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# name, the codes that have it | the codes that have not
sub rows($text) { $text.lines.map({ my ($l, $r) = .split('|'); ($l.words[0], $l.words.skip(1).map(*.parse-base(16)).List, $r.words.map(*.parse-base(16)).List) }).eager }
my @general = rows q:to/END/;
    C                        007F 009F 00AD FFFE | 007E 00A0 00AC 6A3F
    Cc                       0000 007F 009F | 007E 00A0 0A7A
    Cf                       00AD 0600 0603 06DD | 00AC 00AE 05F4 77B8 FFFE
    ClosePunctuation         0029 005D 007D 0F3B | 0028 002A 005C D55D
    ConnectorPunctuation     005F 203F 2040 2054 | 005E 0060 203E A23A
    Control                  0000 007F 009F | 007E 00A0 4886 4DB6
    CurrencySymbol           0024 00A2 00A5 060B | 0023 0025 00A1 37C0
    DashPunctuation          002D 058A 05BE 1806 | 002C 002E 0589 3C6E
    DecimalNumber            0030 0039 0660 0669 | 002F 003A 065E A652
    EnclosingMark            0488 0489 20DD 20E0 | 0487 048A 20DC 7C68
    FinalPunctuation         00BB 2019 201D 203A | 00BA 00BC 2018 4F65
    Format                   00AD 0600 0603 070F | 00AC 00AE 05F4 094C 17B4
    L                        0041 005A 0061 846D | 0040 005B 0060 FFFE
    LC                       0041 005A 0061 007A | 0040 005B 0060 87B5
    Letter                   0041 005A 0061 6DF7 | 0040 005B 0060 FFFE
    LetterNumber             16EE 16F0 2160 2182 | 16ED 1700 215F 80A5
    LineSeparator            2028 | 1390 13A0 2027 2029
    Ll                       0061 007A 00B5 00DF | 0060 007B 00B4 31B7
    Lm                       02B0 02C1 02C6 3005 | 02AF 02C2 02C5 2B61 3006
    Lo                       00AA 00BA 01BB 01C0 | 00A9 00AB 00B9 018D
    LowercaseLetter          0061 007A 00B5 00DF | 0060 007B 00B4 86CA
    Lt                       01C5 01C8 01CB 01F2 | 01C4 01C6 01C7 6DC8
    Lu                       0041 005A 00C0 00D6 | 0040 005B 00BF C767
    M                        0300 036F 0483 0489 | 02FF 0370 0482 D0AA
    Mark                     0300 036F 0483 0489 | 02FF 0370 0482 BE64
    MathSymbol               002B 003C 003E 007C | 002A 002C 003B 0300 98FF
    Mc                       0903 093E 0940 0949 | 0300 0902 0904 093D 9981
    Me                       0488 0489 20DD 20E0 | 0300 0487 048A 20DC 9400
    Mn                       0300 036F 0483 0487 | 02FF 0370 0482 0488 47A5
    ModifierLetter           02B0 02C1 02C6 02D1 | 02AF 02C2 02C5 A273
    ModifierSymbol           005E 0060 00A8 00AF | 005D 005F 0061 0300 42F1
    N                        0030 0039 00B2 2070 | 002F 003A 00B1 1D07
    Nd                       0030 0039 0660 0669 | 002F 003A 00B2 065E 4E2C
    Nl                       16EE 16F0 2160 2182 | 0030 16ED 1700 215F 6C2F
    No                       00B2 00B3 00B9 00BC | 0030 00B1 00B4 00B8 92F3
    NonspacingMark           0300 036F 0483 1712 | 02FF 0370 0482 1573
    Number                   0030 0039 00B2 00B3 | 002F 003A 00B1 A994
    OpenPunctuation          0028 005B 007B 0F3A | 0027 0029 005A 84B8
    Other                    007F 009F 00AD 200C | 007E 00A0 00AC A679 AC00
    OtherLetter              00AA 00BA 01BB 12A0 | 00A9 00AB 00B9 FFFF
    OtherNumber              00B2 00B3 00B9 00BC | 00B1 00B4 00B8 5363
    OtherPunctuation         0021 0023 0025 0027 | 0024 0028 0029 7DD2
    OtherSymbol              00A6 00A9 00AE A490 | 00A5 00A7 00A8 9B2C
    P                        0021 0023 0025 002A | 0024 002B 0030 A918
    ParagraphSeparator       2029 | 0021 2028 202A 345B
    Pc                       005F 203F 2040 2054 | 0021 005E 0060 203E 5F19
    Pd                       002D 058A 05BE 1806 | 0021 002C 002E 0589 49A1
    Pe                       0029 005D 007D 0F3B | 0021 0028 002A 005C BB92
    Pf                       00BB 2019 201D 203A | 00BA 00BC 2018 27CF 27E6
    Pi                       00AB 2018 201B 201C | 0021 00AA 00AC 2017 3A35
    Po                       0021 0023 0025 0027 | 0024 0028 0029 002B AA74
    Ps                       0028 005B 007B 0F3A | 0021 0027 0029 005A C8A5
    Punctuation              0021 0023 0025 002A | 0024 002B 0030 CE60
    S                        0024 002B 003C A490 | 0023 0025 002A 8839
    Sc                       0024 00A2 00A5 060B | 0023 0025 00A1 994C A490
    Separator                0020 00A0 1680 2000 | 009F 00A1 1676 A318 A490
    Sk                       005E 0060 00A8 00AF | 005D 005F 0061 4578 4DC0
    Sm                       002B 003C 003E 007C | 0024 002A 002C 003B B258
    So                       00A6 00A9 00AE A490 | 0024 00A5 00A7 00A8 83DE
    SpaceSeparator           0020 00A0 1680 2000 | 0024 009F 00A1 1676 C808
    SpacingMark              0903 093E 0940 0949 | 0902 0904 093D 35E3
    Symbol                   0024 002B 003C 4DC0 | 0023 0025 002A 4A1C
    TitlecaseLetter          01C5 01C8 01CB 1F88 | 01C4 01C6 01C7 0C4E
    UppercaseLetter          0041 005A 00C0 00D6 | 0040 005B 00BF A07F
    Z                        00A0 1680 2000 3000 | 009F 00A1 1676 2C08
    Zl                       2028 | 0020 2027 2029 B822
    Zp                       2029 | 0020 2028 202A 5FDE
    Zs                       0020 00A0 1680 2000 | 009F 00A1 1676 2028 88DD
    END
my @derived = rows q:to/END/;
    ASCIIHexDigit            0030 0039 0041 0046 | 002F 003A 0040 53BA
    Alphabetic               0041 005A 0061 0901 | 0040 005B 0060 297C
    Any                      C709 | 
    Assigned                 C99D | D7A4
    Common                   0040 005B 0060 1F4A1 | 0041 005A 0061 0C82 17B4
    Dash                     002D 058A 05BE 1806 | 002C 002E 0589 53F7
    Diacritic                005E 0060 00A8 1D2C | 005D 005F 0061 1BCD
    Extender                 00B7 02D0 02D1 0640 | 00B6 00B8 02CF 3A18
    GraphemeLink             1734 | 4989
    HexDigit                 0030 0039 0041 0046 | 002F 003A 0040 6292
    Hyphen                   002D 00AD 058A 30FB | 002C 002E 00AC 2556
    IDSBinaryOperator        2FF0 2FF1 2FF4 2FFB | 2FD5 2FF2 2FF3 59E9
    IDSTrinaryOperator       2FF2 2FF3 | 2FF1 2FF4 9224
    ID_Continue              0030 0039 0041 949B | 002F 003A 0040 0BD1
    ID_Start                 0041 005A 0061 C276 | 0040 005B 0060 D7A4
    Ideographic              3006 3007 3021 8AB0 | 0041 3005 3008 3020
    JoinControl              200C 200D | 09A2 200B 200E
    LogicalOrderException    0E40 0E44 0EC0 0EC4 | 0E3F 0E45 0EBD 857B
    Lowercase                0061 007A 00AA 00B5 | 0060 007B 00A9 6220
    Math                     002B 003C 003E 005E | 002A 002C 003B 0300 D4D2
    NoncharacterCodePoint     | 02A2 0660
    QuotationMark            0022 0027 00AB 00BB | 0021 0023 0026 C890
    Radical                  2E80 2FD5 | 11BE 2E30 2FF0
    SoftDotted               0069 006A 012F 0249 | 0024 0068 006B 012E ADEF
    TerminalPunctuation      0021 002C 002E 003A | 0022 002B 002D 3C9D
    Unassigned               110E9 | 27D6
    UnifiedIdeograph         3400 7896 9FC3 FA0E | 33FF 4DFF A000
    Uppercase                0041 005A 00C0 00D6 | 0040 005B 00BF C080
    WhiteSpace               0009 0085 00A0 1680 | 0084 0086 009F 6358
    END
my @scripts = rows q:to/END/;
    Arabic                   0600 060B 060D 0621 | 05F4 060C 061B A649
    Armenian                 0531 058A FB13 FB17 | 0523 0591 CBFF FB06
    Bengali                  0981 09FA | 097F 0A01 D1E8
    Bopomofo                 02EA 02EB 3105 312D | 02E9 02EC 30FF B093
    Buhid                    1740 1753 | 1736 1760 C682
    Canadian_Aboriginal      1401 1676 | 13F4 1680 888B 9FA6
    Cherokee                 13A0 13F4 | 1399 1401 8260 9FA6
    Cyrillic                 0400 0484 0487 0523 | 03FF 0485 0486 B7DF D7A4
    Deseret                  10400 1044F | A8A0 103D5 10450
    Devanagari               0901 0950 0958 0963 | 07FA 0951 0954 D291
    Ethiopic                 1200 1399 2D80 2DDE | 11F9 13A0 2D6F A9FA
    Georgian                 10A0 10FA 10FC 2D00 | 109F 10FB 1100 BBC9
    Gothic                   10330 1034A | 5888 10323 10380
    Greek                    0370 0373 0375 1D26 | 036F 0374 037E 12AC
    Gujarati                 0A81 0AF1 | 0A75 0B01 D108
    Gurmukhi                 0A01 0A02 0A75 | 09FA 0A81 5E05
    Han                      2E80 2FD5 3005 3007 | 1473 2E30 2FF0 3004
    Hangul                   1100 11F9 302E AC00 | 10FC 1200 302D 9583
    Hanunoo                  1720 1734 | 1714 1735 7625
    Hebrew                   0591 05D0 05F4 FB1D | 058A 0600 A32A FB17
    Hiragana                 3041 3096 309D 309F | 153E 303F 3099 309C
    Kannada                  0C82 0CF2 | 0C7F 0D02 C1DF
    Katakana                 30A1 30FA 30FD 30FF | 177A 30A0 30FB 30FC
    Khmer                    1780 17F9 19E0 19FF | 10E7 1773 1800 19DF
    Lao                      0E81 0EDD | 0E5B 0F00 3DA9
    Latin                    0041 005A 0061 007A | 0040 005B 0060 C549
    Malayalam                0D02 0D7F | 0300 0CF2 0D82 625C
    Mongolian                1800 1801 1804 1810 | 0300 17F9 1802 1803 5F93
    Myanmar                  1000 109F | 0300 0FD4 10A0 649A
    Ogham                    1680 1681 169C | 1676 16A0 30AB
    Old_Italic               10300 10323 | 8BB7 10000 10330
    Oriya                    0B01 0B71 | 0AF1 0B82 4292
    Runic                    16A0 16EA 16EE 16F0 | 169C 16EB 16ED 9857
    Sinhala                  0D82 0DF4 | 0D7F 0E01 5DF5 A490
    Syriac                   0700 0710 074F | 06FF 0750 57F0 A490
    Tagalog                  1700 1714 | 16F0 1720 3DE8
    Tagbanwa                 1760 1773 | 13E2 1753 1780
    Tamil                    0B82 0BFA | 0B71 0C01 8DF2
    Telugu                   0C01 0C7F | 0BFA 0C82 8088
    Thaana                   0780 07B1 | 077F 07C0 5240
    Thai                     0E01 0E3A 0E40 0E5B | 0DF4 0E3F 0E81 CAD3
    Tibetan                  0F00 0FD4 | 0EDD 1000 8557
    Yi                       A000 A4C6 | 9FC3 AC00 BCD0
    END
my @bidi = rows q:to/END/;
    bc<EN>                   0030 0039 00B2 00B3 | 002F 003A 00B1 AFFB
    bc<ES>                   002B 002D 207A 207B | 002A 002C 002E 7B89
    bc<ET>                   0023 0025 00A2 00A5 | 0022 0026 00A1 6780
    bc<L>                    0041 005A 0061 A000 | 0040 005B 0060 05D0
    bc<WS>                   000C 1680 2000 200A | 1676 1681 1FFE 6CF9
    END

# Five ways to write each property, compiled together.
my @all = |@general, |@derived, |@scripts, |@bidi;
my %rx; %rx{.[0]} = .[1] for @all.map(*[0]) Z (EVAL '[' ~ @all.map({ my $p = .[0]; '[' ~ ("<:$p>", "^ <:$p> \$", $p.contains('<') ?? "^ <-:$p> \$" !! "^ <:!$p> \$", "^ <-:$p> \$", "^ <!:$p> . \$").map({ "rx/ $_ /" }).join(', ') ~ ']' }).join(', ') ~ ']').list;
sub hex(@codes) { @codes.map(*.fmt('%04X')).List }
sub holds(@row) {
    my ($name, $has, $has-not) = @row; my @c = |$has, |$has-not; my $want = hex($has); my @rx = %rx{$name}.list;
    # One character that has the property among others that have not. What stands between them keeps a mark from joining the character before it.
    my $end = ("\n", "\x[2028]", '日', '').first(-> $c { !($c ~~ @rx[0]) }); my $others = $has-not.map(*.chr).join($end);
    ('<:X>' => alike(hex(@c.grep({ .chr ~~ @rx[1] })), $want), '<:!X>' => alike(hex(@c.grep({ !(.chr ~~ @rx[2]) })), $want), '<-:X>' => alike(hex(@c.grep({ !(.chr ~~ @rx[3]) })), $want),
     '<!:X>.' => alike(hex(@c.grep({ !(.chr ~~ @rx[4]) })), $want), 'nothing' => !('' ~~ @rx[0]), 'none of these' => !($others ~~ @rx[0]),
     'found among others' => alike(hex($has.grep({ my $m = ($others ~ $end ~ .chr) ~~ @rx[0]; $m && ~$m eq .chr })), $want))
}
law 'a general category, by its short name or its long one, holds its characters and no others', @general, &holds;
law 'a property that is true or false holds of its characters and no others', @derived, &holds;
law 'a script holds its characters and no others', @scripts, &holds;
law 'bc<X> holds the characters of that direction', @bidi, &holds;


# The contributory properties: what they add to a general category.
my @others = rows q:to/END/;
    OtherAlphabetic                0345 05B0 0903 24B6 24E9 | 0041 0300 2160 413C
    OtherDefaultIgnorableCodePoint 034F 115F 1160 3164 FFA0 | 0041 00AD 200B 2AE4
    OtherGraphemeExtend            09BE 09D7 0BBE 200C FF9E | 0041 0300 0903 2377
    OtherLowercase                 00AA 00BA 02B0 2170 24D0 | 0061 2160 3135
    OtherMath                      005E 03D0 207D 2102 1D400 | 002B 003C B43A
    OtherUppercase                 2160 216F 24B6 24CF | 0041 2170 D246
    END
my @types = rows q:to/END/;
    Numeric_Type<Digit>            00B2 00B3 00B9 2070 2460 | 0039 0061 00BC 2160
    Numeric_Type<Decimal>          0030 0039 0660 FF19 | 0061 00B2 00BD 4E00
    Numeric_Type<Numeric>          00BC 2160 4E00 | 0039 0061 00B2
    Numeric_Type<None>             0061 0020 2603 | 0039 00B2 00BC
    END
%rx{.[0]} = .[1] for (|@others, |@types).map(*[0]) Z (EVAL '[' ~ (|@others, |@types).map({ my $p = .[0]; '[' ~ ("<:$p>", "^ <:$p> \$", $p.contains('<') ?? "^ <-:$p> \$" !! "^ <:!$p> \$", "^ <-:$p> \$", "^ <!:$p> . \$").map({ "rx/ $_ /" }).join(', ') ~ ']' }).join(', ') ~ ']').list;
law 'a contributory property holds the characters Unicode adds by hand', @others, &holds;
law '<:Numeric_Type<X>> holds the characters of that type', @types, &holds;
my @all-over = (|(0 .. 0x24F), |(0x2070 .. 0x218F), |(0x24B0 .. 0x24EA), |(0x1D400 .. 0x1D410), |(^200).map({ 0x250 + rnd(0x2000) })).grep({ !(.chr ~~ / <:Cn> /) }).eager;
law 'a derived property is a general category and what is added by hand', @all-over, -> $code { my $c = $code.chr;
    ('Alphabetic' => alike(so($c ~~ / <:Alphabetic> /), so($c ~~ / <:L + :Nl + :OtherAlphabetic> /)), 'Lowercase' => alike(so($c ~~ / <:Lowercase> /), so($c ~~ / <:Ll + :OtherLowercase> /)),
     'Uppercase' => alike(so($c ~~ / <:Uppercase> /), so($c ~~ / <:Lu + :OtherUppercase> /)), 'Math' => alike(so($c ~~ / <:Math> /), so($c ~~ / <:Sm + :OtherMath> /))) };
law 'a code that will never be a character is Cn, and no letter', (0xFFFE, 0xFFFF, 0xFDD0, 0x1FFFE, 0x10FFFF), -> $code { my $c = $code.chr;
    ('Cn' => so($c ~~ / <:Cn> /), 'C' => so($c ~~ / <:C> /), 'NoncharacterCodePoint' => so($c ~~ / <:NoncharacterCodePoint> /), 'not L' => !($c ~~ / <:L> /) && so($c ~~ / ^ <:!L> $ /), 'Unassigned' => so($c ~~ / <:Unassigned> /) && !($c ~~ / <:Assigned> /)) };

done-laws;
