# Laws behind roast/S15-string-types/Uni.t, Str.t, NF-types.t and NFK-types.t
# Not covered: the quoting adverbs q:nfc, q:nfd, q:nfkc, q:nfkd and qq:nfg, which Roast skips for Rakudo as not yet implemented
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @cps = flat 0x20 .. 0x7E, 0xA0 .. 0x17F, 0x300 .. 0x32F, 0x1E00 .. 0x1E9B, 0xAC00 .. 0xAC20, 0xFB00 .. 0xFB06, 0x1F600 .. 0x1F60F, 0x10FFFD;
my @lists = ([0x44, 0x307, 0x323].item, [].item, |(^250).map({ [ (^rnd(9)).map({ one-of(@cps) }) ].item })).list;
my @seqs  = @lists.grep(*.elems).list;

law 'a Uni keeps the code points it was made of', @lists, -> @c { my $u = Uni.new(|@c);
    ('list' => alike($u.list.List, @c.List), 'elems' => equal($u.elems, +@c), 'codes' => equal($u.codes, +@c), 'each' => so (^@c).map({ $u[$_] === @c[$_] }).all) };
law 'a Uni is made of a list as it is of the same code points one by one', @lists, -> @c { alike(Uni.new(@c).list.List, Uni.new(|@c).list.List) };
law 'a Uni as a number is how many code points it has', @lists, -> @c { my $u = Uni.new(|@c);
    ('+' => same(+$u, +@c), 'Int' => same($u.Int, +@c), 'Numeric' => same($u.Numeric, +@c), 'elems' => same($u.elems, +@c)) };
law 'a Uni is true unless it is empty',      @lists, -> @c { (?Uni.new(|@c) === ?@c) && Uni.new(|@c).Bool === ?@c };
law ':exists holds for the indices below elems', @lists, -> @c { my $u = Uni.new(|@c); so (0 .. 10).map({ ($u[$_]:exists) == ($_ < @c) }).all };
law 'the gist and the raku of a Uni are its code points in hex', @seqs, -> @c { my $u = Uni.new(|@c); my @h = @c.map({ sprintf '%04x', $_ });
    ('gist' => same-str($u.gist.lc, 'uni:0x<' ~ @h.join(' ') ~ '>'), 'raku' => same-str($u.raku.lc, 'uni.new(' ~ @h.map({ "0x$_" }).join(', ') ~ ')')) };
law '.raku.EVAL gives the Uni back, and a normalized one with its type', @lists.head(60), -> @c { my $u = Uni.new(|@c); my ($b, $d) = EVAL("({$u.raku}, {$u.NFD.raku})");
    ('Uni' => $b.WHAT === Uni && alike($b.list.List, @c.List), 'NFD' => $d.WHAT === NFD && alike($d.list.List, $u.NFD.list.List)) };
law 'two Unis are alike when their code points are', (|pairs-of(@lists, @lists), |@lists.head(60).map({ ($_, $_) })).list, -> @a, @b { my ($x, $y) = Uni.new(|@a), Uni.new(|@b);
    my $same = @a.List eqv @b.List;
    ('eqv' => ($x eqv $y) == $same, '~~ itself' => ?($x ~~ Uni.new(|@a)), 'cmp itself' => ($x cmp Uni.new(|@a)) === Same) };
law 'a Uni as a string is a Str, whose code points are the NFC ones', @lists, -> @c { my $u = Uni.new(|@c);
    ('type' => $u.Str.WHAT === Str, 'ords' => alike($u.Str.ords.List, $u.NFC.list.List), '~' => same-str(~$u, $u.Str), 'chrs' => same-str($u.Str, @c.chrs)) };
law 'two Unis joined are the Str of the code points of both', pairs-of(@lists, @lists), -> @a, @b { my $j = Uni.new(|@a) ~ Uni.new(|@b);
    ('type' => $j.WHAT === Str || Mismatch.new(got => $j.^name, want => 'Str'), 'codes' => alike($j.NFC.list.List, Uni.new(|@a, |@b).NFC.list.List)) };

# NFC, NFD, NFKC and NFKD
law 'the normalized types are Unis, not Strs, and behave as lists of code points', pairs-of(@seqs, <NFC NFD NFKC NFKD>), -> @c, $form { my $n = Uni.new(|@c).Str."$form"();
    ('type' => same-str($n.^name, $form), 'isa' => $n ~~ Uni && $n !~~ Str, 'codes' => equal($n.codes, $n.list.elems) && equal($n.elems, $n.codes) && equal(+$n, $n.codes),
     'first' => equal($n[0], $n.list[0]), 'raku' => $n.raku.ends-with(".$form")) };
law 'a Str is turned into each form, and the form back into a Str', @seqs, -> @c { my $s = Uni.new(|@c).Str;
    so <NFC NFD>.map({ $s."$_"().Str eq $s }).all && so <NFKC NFKD>.map({ $s."$_"().Str."$_"().list.List eqv $s."$_"().list.List }).all };

# Str.t
law 'a Str counts characters, its forms code points, and ord is the first NFC one', @seqs, -> @c { my $s = Uni.new(|@c).Str;
    ('type' => $s.WHAT === Str, 'ord' => equal($s.ord, $s.NFC[0]), 'chars' => $s.chars <= $s.NFC.codes <= $s.NFD.codes) };

table 'Uni', @lists.head(60), -> @c { my $u = Uni.new(|@c); ($u.gist, $u.raku, $u.NFD.raku).join(' ') };

law 'a quoted text is exactly a Str, whatever marks its letters have', ("\x[1E9B]\x[323]", 'a', '', |@seqs.head(20).map({ 'a' ~ Uni.new(|$_).Str.subst(/<[\\"$@%&{}]>/, '', :g) })).list, -> $s { my $got = EVAL("\"$s\""); $got.WHAT === Str && same-str($got, $s) };

done-laws;
