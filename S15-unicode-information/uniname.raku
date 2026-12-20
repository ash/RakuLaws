# Laws behind roast/S15-unicode-information/uniname.t
# Not covered: the adverbs :one and :either, which Roast skips for Rakudo as not yet implemented
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @ranges = 0x20 .. 0x7E, 0xA0 .. 0x24F, 0x300 .. 0x36F, 0x370 .. 0x3FF, 0x400 .. 0x52F, 0x531 .. 0x556, 0x5D0 .. 0x5EA, 0x600 .. 0x6FF, 0x904 .. 0x939,
    0xE01 .. 0xE3A, 0x1100 .. 0x11FF, 0x1E00 .. 0x1EFF, 0x2010 .. 0x2027, 0x2070 .. 0x2071, 0x2190 .. 0x23CF, 0x2500 .. 0x27BF, 0x3041 .. 0x3096,
    0xA000 .. 0xA48C, 0xFB00 .. 0xFB06, 0xFF01 .. 0xFFBE, 0x10000 .. 0x1000B, 0x1D100 .. 0x1D126, 0x1D400 .. 0x1D454, 0x1F300 .. 0x1F5FF, 0x1F600 .. 0x1F64F;
sub cp { my $r = one-of(@ranges); $r.min + rnd($r.elems) }
my @cps = (^500).map({ cp }).grep({ .uniprop ne 'Cn' }).unique.list;
my @strs = (^120).map({ (^rnd(6)).map({ cp }).chrs }).list;
my @syllables = (^150).map({ 0xAC00 + rnd(11172) }).list;
sub hex($c) { $c.base(16).fmt('%04s').subst(' ', '0', :g) }

law 'uniparse of a name gives its character', @cps, -> $c { alike(uniparse($c.uniname).NFC.list.List, Uni.new($c).NFC.list.List) };
law 'uniparse does not mind the case of a name', @cps.head(120), -> $c { alike(uniparse($c.uniname.lc).ords.List, uniparse($c.uniname).ords.List) };
law 'uniparse takes several names with commas between', @strs.grep(*.chars).list, -> $s { my $names = $s.ords.map(*.uniname).join(', ');
    $names.contains('<') ?? True !! ('sub' => same-str(uniparse($names), $s), 'method' => same-str($names.uniparse, $s)) };
law '\c[...] in a string is the character of that name', (^12).map({ [ (^5).map({ one-of(@cps) }) ].item }).list, -> @c {
    @c.map(*.uniname).join.contains('<') ?? True !! same-str(EVAL('"\c[' ~ @c.map(*.uniname).join(', ') ~ ']"'), @c.chrs) };
law 'no two characters have the same name',  (|pairs-of(@cps, @cps), |@cps.map({ ($_, $_ + 1) })).list, -> $a, $b { ($a.uniname eq $b.uniname) == ($a == $b) };
law 'uninames is the names of the code points, uniname the name of the first', ("\x[378]", |@strs).List, -> $s {
    ('uninames' => alike($s.uninames.List, $s.ords.map(*.uniname).List), 'sub' => alike(uninames($s).List, $s.uninames.List),
     'uniname' => $s ?? same-str($s.uniname, $s.ord.uniname) && same-str(uniname($s), $s.uniname) !! $s.uniname === Nil && uniname($s) === Nil) };
law 'the sub and the method give the same name, which is the property Name', @cps, -> $c {
    ('sub' => same-str(uniname($c), $c.uniname), 'Name' => same-str($c.uniprop('Name'), $c.uniname), 'na' => same-str($c.uniprop('na'), $c.uniname)) };
law 'a name is written in capitals, digits, spaces and hyphens', @cps, -> $c { ?($c.uniname ~~ /^ <[A..Z]> <[A..Z0..9\ \-]>* $/) || Mismatch.new(got => $c.uniname, want => 'a name') };

# Names made by rule
law 'the name of a Hangul syllable is made of the short names of its letters', @syllables, -> $c { my $i = $c - 0xAC00;
    my @l = |<G GG N D DD R M B BB S SS>, '', |<J JJ C K T P H>;
    my @v = <A AE YA YAE EO E YEO YE O WA WAE OE YO U WEO WE WI YU EU YI I>;
    my @t = '', |<G GG GS N NJ NH D L LG LM LB LS LT LP LH M B BS S SS NG J C K T P H>;
    my $name = 'HANGUL SYLLABLE ' ~ @l[$i div 588] ~ @v[$i % 588 div 28] ~ @t[$i % 28];
    ('uniname' => same-str($c.uniname, $name), 'uniparse' => same-str(uniparse($name), $c.chr)) };
law 'the name of an ideograph is its code point', ((^60).map({ (0x4E00 + rnd(20000), 'CJK UNIFIED IDEOGRAPH-') }), (^20).map({ (0x3400 + rnd(6000), 'CJK UNIFIED IDEOGRAPH-') }),
        (^20).map({ (0x20000 + rnd(40000), 'CJK UNIFIED IDEOGRAPH-') }), (^20).map({ (0xF900 + rnd(0x16D), 'CJK COMPATIBILITY IDEOGRAPH-') }), (^20).map({ (0x17000 + rnd(6000), 'TANGUT IDEOGRAPH-') })).map({ |$_ }).list,
    -> $c, $prefix { same-str($c.uniname, $prefix ~ hex($c)) && alike(uniparse($prefix ~ hex($c)).ords.List, Uni.new($c).NFC.list.List) };

# Code points without a name have a label that says what they are
my @nonchars = (0xFDD0 .. 0xFDEF, (0 .. 16).map({ |($_ * 0x10000 + 0xFFFE, $_ * 0x10000 + 0xFFFF) })).map({ |$_ }).list;
law 'a noncharacter is labelled so, and nothing next to it is', @nonchars, -> $c {
    same-str($c.uniname, "<noncharacter-{hex($c)}>") && so ($c - 1, $c + 1).grep({ $_ != any(@nonchars) && $_ <= 0x10FFFF }).map({ !.uniname.starts-with('<noncharacter') }).all };
law 'a control, private, surrogate or reserved code point is labelled so', (flat 0 .. 0x1F, 0x7F .. 0x9F, (^30).map({ 0xE000 + rnd(6400) }), (^10).map({ 0xF0000 + rnd(65000) }),
        (^20).map({ 0xD800 + rnd(2048) }), 0x378, 0x379, 0x530, 0x557, 0xE0080, 0x40000), -> $c {
    my $kind = %(Cc => 'control', Co => 'private-use', Cs => 'surrogate', Cn => 'reserved'){$c.uniprop};
    same-str($c.uniname, "<$kind-{hex($c)}>") };
law 'a negative number is no code point',    (1 .. 12).map({ -$_ ** 3 }).list, -> $n { same-str($n.uniname, '<illegal>') && same-str(uniname($n), '<illegal>') };
law 'a type object has no name',             (Int, Str), -> $t { throws-a({ $t.uniname }, X::Multi::NoMatch) && throws-a({ uniname($t) }, X::Multi::NoMatch) };
law 'uniparse of something that is no name fails', ('NO SUCH CHARACTER', 'LATIN SMALL LETTER', 'LATIN SMALL LETTER A, NOPE').list, -> $n { throws-a({ uniparse($n) }, X::Str::InvalidCharName) };

table 'uniname', (|@cps.head(250), |(0 .. 0x20), |(0x7F .. 0xA0), 0x110000, 0x2FFFF, 0xE0001), -> $c { $c.uniname };

done-laws;
