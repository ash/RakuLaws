# Laws behind roast/S15-nfg/case-change.t and regex.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Letters whose case changes one code point to one, and marks that have no case.
my @letters = flat 'a' .. 'z', 'A' .. 'Z', (0xE0 .. 0xF6, 0xC0 .. 0xD6, 0x1E0A .. 0x1E0D, 0x3B1 .. 0x3C1, 0x391 .. 0x3A1, 0x430 .. 0x44F, 0x410 .. 0x42F).map({ |$_ }).map(*.chr);
my @marks = flat 0x300 .. 0x304, 0x306 .. 0x30C, 0x323 .. 0x328, 0x31B, 0x334, 0x338, 0x35C;
my @tails = (^200).map({ (^rnd(6)).map({ one-of(@marks) }).chrs }).list;
my @marked = pairs-of(@letters, @tails, :n(400));
my @ligatures = (0xFB00 .. 0xFB06, 0xDF, 0x149, 0x1F0).map({ |$_ }).map(*.chr).list;
my @s = (|strings(:n(80)), |@marked.head(150).map({ $_[0] ~ $_[1] })).list;

law 'uc, lc, tc and fc change the letter and keep its marks', (('y', "\x[334,30A,308]"), |@marked).List, -> $l, $m { my $x = $l ~ $m;
    ('uc' => same-str($x.uc, $l.uc ~ $m), 'lc' => same-str($x.lc, $l.lc ~ $m), 'tc' => same-str($x.tc, $l.tc ~ $m), 'fc' => same-str($x.fc, $l.fc ~ $m)) };
law 'a marked letter is one character in either case', @marked, -> $l, $m { my $x = $l ~ $m;
    equal($x.chars, 1) && equal($x.uc.chars, 1) && equal($x.lc.chars, 1) && equal($x.tc.chars, 1) && equal($x.fc.chars, 1) };
law 'marks keep their canonical order through a change of case', (('y', "\x[334,30A,308]"), |@marked).List, -> $l, $m { my $x = $l ~ $m;
    ('uc' => alike($x.uc.NFD.list.List, ($l.uc ~ $m).NFD.list.List), 'lc' => alike($x.lc.NFD.list.List, ($l.lc ~ $m).NFD.list.List)) };
law 'uc, lc and fc are idempotent',          ("W\x[30A,309]", |@s).List, -> $x {
    ('uc' => same-str($x.uc.uc, $x.uc), 'lc' => same-str($x.lc.lc, $x.lc), 'fc' => same-str($x.fc.fc, $x.fc)) };
law 'a letter that becomes several keeps its marks on the first', pairs-of(@ligatures, @tails), -> $l, $m { my $x = $l ~ $m;
    my sub put($t) { my @c = $t.NFD.list; my $i = 1; $i++ while $i < @c && @c[$i].uniprop ~~ /^M/; @c[^$i].chrs ~ $m ~ @c[$i .. *].chrs }
    ('uc' => same-str($x.uc, put($l.uc)), 'tc' => same-str($x.tc, put($l.tc)), 'fc' => same-str($x.fc, put($l.fc)), 'lc' => same-str($x.lc, put($l.lc))) };
law 'prepended marks stay in front through a change of case', pairs-of(('a' .. 'z'), (0 .. 9)), -> $l, $n {
    my ($p, $e) = "\x[600]" x $n, "\x[30C]" x (9 - $n); my ($lower, $upper) = $p ~ $l ~ "\x[301]" ~ $e, $p ~ $l.uc ~ "\x[301]" ~ $e;
    ('uc' => same-str($lower.uc, $upper), 'lc' => same-str($upper.lc, $lower), 'chars' => equal($lower.uc.chars, $lower.chars)) };

# regex.t: a regex matches characters, not code points
my @odd = @marked.grep({ ($_[0] ~ $_[1]).NFC.codes > 1 }).list;
law 'the dot matches whole characters',      (^200).map({ [ (^(1 + rnd(5))).map({ my $x = one-of(@marked); $x[0] ~ $x[1] }) ].item }).list, -> @l { my $s = @l.join; my $n = +@l;
    ('n dots' => ?($s ~~ /^ . ** {$n} $/), 'not more' => !($s ~~ /^ . ** {$n + 1} $/), 'comb' => alike($s.comb(/./).List, @l.List), '\w' => alike($s.comb(/\w/).List, @l.List)) };
law '\w and the case properties look at the letter under the marks', @marked, -> $l, $m { my $x = $l ~ $m;
    ('\w' => ?($x ~~ /^\w$/), 'L' => ?($x ~~ /^<:L>$/), 'Lu' => ?($x ~~ /^<:Lu>$/) == ?($l ~~ /^<:Lu>$/), 'Ll' => ?($x ~~ /^<:Ll>$/) == ?($l ~~ /^<:Ll>$/)) };
law 'a marked letter is not the bare letter to a regex', @odd, -> $l, $m { my $x = $l ~ $m; my $bare = $l;
    ('literal' => !($x ~~ /$bare/), 'range' => !($x ~~ /<[a..zA..Z]>/), 'nor its first code point' => !($x ~~ / <{ '"\x[' ~ $x.ord.base(16) ~ ']"' }> /)) };
law 'ignoremark finds the letter under the marks', @marked, -> $l, $m { my $x = $l ~ $m; my $bare = $l.NFD.list[0].chr;
    so $x ~~ /:ignoremark ^ $bare $/ };
law 'a string matches itself, marks and all', @odd, -> $l, $m { my $x = $l ~ $m; ?($x ~~ /^ $x $/) && ?("a{$x}b" ~~ /a $x b/) };

table 'case', (|@ligatures, |@marked.head(80).map({ $_[0] ~ $_[1] }), 'ΑΣ', 'ΑΣΑ', 'Σ', 'ΑΣ.', "\x[345]", "α\x[345]", "İ", "ı", "ŉ", "ΐ"), -> $x { ($x.uc, $x.lc, $x.tc, $x.fc).map(*.ords.List.raku).join(' ') };

done-laws;
