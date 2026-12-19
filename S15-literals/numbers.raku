# Laws behind roast/S15-literals/numbers.t
# Not covered: the warning about a leading 0, which an implementation prints while it compiles
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# The zero of each script's decimal digits; the other nine follow it.
my @zeros = 0x30, 0x660, 0x6F0, 0x7C0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xE50, 0xED0, 0xF20, 0x1040, 0x17E0, 0x1810,
    0x1946, 0x19D0, 0x1B50, 0x1C40, 0x1C50, 0xA620, 0xA8D0, 0xA900, 0xA9D0, 0xAA50, 0xABF0, 0xFF10, 0x104A0, 0x11066, 0x1D7CE, 0x1D7F6;
# Digits 0 to 9 written with one script's digits, or with each digit from any script.
sub in-script(Str $s, $zero) { $s.comb.map({ /^<[0..9]>$/ ?? chr($zero + $_) !! $_ }).join }
sub mixed(Str $s) { $s.comb.map({ /^<[0..9]>$/ ?? chr(one-of(@zeros) + $_) !! $_ }).join }
sub wide(Str $s)  { $s.comb.map({ /^<[A..Za..z]>$/ ?? chr(.ord + 0xFEE0) !! $_ }).join }

my @nat = naturals(:n(120));
my @ns  = @nat.grep(* < 2 ** 64).list;

# Literals. Each EVAL takes five of them, since an EVAL is slow and a literal is not.
sub evals(@t) { EVAL('(' ~ @t.join(', ') ~ ',)').List }
sub fives(&make) { (^12).map({ my @n = (^5).map({ one-of(@nat) }); my @t = @n.map(&make); (@t.List, @n.List) }).eager.list }
law 'a number may be written in the digits of any script', fives({ my $z = one-of(@zeros); in-script(~$_, $z) }), -> $t, $n { alike(evals($t), $n) };
law 'and in the digits of several scripts at once', fives({ mixed(~$_) }), -> $t, $n { alike(evals($t), $n) };
law 'every decimal digit is a literal of its own', @zeros, -> $z { alike(evals((^10).map({ chr($z + $_) })), (0 .. 9).List) };
law 'binary literals take the digits of any script', fives({ '0b' ~ mixed(.base(2)) }), -> $t, $n { alike(evals($t), $n) };
law 'octal literals do too',                 fives({ '0o' ~ mixed(.base(8)) }), -> $t, $n { alike(evals($t), $n) };
law 'hexadecimal literals do too, with letters of either case and width', fives({ my $h = mixed(.base(16)); $h = $h.lc if rnd(2); $h = wide($h) if rnd(2); "0x$h" }),
    -> $t, $n { alike(evals($t), $n) };
law 'so does a literal in any radix',        fives({ my $b = 2 + rnd(35); my $h = mixed(.base($b)); $h = $h.lc if rnd(2); $h = wide($h) if rnd(2); ":{$b}<$h>" }), -> $t, $n { alike(evals($t), $n) };
law 'arithmetic does not care which digits a number was written in', (^12).map({ my ($a, $b) = one-of(@ns), one-of(@ns); (mixed(~$a), mixed(~$b), ($a * $b, $a + $b)) }).eager.list,
    -> $a, $b, $want { alike(EVAL("($a * $b, $a + $b)").List, $want) };
law 'a decimal fraction may use them as well', (^10).map({ my ($a, $b) = rnd(10000), rnd(1000); (mixed("$a.$b"), "$a.$b") }).eager.list, -> $t, $plain { same(EVAL($t), $plain.Rat) };

# Number letters and other numbers: one character is one number
my @single = flat 0x2160 .. 0x2188, 0x2460 .. 0x249B, 0xBC .. 0xBE, 0x2150 .. 0x215E, 0x2189, 0x1369 .. 0x137C, 0x24EA, 0x24FF, 0x3007, 0x3021 .. 0x3029, 0xF2A .. 0xF33, 0x12400 .. 0x12431;
@single = @single.grep({ .uniprop ~~ /^N[l|o]$/ }).list;
my @vulgar = flat 0xBC .. 0xBE, 0x2150 .. 0x215E, 0x2189;
my @whole = @single.grep({ $_ != any(@vulgar) }).list;
law 'a number character that is no digit is a literal with its Unicode value', (^16).map({ [ (^6).map({ one-of(@single) }) ].item }).list, -> @c {
    alike(evals(@c.map(*.chr)), @c.map(*.unival).List) };
law 'and has the type of that value: an Int, or a Rat for a fraction', (^10).map({ one-of(@single) }).list, -> $c { EVAL($c.chr).WHAT === $c.unival.WHAT };
law 'it cannot be used as a digit, not even beside another', (^12).map({ my $c = one-of(@whole).chr; my $d = one-of(@whole).chr; one-of(("$c$d", "0b1$c", "0o7$c", "0x4$c", "0x$c", ":36<utf$c>")) }).list, -> $t {
    throws-a({ EVAL $t }, X::Comp) };
law 'a letter from outside ASCII and its fullwidth twins is no hexadecimal digit', ('0xΓf', '0xfα', '0xЖ', ':36<αω>', ':16<é>', ':36<ß>').list, -> $t { throws-a({ EVAL $t }, X::Comp) };

# The same digits in a string
law 'a string in any digits is that number', @nat.map({ (mixed(~$_), $_) }).list, -> $s, $n {
    ('+' => same(+$s, $n), 'Int' => same($s.Int, $n), '-' => same(-$s, -$n), 'fraction' => equal(+"$s/7", $n / 7)) };
law 'a string with a radix prefix too',      @nat.map({ (mixed(.base(16)), mixed(.base(8)), mixed(.base(2)), $_) }).list, -> $h, $o, $b, $n {
    ('0x' => same(+"0x$h", $n), '0o' => same(+"0o$o", $n), '0b' => same(+"0b$b", $n), ':16<>' => same(+":16<$h>", $n), 'parse-base' => same($h.parse-base(16), $n)) };
law 'a vulgar fraction after a whole number is added to it', (^8).map({ (rnd(1000), one-of(@vulgar)) }).list, -> $n, $c { equal(EVAL($n ~ $c.chr), $n + $c.unival) };
law 'a string that is a vulgar fraction is its value, and rounds down to an Int', @vulgar, -> $c { ('+' => equal(+$c.chr, $c.unival), 'Int' => same($c.chr.Int, $c.unival.Int)) };
law 'a string that holds another kind of number does not convert', @whole, -> $c { throws-a({ $c.chr.Int }, X::Str::Numeric) };

table 'single', @single, -> $c { EVAL $c.chr };

done-laws;
