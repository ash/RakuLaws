# Laws behind roast/S15-normalization/nfc-0.t to nfc-10.t, nfd-0.t to nfd-10.t, nfkc-0.t to nfkc-10.t,
# nfkd-0.t to nfkd-10.t, nfc-sanity.t, nfd-sanity.t, nfkc-sanity.t, nfkd-sanity.t and nfc-concat.t
#
# Those 49 files are the rows of NormalizationTest.txt written out. The laws here are the ones
# that file is made from (UAX #15), tried on generated sequences of code points.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Blocks where normalization has work to do, and some where it has none.
my @ranges = 0x41 .. 0x7A, 0xA0 .. 0x17F, 0x1A0 .. 0x233, 0x370 .. 0x3FF, 0x400 .. 0x45F, 0x5D0 .. 0x5EA, 0x621 .. 0x64A,
    0x915 .. 0x961, 0x9BE .. 0x9DF, 0xDD9 .. 0xDDE, 0xF40 .. 0xF69, 0x1025 .. 0x102E, 0x1B05 .. 0x1B43, 0x1E00 .. 0x1EFF, 0x1F00 .. 0x1FFE,
    0x2000 .. 0x200A, 0x2070 .. 0x2094, 0x2100 .. 0x2139, 0x2150 .. 0x217F, 0x2190 .. 0x21CF, 0x2200 .. 0x22ED, 0x2460 .. 0x24EA,
    0x3041 .. 0x30FF, 0x3200 .. 0x321E, 0x3300 .. 0x33FF, 0x4E00 .. 0x4E40, 0xF900 .. 0xFA6D, 0xFB00 .. 0xFB06, 0xFB1D .. 0xFB4F,
    0xFB50 .. 0xFBB1, 0xFDF0 .. 0xFDFB, 0xFF01 .. 0xFFDC, 0x1109A .. 0x110AB, 0x1D157 .. 0x1D164, 0x1D1BB .. 0x1D1C0,
    0x1D400 .. 0x1D454, 0x1D7CE .. 0x1D7FF, 0x1F600 .. 0x1F64F, 0x2F800 .. 0x2FA1D;
my @marks = flat 0x300 .. 0x34E, 0x350 .. 0x36F, 0x483 .. 0x487, 0x591 .. 0x5BD, 0x5C1, 0x5C2, 0x64B .. 0x65F, 0x670, 0x6D6 .. 0x6DC,
    0x93C, 0x94D, 0x9BC, 0x9CD, 0xDCA, 0xDCF, 0xE38, 0xE48, 0xF71, 0xF72, 0xF74, 0xF80, 0x1037, 0x1DC0 .. 0x1DE6, 0x20D0 .. 0x20DC,
    0x302A .. 0x302F, 0x3099, 0x309A, 0x110BA, 0x1D165, 0x1D167 .. 0x1D169, 0x1D16D .. 0x1D172;
my @jamo = flat 0x1100 .. 0x1112, 0x1161 .. 0x1175, 0x11A8 .. 0x11C2;
my @syllables = (^200).map({ 0xAC00 + rnd(11172) }).list;
sub from-a-range { my $r = one-of(@ranges); $r.min + rnd($r.elems) }
sub one-cp { my $k = rnd(10); $k < 4 ?? one-of(@marks) !! $k == 4 ?? one-of(@jamo) !! $k == 5 ?? one-of(@syllables) !! from-a-range }

my @singles = (flat @ranges.map({ my $r = $_; |(^12).map({ $r.min + rnd($r.elems) }) }), @syllables.head(60), @marks, @jamo).unique.list;
my @seqs = (^400).map({ [ (^(1 + rnd(7))).map({ one-cp }) ].item }).list;
# One base with several marks: the case canonical ordering is about.
my @marked = (^250).map({ my $r = one-of(@ranges); [ $r.min + rnd($r.elems), |(^(1 + rnd(6))).map({ one-of(@marks) }).eager ].item }).list;
# A composed letter, then marks of which a later one belongs before the mark already in the letter.
my @composed = (^250).map({ [ one-of((0xC0 .. 0x17E, 0x1A0 .. 0x1B0, 0x1CD .. 0x233, 0x1E00 .. 0x1EF9)[rnd(4)]), |(^(1 + rnd(4))).map({ one-of((flat 0x300 .. 0x30C, 0x323 .. 0x328, 0x31B, 0x334, 0x5B1).list) }).eager ].item }).list;
my @all = (|@seqs, |@marked, |@composed);

sub uni(@c) { Uni.new(|@c) }
sub codes($u) { $u.list.List }
# Canonical_Combining_Class as a number, whether given by number or by name.
my %ccc = Not_Reordered => 0, Overlay => 1, Han_Reading => 6, Nukta => 7, Kana_Voicing => 8, Virama => 9, Attached_Below_Left => 200,
    Attached_Below => 202, Attached_Above => 214, Attached_Above_Right => 216, Below_Left => 218, Below => 220, Below_Right => 222,
    Left => 224, Right => 226, Above_Left => 228, Above => 230, Above_Right => 232, Double_Below => 233, Double_Above => 234, Iota_Subscript => 240;
my %seen;
sub ccc($c) { %seen{$c} //= do { my $v = $c.uniprop('Canonical_Combining_Class'); %ccc{$v} // $v.subst(/^CCC/, '').Int } }
sub in-order(@c) { so (1 ..^ @c).map({ ccc(@c[$_]) == 0 || ccc(@c[$_ - 1]) <= ccc(@c[$_]) }).all }
# Canonical ordering as UAX #15 states it: each run of marks, sorted by class, equals kept as they were.
sub ordered(@c) { my (@out, @run);
    for @c { if ccc($_) == 0 { @out.append: @run.sort({ ccc($_) }); @run = (); @out.push: $_ } else { @run.push: $_ } }
    @out.append: @run.sort({ ccc($_) }); @out.List }

# The four forms and one another
law 'each form is idempotent',               @all, -> @c { my $u = uni(@c);
    ('NFC' => alike(codes($u.NFC.NFC), codes($u.NFC)), 'NFD' => alike(codes($u.NFD.NFD), codes($u.NFD)),
     'NFKC' => alike(codes($u.NFKC.NFKC), codes($u.NFKC)), 'NFKD' => alike(codes($u.NFKD.NFKD), codes($u.NFKD))) };
law 'a canonical form is the same after either canonical form', @all, -> @c { my $u = uni(@c);
    ('NFD.NFC' => alike(codes($u.NFD.NFC), codes($u.NFC)), 'NFC.NFD' => alike(codes($u.NFC.NFD), codes($u.NFD))) };
law 'a compatibility form is the same after any form', @all, -> @c { my $u = uni(@c);
    (|<NFC NFD NFKD>.map({ "$_.NFKC" => alike(codes($u."$_"().NFKC), codes($u.NFKC)) }),
     |<NFC NFD NFKC>.map({ "$_.NFKD" => alike(codes($u."$_"().NFKD), codes($u.NFKD)) })) };
law 'a canonical form of a compatibility form is a compatibility form', @all, -> @c { my $u = uni(@c);
    ('NFKD.NFC' => alike(codes($u.NFKD.NFC), codes($u.NFKC)), 'NFKC.NFC' => alike(codes($u.NFKC.NFC), codes($u.NFKC)),
     'NFKC.NFD' => alike(codes($u.NFKC.NFD), codes($u.NFKD)), 'NFKD.NFD' => alike(codes($u.NFKD.NFD), codes($u.NFKD))) };
law 'each form is an object of its own type, and a Uni', @all.head(60), -> @c { my $u = uni(@c);
    ('NFC' => $u.NFC.WHAT === NFC, 'NFD' => $u.NFD.WHAT === NFD, 'NFKC' => $u.NFKC.WHAT === NFKC, 'NFKD' => $u.NFKD.WHAT === NFKD,
     'Uni' => so ($u.NFC, $u.NFD, $u.NFKC, $u.NFKD).all ~~ Uni) };
law 'normalizing leaves the Uni itself alone', @all, -> @c { my $u = uni(@c); $u.NFC; $u.NFD; $u.NFKC; $u.NFKD; alike(codes($u), @c.List) };
law 'the composed forms are never longer than the decomposed ones', @all, -> @c { my $u = uni(@c);
    $u.NFC.codes <= $u.NFD.codes && $u.NFKC.codes <= $u.NFKD.codes && $u.NFD.codes <= $u.NFKD.codes };
law 'ASCII is in every form already',        ascii-strings, -> $s { my @c = $s.ords.List; my $u = uni(@c);
    so <NFC NFD NFKC NFKD>.map({ codes($u."$_"()) eqv @c.List }).all };

# Decomposition and canonical ordering
law 'NFD and NFKD have their marks in canonical order, and so have NFC and NFKC', @all, -> @c { my $u = uni(@c);
    (|<NFD NFKD NFC NFKC>.map({ $_ => in-order(codes($u."$_"())) })) };
law 'NFD is the NFD of each code point, put in canonical order', @all, -> @c {
    alike(codes(uni(@c).NFD), ordered(@c.map({ |Uni.new($_).NFD.list }).List)) };
law 'NFKD is the NFKD of each code point, put in canonical order', @all, -> @c {
    alike(codes(uni(@c).NFKD), ordered(@c.map({ |Uni.new($_).NFKD.list }).List)) };
law 'what NFD gives does not decompose further', @all, -> @c { so uni(@c).NFD.list.map({ codes(Uni.new($_).NFD) eqv ($_,) }).all };
law 'two marks of different classes may change places, of one class they may not',
        (^400).map({ (one-of((0x41 .. 0x5A).list), one-of(@marks), one-of(@marks)) }).list, -> $b, $m, $n {
    my ($x, $y) = Uni.new($b, $m, $n), Uni.new($b, $n, $m);
    my $free = ccc($m) != ccc($n) && ccc($m) && ccc($n) || codes(Uni.new($m).NFD) eqv codes(Uni.new($n).NFD);
    ('NFD' => ?$free == (codes($x.NFD) eqv codes($y.NFD)), 'NFC' => ?$free == (codes($x.NFC) eqv codes($y.NFC))) };

# The properties behind the algorithm
law 'Decomposition_Type says which forms change a code point', @singles, -> $c { my $t = $c.uniprop('Decomposition_Type'); my $u = Uni.new($c);
    my ($d, $k) = codes($u.NFD) eqv ($c,), codes($u.NFKD) eqv ($c,);
    $t eq 'None' ?? $d && $k !! $t eq 'Canonical' ?? !$d && !$k !! $d && !$k };
law 'Full_Composition_Exclusion: no such code point is left in NFC or NFKC', @all, -> @c { my $u = uni(@c);
    !so (|$u.NFC.list, |$u.NFKC.list).map({ $_.uniprop('Full_Composition_Exclusion') }).any };
law 'a code point is its own NFC unless it is excluded from composition', @singles, -> $c {
    (codes(Uni.new($c).NFC) eqv ($c,)) == !$c.uniprop('Full_Composition_Exclusion') };
law 'NFC_Quick_Check is No just for the code points NFC changes', @singles, -> $c {
    ($c.uniprop('NFC_Quick_Check').starts-with('N')) == !(codes(Uni.new($c).NFC) eqv ($c,)) };
law 'a sequence in order whose every NFC_Quick_Check is Yes is in NFC', @all, -> @c {
    in-order(@c) && so(@c.map({ .uniprop('NFC_Quick_Check').starts-with('Y') }).all) ?? alike(codes(uni(@c).NFC), @c.List) !! True };

# Hangul, where composition is arithmetic
law 'a Hangul syllable decomposes by arithmetic, and composes back', @syllables, -> $s { my $i = $s - 0xAC00;
    my @d = 0x1100 + $i div 588, 0x1161 + ($i % 588) div 28, |(0x11A7 + $i % 28 if $i % 28);
    ('NFD' => alike(codes(Uni.new($s).NFD), @d.List), 'NFKD' => alike(codes(Uni.new($s).NFKD), @d.List), 'NFC' => alike(codes(uni(@d).NFC), ($s,))) };
law 'a Hangul syllable without a final takes one after it', pairs-of(@syllables, (0x11A7 .. 0x11C3), :n(200)), -> $s, $t {
    my $composes = ($s - 0xAC00) %% 28 && 0x11A7 < $t < 0x11C3;
    alike(codes(Uni.new($s, $t).NFC), $composes ?? ($s + $t - 0x11A7,) !! ($s, $t)) };

# nfc-concat.t, and the same for the other forms
law 'the forms of a concatenation do not depend on where it was cut', @all, -> @c { my $u = uni(@c); my $cut = (@c div 2) max 1;
    my $j = uni(@c[^$cut]) ~ uni(@c[$cut .. *]);
    (|<NFC NFD NFKC NFKD>.map({ $_ => alike(codes($j."$_"()), codes($u."$_"())) })) };
law 'NFC of every cut of a short sequence',  @marked.head(120), -> @c { my $want = codes(uni(@c).NFC);
    so (1 ..^ @c).map({ codes((uni(@c[^$_]) ~ uni(@c[$_ .. *])).NFC) eqv $want }).all };

table 'NFC',  @all.head(150), -> @c { uni(@c).NFC.list.List };
table 'NFD',  @all.head(150), -> @c { uni(@c).NFD.list.List };
table 'NFKC', @all.head(150), -> @c { uni(@c).NFKC.list.List };
table 'NFKD', (|@all.head(100), |@singles.map({ [$_].item })), -> @c { uni(@c).NFKD.list.List };

done-laws;
