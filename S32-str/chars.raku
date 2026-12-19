# Laws behind roast/S32-str/flip.t, length.t, ords.t, bool.t, numeric.t, append.t and pos.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings;
my @ss = pairs-of(@s, @s);
sub thrown(&code) { try code(); $! }
# Code points that are one character each and stay themselves under NFC.
my @cp = flat 0x20 .. 0x7E, 0xA1 .. 0xFF, 0x391 .. 0x3A1, 0x410 .. 0x44F, 0x4E00 .. 0x4E20, 0x1F600 .. 0x1F610, 0x1D11E, 0x10FFFD;

# flip
law 'flip twice is the string',              @s, -> $x { same-str($x.flip.flip, $x) };
law 'flip keeps the length',                 @s, -> $x { equal($x.flip.chars, $x.chars) };
law 'flip is the characters in reverse',     @s, -> $x { same-str($x.flip, $x.comb.reverse.join) };
law 'flip of a concatenation is the flips the other way round', @ss, -> $x, $y { same-str(($x ~ $y).flip, $y.flip ~ $x.flip) };
law 'flip moves the character at i to chars - 1 - i', @s, -> $x { my $f = $x.flip;
    so (^$x.chars).map({ $f.substr($x.chars - 1 - $_, 1) eq $x.substr($_, 1) }).all };
law 'the sub flip agrees with the method',   @s, -> $x { same-str(flip($x), $x.flip) };
law 'flip leaves its invocant alone',        @s, -> $x { my $y = $x; $y.flip; same-str($y, $x) };
law 'flip keeps a character and its marks together', @s, -> $x { same-str(("e\x[301]" ~ $x ~ "o\x[308]\x[323]").flip, "o\x[308]\x[323]" ~ $x.flip ~ "e\x[301]") };
law 'a string of one character repeated is its own flip', pairs-of(@cp, (0 .. 6)), -> $c, $n { same-str(($c.chr x $n).flip, $c.chr x $n) };
law 'flip of a number flips its string',     ints(:n(80)), -> $v { same-str($v.flip, (~$v).flip) };
law 'a string is a palindrome when it is its flip', @s, -> $x { my $p = $x ~ $x.flip; same-str($p.flip, $p) };

# chars and codes (length is not a method)
law 'chars is the number of characters comb gives', @s, -> $x { equal($x.chars, $x.comb.elems) };
law 'codes is the number of ords',           @s, -> $x { equal($x.codes, $x.ords.elems) && equal($x.codes, $x.NFC.elems) };
law 'there are at least as many codes as chars', @s, -> $x { $x.codes >= $x.chars && $x.chars >= 0 };
law 'chars and codes add up over concatenation', @ss, -> $x, $y {
    ('chars' => equal(($x ~ $y).chars, $x.chars + $y.chars), 'codes' => equal(($x ~ $y).codes, $x.codes + $y.codes)) };
law 'chars of a repetition',                 pairs-of(@s, (0 .. 5)), -> $x, $n { equal(($x x $n).chars, $x.chars * $n) };
law 'chars and codes are Ints, and the subs agree', @s, -> $x {
    same(chars($x), $x.chars) && $x.codes.WHAT === Int && $x.chars.WHAT === Int };
law 'a mark makes a code but not a character', pairs-of(@s.grep(*.chars), (0x300, 0x301, 0x308, 0x323)), -> $x, $m { my $y = $x ~ $m.chr;
    $x.substr(*-1) ~~ /<:L>/ ?? equal($y.chars, $x.chars) && $y.NFD.elems == $x.NFD.elems + 1 !! True };
law 'ASCII: bytes, codes and chars are the same', ascii-strings, -> $x {
    equal($x.encode('utf8').bytes, $x.chars) && equal($x.codes, $x.chars) };
law 'the empty string is the only one with no characters', @s, -> $x { ($x.chars == 0) == ($x eq '') };
law 'chars of a number is the length of its string', ints(:n(80)), -> $v { equal($v.chars, (~$v).chars) };
law 'Str has no method length',              @s.head(20), -> $x { thrown({ $x.length }) ~~ X::Method::NotFound };

# ord, ords, chr, chrs
law 'chrs undoes ords',                      @s, -> $x { same-str($x.ords.chrs, $x) && same-str(chrs($x.ords), $x) };
law 'ords undoes chrs',                      lists-of(@cp), -> @l { alike(@l.chrs.ords.List, @l.List) };
law 'ord undoes chr',                        @cp, -> $c { same($c.chr.ord, $c) && same(ord(chr($c)), $c) };
law 'ord is the first of ords',              @s, -> $x { $x.chars ?? same($x.ord, $x.ords[0]) !! !$x.ord.defined };
law 'ords of a concatenation',               @ss, -> $x, $y { alike(($x ~ $y).ords.List, (|$x.ords, |$y.ords)) };
law 'ords is the ords of each character',    @s, -> $x { alike($x.ords.List, $x.comb.map(*.ords).flat.List) };
law 'chrs is chr of each joined',            lists-of(@cp), -> @l { same-str(@l.chrs, @l.map(*.chr).join) && same-str(chrs(@l), @l.chrs) };
law 'the sub ords agrees with the method, and the ords are Ints', @s, -> $x {
    alike(ords($x).List, $x.ords.List) && so $x.ords.all ~~ Int };
law 'ords are the code points of the string in NFC', @s, -> $x { alike($x.ords.List, $x.NFC.list.List) };
law 'ASCII: the ord of a letter and its upper case differ by 32', ('a' .. 'z'), -> $c { equal($c.ord - $c.uc.ord, 32) };
law 'characters compare as their ords do',   pairs-of(@cp, @cp), -> $a, $b { ($a.chr cmp $b.chr) === ($a <=> $b) && ($a.chr lt $b.chr) == ($a < $b) };

# Bool
law 'a string is true unless it is empty',   @s, -> $x {
    ('?' => same(?$x, $x.chars > 0), 'Bool' => same($x.Bool, $x ne ''), 'so' => same(so($x), ?$x), '!' => same(!$x, $x eq ''), 'not' => same(not($x), !$x)) };
law 'a string of zeros is true',             (1 .. 6), -> $n { ?('0' x $n) === True && ?(' ' x $n) === True && ?'0.0' === True };

# Numeric: +"..."
my @int = ints(:n(100));
my @nat = @int.map(*.abs).list;
law 'the string of an Int is that Int again', @int, -> $n { same(+(~$n), $n) && same((~$n).Numeric, $n) && same((~$n).Int, $n) };
law 'a leading + or zeros, and white space around, change nothing', @nat, -> $n {
    ('+' => same(+"+$n", $n), 'zeros' => same(+"000$n", $n), 'spaces' => same(+"  $n ", $n), 'tab' => same(+"\t$n\n", $n),
     'minus' => same(+"-$n", -$n), 'U+2212' => same(+"\x[2212]$n", -$n)) };
law 'the radix prefixes 0x, 0o, 0b and 0d',  @nat, -> $n {
    ('0x' => same(+('0x' ~ $n.base(16)), $n), '0x lc' => same(+('0x' ~ $n.base(16).lc), $n), '0o' => same(+('0o' ~ $n.base(8)), $n),
     '0b' => same(+('0b' ~ $n.base(2)), $n), '0d' => same(+('0d' ~ $n), $n), '-0x' => same(+('-0x' ~ $n.base(16)), -$n),
     '0x_' => same(+('0x_' ~ $n.base(16)), $n)) };
law 'the radix forms :16<...>',              pairs-of(@nat, (2 .. 36)), -> $n, $b { same(+":{$b}<{$n.base($b)}>", $n) };
law 'underscores between digits are allowed, elsewhere not', @nat.grep(* > 9).list, -> $n { my $t = ~$n;
    ('between' => same(+($t.substr(0, 1) ~ '_' ~ $t.substr(1)), $n), 'after' => !(+($t ~ '_')).defined,
     'double' => !(+($t.substr(0, 1) ~ '__' ~ $t.substr(1))).defined) };
law 'a decimal string is a Rat',             pairs-of(@int.grep(*.abs < 10 ** 15), (1 .. 6)), -> $n, $d { my $r = $n / 10 ** $d;
    my $t = ($n < 0 ?? '-' !! '') ~ ($n.abs div 10 ** $d) ~ '.' ~ sprintf('%0*d', $d, $n.abs mod 10 ** $d);
    +$t ~~ Rat && equal(+$t, $r) };
law 'a fraction string a/b is a Rat',        pairs-of(@int.grep(*.abs < 2 ** 60), (1 .. 99)), -> $n, $d {
    +"$n/$d" ~~ Rat && equal(+"$n/$d", $n / $d) };
law 'a string with an exponent is a Num',    pairs-of((-999 .. 999), (-20 .. 20)), -> $m, $e {
    ('e' => same(+"{$m}e{$e}", "{$m}e{$e}".EVAL), 'E' => same(+"{$m}E{$e}", +"{$m}e{$e}"), 'type' => +"{$m}e{$e}" ~~ Num) };
law 'the string of a Num is that Num again', finite-nums, -> $x { equal(+(~$x), $x) };
law 'the string of a Rat with few decimals is that Rat again', (^200).map({ (rnd(2000001) - 1000000) / 1000 }), -> $r { equal(+(~$r), $r) };
law 'Inf, -Inf and NaN',                     (1,), -> $ {
    ('Inf' => same(+'Inf', Inf), '-Inf' => same(+'-Inf', -Inf), '+Inf' => same(+'+Inf', Inf), 'NaN' => is-nan(+'NaN')) };
law 'a complex string is a Complex',         pairs-of((-50 .. 50), (-50 .. 50)), -> $a, $b { my $sign = $b < 0 ?? '-' !! '+';
    same(+"{$a}{$sign}{$b.abs}i", Complex.new($a, $b)) };
law 'an empty or blank string is 0',         ('', ' ', '   ', "\t", "\n "), -> $x { same(+$x, 0) };
law 'a string that is not a number fails with X::Str::Numeric', (flat words-domain(:n(60)).grep({ $_ ne 'Inf' | 'NaN' | 'e' | 'i' }), 'a+123', '123foo', '123+', '1__2', '123_', '0b112', '0b', '0o8', '0x', '1 2', '1e', '--1', '1.', '.', '1..2', '1+i', '1 +2i', '1+2', '2i+1'), -> $x {
    my $r = +$x; my $ok = $r ~~ Failure && $r.exception ~~ X::Str::Numeric; $r.so; $ok };
law 'arithmetic on numeric strings is arithmetic on the numbers', pairs-of(@int, @int), -> $a, $b {
    ('+' => same(~$a + ~$b, $a + $b), '*' => same(~$a * ~$b, $a * $b), '-' => same(~$a - ~$b, $a - $b), '==' => (~$a == ~$b) == ($a == $b)) };

# ~ (append.t)
law '~ is associative',                      triples-of(@s, @s, @s), -> $a, $b, $c { same-str(($a ~ $b) ~ $c, $a ~ ($b ~ $c)) };
law 'the empty string is the identity of ~',  @s, -> $x { same-str($x ~ '', $x) && same-str('' ~ $x, $x) };
law '~= is ~',                               @ss, -> $x, $y { my $z = $x; $z ~= $y; same-str($z, $x ~ $y) && same-str(($z ~= ''), $x ~ $y) };
law 'a concatenation starts with its left side and ends with its right', @ss, -> $x, $y {
    ($x ~ $y).starts-with($x) && ($x ~ $y).ends-with($y) && same-str(($x ~ $y).substr($x.chars), $y) };
law '~ is commutative only when it has to be', @ss, -> $x, $y { $x eq $y ?? $x ~ $y eq $y ~ $x !! $x.chars != $y.chars || $x ~ $y ne $y ~ $x };
law '~ makes strings of numbers',            pairs-of(@int, @int), -> $a, $b { same-str($a ~ $b, "$a$b") && ($a ~ $b) ~~ Str };
law '[~] is join',                           lists-of(@s.head(40)), -> @l { same-str(([~] @l), @l.join) };
law 'x is repeated ~',                       pairs-of(@s, (0 .. 6)), -> $x, $n { my $want = ''; $want ~= $x for ^$n;
    ('value' => same-str($x x $n, $want), 'sum' => same-str($x x $n ~ $x x 2, $x x ($n + 2)), 'none' => same-str($x x -$n, $n ?? '' !! '')) };
law '~ leaves its operands alone',           @ss, -> $x, $y { my ($a, $b) = $x, $y; my $c = $a ~ $b; same-str($a, $x) && same-str($b, $y) };

# pos.t: a Str has no .pos, a match says where it ended
law 'Str has no method pos',                 @s.head(20), -> $x { thrown({ $x.pos }) ~~ X::Method::NotFound };
law 'a match ends where the matched text ends', (^200).map({ my $x = one-of(@s); my $i = rnd($x.chars + 1); ($x, $i, rnd(4)) }), -> $x, $i, $n {
    my $t = $x.substr($i, $n); my $m = $x ~~ / $t /;
    ('matched' => ?$m, 'to' => equal($m.to, $m.from + $t.chars), 'from' => equal($m.from, $x.index($t)), 'text' => same-str(~$m, $t)) };

table 'flip',    @s, -> $x { $x.flip };
table 'chars',   @s, -> $x { $x.chars };
table 'codes',   @s, -> $x { $x.codes };
table 'ords',    @s.head(60), -> $x { $x.ords.List };
table 'chr',     (flat 0 .. 0x30, 0x7F .. 0xA0, 0x300, 0x340, 0x341, 0x2000, 0x2001, 0x212B, 0xD7FF, 0xE000, 0xFFFF, 0x10000, 0x10FFFF), -> $c { $c.chr.ords.List };
table 'numeric', ('', ' ', '123', ' 123', '0000123', '1_2_3', '+123', '-123', 'a+123', '123foo', '1__2', '123_', '0b111', '0b1_1_1', '0b_1', '0b112', '0b',
    '0o77', '0o8', '0d123', '0x1F', '0x1f', '0xG', ':16<ff>', ':2<1.1>', ':16<FF.8>', '1.5', '.5', '5.', '1e5', '1E5', '1e', '1e+5', '1e-5', '1.5e0', 'Inf', '-Inf',
    '+Inf', 'NaN', '-NaN', '∞', '-∞', '1/2', '-1/2', '1/0', '0/0', '1/-2', '3/6', '1+2i', '1-2i', '1e0+2e0i', 'i', '2i', '1+i', 'Inf+Infi', '1 + 2i', '１２３', '٤٢',
    '½', '1_000.5', '1._5', '0x1.8', '1e1_0', '1e400', '-0', '-0.0', '-0e0', '0e0', '3.', '+', '-', '−5', '0b101.1', '1e0i', '42 '), -> $x { +$x };

done-laws;
