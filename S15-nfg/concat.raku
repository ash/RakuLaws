# Laws behind roast/S15-nfg/concat-stable.t, concatenation.t and mass-equality.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @bases = flat 0x41 .. 0x5A, 0x61 .. 0x7A, 0xC0 .. 0xFF, 0x1E0A .. 0x1E0D, 0x3B1 .. 0x3C9, 0xFACF, 0xFAD0, 0xFAD7, 0x4E00, 0x915, 0x924, 0xE01;
my @marks = flat 0x300 .. 0x30C, 0x323 .. 0x327, 0x31B, 0x334, 0x338, 0x345, 0x5B0, 0x93C, 0x94D, 0x200D, 0xFE0F;
my @other = flat 0x0D, 0x0A, 0x0D, 0x0A, 0x1100, 0x1161, 0x11A8, 0xAC00, 0x1F1E6 .. 0x1F1E9, 0x1F468, 0x1F525, 0x600, 0x903, 0x20;
sub cp { my $k = rnd(10); $k < 4 ?? one-of(@marks) !! $k < 7 ?? one-of(@bases) !! one-of(@other) }
my @seqs = (^300).map({ [ (^(2 + rnd(8))).map({ cp }) ].item }).list;
sub text(@c) { Uni.new(|@c).Str }
my @strs = (|strings(:n(60)), |@seqs.head(120).map({ text($_) })).list;

# Joining is done on code points: a character may form, or grow, where two strings meet.
law 'a string does not depend on where it was cut and joined again', @seqs, -> @c { my $want = text(@c);
    my @bad = (1 ..^ @c).grep({ my $j = @c[^$_].map({ $_ }).chrs ~ @c[$_ .. *].chrs; !($j eq $want && $j.chars == $want.chars && $j.ords.List eqv $want.ords.List) });
    @bad ?? alike((@c[^@bad[0]].chrs ~ @c[@bad[0] .. *].chrs).comb.map(*.ords.List).List, $want.comb.map(*.ords.List).List) && False !! True };
law 'joining code points one at a time gives the string of them all', @seqs, -> @c { my $want = text(@c);
    my $s = ''; $s ~= .chr for @c;
    ('~=' => same-str($s, $want), 'join' => same-str(@c.map(*.chr).join, $want), '[~]' => same-str(([~] @c.map(*.chr)), $want), 'chrs' => same-str(@c.chrs, $want),
     'interpolated' => same-str("{@c[0].chr}{@c[1 .. *].chrs}", $want), 'chars' => equal($s.chars, $want.chars)) };
law '~ is associative, characters and all',  triples-of(@strs, @strs, @strs), -> $a, $b, $c { my ($x, $y) = ($a ~ $b) ~ $c, $a ~ ($b ~ $c);
    ('string' => same-str($x, $y), 'chars' => equal($x.chars, $y.chars), 'comb' => alike($x.comb.List, $y.comb.List)) };
law 'the code points of a ~ b are those of a then b, in NFC', (("\x[E9,334]", "\x[327]"), |pairs-of(@strs, @strs)).List, -> $a, $b {
    alike(($a ~ $b).ords.List, Uni.new(|$a.ords, |$b.ords).NFC.list.List) };
law 'a concatenation never has more characters than its two sides', pairs-of(@strs, @strs), -> $a, $b { ($a ~ $b).chars <= $a.chars + $b.chars };
law 'joining before a letter adds the characters up, unless the left side ends in a prepended mark', pairs-of(@strs.grep({ !.ends-with("\x[600]") }).list, words-domain(:n(60))), -> $a, $w {
    equal(($a ~ $w).chars, $a.chars + $w.chars) };
law 'x repeats a string as ~ would',         pairs-of(@strs, (0 .. 6)), -> $s, $n { my $want = ''; $want ~= $s for ^$n;
    ('string' => same-str($s x $n, $want), 'chars' => equal(($s x $n).chars, $want.chars), 'ords' => alike(($s x $n).ords.List, $want.ords.List)) };
law 'x repeats a lone mark, or a mark after a letter', pairs-of(@marks, (1 .. 6)), -> $m, $n {
    ('marks' => alike(($m.chr x $n).ords.List, Uni.new($m xx $n).NFC.list.List),
     'after a letter' => alike(('a' ~ $m.chr x $n).ords.List, Uni.new(0x61, |($m xx $n)).NFC.list.List),
     'before one' => alike(($m.chr x $n ~ 'a').ords.List, Uni.new(|($m xx $n), 0x61).NFC.list.List)) };
law 'join puts the separator between, characters and all', ((['', '', ''], "\x[308]a"), (['', '', ''], "\x[308,327]"), |pairs-of(lists-of(@strs, :n(60), :max(5)), @strs)).List, -> @l, $sep {
    my $want = ''; for ^@l { $want ~= $sep if $_; $want ~= @l[$_] }
    ('string' => same-str(@l.join($sep), $want), 'chars' => equal(@l.join($sep).chars, $want.chars)) };
law 'n letters joined with marks are n characters', pairs-of((1 .. 9), @marks.grep({ $_ != 0x200D }).list), -> $n, $m {
    equal(('D' xx $n).join($m.chr).chars, $n) };
law 'a string cut at a carriage return meets its line feed again', pairs-of(strings(:n(60)), strings(:n(60))), -> $a, $b {
    ('string' => same-str(($a ~ "\r") ~ ("\n" ~ $b), $a ~ "\r\n" ~ $b), 'chars' => equal((($a ~ "\r") ~ ("\n" ~ $b)).chars, ($a ~ "\r\n" ~ $b).chars)) };
law 'CR LF counts as one character, as LF does', strings(:n(100)).grep({ !.contains("\r") }).list, -> $s { my $t = $s ~ "\nx\n" ~ $s;
    equal($t.subst("\n", "\r\n", :g).chars, $t.chars) };
law 'regional indicators pair up from the left, however they were joined', pairs-of((0 .. 9), (0 .. 9)), -> $m, $n {
    my ($a, $b) = [(0x1F1E6 + $_) for ^$m].chrs, [(0x1F1F0 + $_) for ^$n].chrs;
    my @all = (|$a.ords, |$b.ords);
    ('chars' => equal(($a ~ $b).chars, ($m + $n + 1) div 2), 'pairs' => alike(($a ~ $b).comb.map(*.ords.List).List, @all.rotor(2, :partial).map(*.List).List)) };

# mass-equality.t: canonical equivalence is equality of strings
my @marked = (^200).map({ [ one-of(@bases), |(^(1 + rnd(5))).map({ one-of(@marks) }).eager ].item }).list;
law 'strings are equal just when their NFD is', (|pairs-of(@marked, @marked), |@marked.map({ ($_, [$_[0], |$_[1 .. *].reverse].item) })).list, -> @a, @b {
    my ($x, $y) = text(@a), text(@b); my $same = $x.NFD.list.List eqv $y.NFD.list.List;
    ('eq' => ($x eq $y) == $same, 'ne' => ($x ne $y) != $same, '===' => ($x === $y) == $same, 'cmp' => ($x cmp $y === Same) == $same, 'key' => (%($x => 1){$y}:exists) == $same) };
law 'a string is equal to the string of any canonical form of it', @seqs, -> @c { my $u = Uni.new(|@c);
    ('NFC' => same-str($u.NFC.Str, $u.Str), 'NFD' => same-str($u.NFD.Str, $u.Str), 'chars' => equal($u.NFD.Str.chars, $u.Str.chars)) };
law 'compatibility equivalents are different strings', (0xFB00 .. 0xFB06, 0x2460 .. 0x2473, 0xFF21 .. 0xFF3A, 0x2160 .. 0x216B).map({ |$_ }).list, -> $c {
    $c.chr ne $c.chr.NFKC.Str && same-str($c.chr.NFKC.Str.NFKC.Str, $c.chr.NFKC.Str) };

table 'joined', pairs-of(@strs, @strs, :n(200)), -> $a, $b { ($a ~ $b).comb.map(*.ords.List.raku).join(' ') };

done-laws;
