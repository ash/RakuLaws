# Laws behind roast/S15-literals/numbers.t and identifiers.t: the literals of Roast itself with their values written in ASCII digits,
# and the programs that must be refused, with the exception for each. (numbers.raku asks the Unicode tables of the same implementation.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @literals = ('໑໐', 10), ('10', 10), ('٢ * ٤٢', 84), ('42 + ٤٢', 84), ('٨٤', 84), ('᱄2', 42), ('4᱂', 42), ('ↈ', 100000), ('𒐀', 2), ('፼', 10000), ('⓿', 0), ('༳', -0.5), ('⅐', 1/7), ('ⅳ', 4), ('½', 0.5), ('Ⅷ', 8),
    ('0b101010', 42), ('0b༡༠༡༠༡༠', 42), ('0b༡༠༡010', 42), ('0o755', 493), ('0o᠗᠕᠕', 493), ('0o᠗5᠕', 493), ('0x42', 66), ('0x๔๒', 66), ('0x๔2', 66), ('0xCAFE', 51966), ('0xcafe', 51966), ('0xＣＡＦＥ', 51966), ('0xｃａｆｅ', 51966), ('0xCaＦｅ', 51966),
    (':36<Unicodez>', 2402100600299), (':36<Ｕｎｉｃｏｄｅｚ>', 2402100600299), (':36<Ｕｎｉcodeｚ>', 2402100600299), (':36<utf១៦>', 51760986), (':2<101>', 5), ('1_000', 1000);
law 'a literal has the value that Roast gives, and its type', @literals.keys.List, -> $i { my ($source, $want) = @literals[$i].list; my $got = EVAL $source; ($got.WHAT === $want.WHAT && equal($got, $want)) || Mismatch.new(got => $got, want => $want) };

my @refused = ('say 𒐀𒐀', X::Comp), ('say ⓿⓿', X::Comp), ('say 0b¹0', X::Syntax::Confused), ('say 0b1〇', X::Syntax::Confused), ('say 0o7₅₅', X::Syntax::Confused), ('say 0oⅦ55', X::Syntax::Confused), ('say 0x④2', X::Syntax::Confused), ('say 0x4〢', X::Syntax::Confused), ('say 0xΓαfe', X::Syntax::Confused),
    ('say 0xCAF⒕', X::Syntax::Confused), ('say 0xC𐏓FE', X::Syntax::Confused), ('say :36<αω>', X::Syntax::Malformed), ('say :36<utfⅧ>', X::Syntax::Malformed), ('say :36<utf㉜>', X::Syntax::Malformed), ('my $১০kinds', X::Syntax::Variable::Numeric), ('my $' ~ "\x[308]a;", X::Syntax::Malformed), ('my $' ~ "\x[301]b = 1", X::Syntax::Malformed), ('my $٣x', X::Syntax::Variable::Numeric);
law 'a number character where a digit is wanted, or a name that starts with a digit or a mark, is refused', @refused, -> $program, \type { throws-a({ EVAL $program }, type) };
law 'a string with such a character is no number', ('௰', '௰௰', 'Ⅷ', '1Ⅷ', '②'), -> $s { throws-a({ $s.Int }, X::Str::Numeric) && throws-a({ +$s }, X::Str::Numeric) };

# A leading 0: the number stays decimal, and the compiler says what was probably meant.
law 'a literal with a leading 0 is decimal, with a warning about 0o', (('069', '69', '0o'), ('067', '67', '0o67')), -> $source, $out, $hint { my $p = run($*EXECUTABLE, '-e', "say $source", :out, :err); my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close);
    ('output' => same-str($o, "$out\n"), 'exit' => $p.exitcode == 0, 'warning' => $e.contains('Potential difficulties') && $e.contains('Leading 0') && $e.contains($hint)) };

# Names.
law 'a name is one name however its marks are spelled, and compatible letters are other names', (1,), -> $ { my $s = "\x[17F]\x[307]\x[323]"; my $composed = "\x[1E9B]\x[323]";
    ('spelling' => equal(EVAL(Buf.new(|'my $'.encode, |Uni.new(0x1E9B, 0x323).list.map({ |.chr.encode }), |' = 42; $'.encode, |Uni.new(0x17F, 0x307, 0x323).list.map({ |.chr.encode })).decode), 42), 'one string' => $s eq $composed, 'ligature' => alike(EVAL('my $ﬁ = True; my $fi = False; ($fi, $ﬁ)').List, (False, True)), 'fullwidth' => alike(EVAL('my $foo = 1; my $ｆｏｏ = 2; ($foo, $ｆｏｏ)').List, (1, 2))) };

done-laws;
