# Laws behind roast/S15-nfg/GraphemeBreakTest-0.t to GraphemeBreakTest-4.t, emoji-test.t, cgj.t, grapheme-break.t,
# long-uni.t, many-combiners.t and many-threads.t
#
# The first six are generated from GraphemeBreakTest.txt and emoji-test.txt. Here the rules those
# files exercise (UAX #29, GB3 to GB13) are written down once and compared with what .comb gives.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# One or more code points of every Grapheme_Cluster_Break value.
my %of =
    Plain     => [flat 0x41 .. 0x5A, 0x61 .. 0x7A, 0x391 .. 0x3A1, 0x4E00 .. 0x4E10, 0x20, 0x30, 0x5D0, 0xE01],
    CR        => [0x0D], LF => [0x0A], Control => [0x00, 0x01, 0x85, 0x200B, 0x2028, 0xAD],
    Extend    => [flat 0x300 .. 0x30F, 0x323, 0x34F, 0x5B0, 0x64B, 0x20D0, 0x200C, 0xFE0E, 0xFE0F, 0x3099],
    ZWJ       => [0x200D], Spacing => [0x903, 0x93E, 0xBBF, 0xE33, 0x1D166], Prepend => [0x600, 0x605, 0x6DD, 0x70F, 0x110BD],
    L         => [flat 0x1100 .. 0x1112], V => [flat 0x1161 .. 0x1175], T => [flat 0x11A8 .. 0x11C2],
    LV        => [0xAC00, 0xAC1C, 0xD788], LVT => [0xAC01, 0xAC1D, 0xD7A3],
    Regional  => [flat 0x1F1E6 .. 0x1F1FF], Pictograph => [0x1F600, 0x1F468, 0x1F469, 0x2764, 0x1F525, 0x2194, 0xA9],
    Modifier  => [flat 0x1F3FB .. 0x1F3FF], Consonant => [0x915, 0x924, 0x937, 0x995], Linker => [0x94D, 0x9CD];
my @classes = %of.keys.sort.list;
sub of-class($k) { one-of(%of{$k}) }

my @pairs   = (@classes X @classes).map(-> ($a, $b) { [of-class($a), of-class($b)].item }).list;
my @bridged = (@classes X @classes).map(-> ($a, $b) { [of-class($a), 0x308, of-class($b)].item }).list;
my @seqs    = (^400).map({ [ (^(1 + rnd(8))).map({ of-class(one-of(@classes)) }) ].item }).list;
# Sequences weighted towards the long rules: emoji joined by ZWJ, flags, and conjuncts.
my @long    = (^300).map({ my @k := one-of((<Pictograph Extend ZWJ Pictograph Modifier>, <Regional Regional Regional Extend ZWJ>,
                  <Consonant Linker Consonant Extend ZWJ>, <L V T LV LVT>, <Prepend Plain Extend Spacing CR LF>));
              [ (^(2 + rnd(9))).map({ of-class(one-of(@k)) }) ].item }).list;
my @all = (|@pairs, |@bridged, |@seqs, |@long);

# The rules of UAX #29, table 1a: is there a boundary before code point $i of @c?
my %gcb; my %pict; my %incb;
sub gcb($c)  { %gcb{$c}  //= $c.uniprop('Grapheme_Cluster_Break') }
sub pict($c) { %pict{$c} //= $c.uniprop('Extended_Pictographic') }
sub incb($c) { %incb{$c} //= $c.uniprop('Indic_Conjunct_Break') }
sub boundary(@c, $i) {
    my ($p, $n) = gcb(@c[$i - 1]), gcb(@c[$i]);
    return False if $p eq 'CR' && $n eq 'LF';                                                   # GB3
    return True  if $p eq 'CR' | 'LF' | 'Control' || $n eq 'CR' | 'LF' | 'Control';             # GB4, GB5
    return False if $p eq 'L' && $n eq 'L' | 'V' | 'LV' | 'LVT';                                # GB6
    return False if $p eq 'LV' | 'V' && $n eq 'V' | 'T' || $p eq 'LVT' | 'T' && $n eq 'T';      # GB7, GB8
    return False if $n eq 'Extend' | 'ZWJ' | 'SpacingMark' || $p eq 'Prepend';                  # GB9, GB9a, GB9b
    if incb(@c[$i]) eq 'Consonant' {                                                            # GB9c
        my $j = $i - 1; my $linked = False;
        while $j >= 0 && incb(@c[$j]) eq 'Extend' | 'Linker' { $linked = True if incb(@c[$j]) eq 'Linker'; $j-- }
        return False if $linked && $j >= 0 && incb(@c[$j]) eq 'Consonant';
    }
    if $p eq 'ZWJ' && pict(@c[$i]) {                                                            # GB11
        my $j = $i - 2;
        $j-- while $j >= 0 && gcb(@c[$j]) eq 'Extend';
        return False if $j >= 0 && pict(@c[$j]);
    }
    if $p eq 'Regional_Indicator' && $n eq 'Regional_Indicator' {                               # GB12, GB13
        my $j = $i - 1; my $run = 0;
        while $j >= 0 && gcb(@c[$j]) eq 'Regional_Indicator' { $run++; $j-- }
        return False if $run % 2;
    }
    True                                                                                        # GB999
}
sub clusters(@c) { my @out; for ^@c -> $i { if $i == 0 || boundary(@c, $i) { @out.push: [@c[$i]] } else { @out[*-1].push: @c[$i] } }; @out }
sub text(@c) { Uni.new(|@c).Str }
sub as-rule(@c) { my @n = Uni.new(|@c).NFC.list; my @want = clusters(@n).map(*.List); alike(text(@c).comb.map(*.NFC.list.List).List, @want.List) }

law 'every pair of classes breaks, or does not, as UAX #29 says', @pairs,   -> @c { as-rule(@c) };
law 'and with a combining mark between the two', @bridged, -> @c { as-rule(@c) };
law 'longer sequences break as UAX #29 says', ([0x94D, 0x924].item, |@seqs).List, -> @c { as-rule(@c) };
law 'emoji, flags, conjuncts, Hangul and prepended marks break as UAX #29 says', @long, -> @c { as-rule(@c) };

# Consequences, with nothing taken from the rules above
law 'chars is how many characters comb gives, and each of them is one character', @all, -> @c { my $s = text(@c);
    ('chars' => equal($s.chars, $s.comb.elems), 'ones' => so $s.comb.map(*.chars == 1).all, 'join' => same-str($s.comb.join, $s)) };
law 'there are no more characters than code points', @all, -> @c { my $s = text(@c); $s.chars <= $s.codes <= $s.NFD.elems };
law 'no character is lost: the codes of the characters are the codes of the string', @all, -> @c { my $s = text(@c);
    alike($s.comb.map({ |.ords }).List, $s.ords.List) };
law 'substr at i is the i-th character',     @seqs.head(150), -> @c { my $s = text(@c); my @g = $s.comb;
    so (^@g).map({ $s.substr($_, 1) eq @g[$_] }).all };
law 'a letter with any number of marks is one character', pairs-of(%of<Plain>, (0 .. 40)), -> $b, $n {
    equal(text([$b, |(0x300 + $_ % 16 for ^$n)]).chars, 1) };
law 'the combining grapheme joiner breaks nothing', (^200).map({ [0x6F, |(^rnd(5)).map({ one-of((0x307, 0x323, 0x34F)) })].item }).list, -> @c { equal(text(@c).chars, 1) };
law 'CR LF is one character, LF CR is two, and doubling it doubles it', (1 .. 12).list, -> $n {
    ('CRLF' => equal(("\x[0D]\x[0A]" x $n).chars, $n), 'LFCR' => equal("\x[0A]\x[0D]".chars, 2), 'uni' => equal(text([|((0x0D, 0x0A) xx $n).flat]).chars, $n)) };
law 'a control character takes no marks',    pairs-of(%of<Control>, %of<Extend>), -> $c, $m { equal(text([$c, $m]).chars, 2) };

# Emoji sequences by their grammar (UTS #51)
my @emoji = 0x1F468, 0x1F469, 0x1F466, 0x1F467, 0x1F600, 0x1F9D1, 0x2764, 0x1F525, 0x1F33E, 0x1F4BB, 0x2640, 0x2642;
sub person { (one-of(@emoji), |(rnd(3) == 0 ?? (0xFE0F,) !! rnd(3) == 0 ?? (one-of(%of<Modifier>),) !! ())) }
sub joined { my @c = person; @c.append: 0x200D, |person() for ^rnd(5); @c.List }
sub flag   { (one-of(%of<Regional>), one-of(%of<Regional>)) }
sub keycap { (one-of((0x23, 0x2A, |(0x30 .. 0x39))), |(0xFE0F xx rnd(2)), 0x20E3) }
sub tagged { (0x1F3F4, |(^(1 + rnd(6))).map({ 0xE0061 + rnd(26) }).eager, 0xE007F) }
my @one = (|(^150).map({ joined.item }).eager, |(^40).map({ flag.item }).eager, |(^40).map({ keycap.item }).eager, |(^30).map({ tagged.item }).eager).list;
law 'an emoji sequence is one character: joined by ZWJ, a flag, a keycap or with tags', @one, -> @c { equal(text(@c).chars, 1) };
law 'n emoji sequences in a row are n characters', (^200).map({ [ (^(1 + rnd(6))).map({ one-of(@one).item }) ].item }).list, -> @l {
    ('chars' => equal(text(@l.map({ |$_ })).chars, +@l), 'joined' => equal(@l.map({ text($_) }).join.chars, +@l)) };
law 'n regional indicators are the half of n, rounded up, in characters', (0 .. 25).list, -> $n {
    equal(text([0x1F1E6 + $_ for ^$n]).chars, ($n + 1) div 2) };
law 'n letters of Hangul as L V T are n characters, and the syllables they compose to', (^150).map({ [ (^(1 + rnd(6))).map({ (rnd(19), rnd(21), rnd(28)) }) ].item }).list, -> @l {
    my $s = text(@l.map(-> ($l, $v, $t) { |(0x1100 + $l, 0x1161 + $v, |(0x11A7 + $t if $t)) }));
    ('chars' => equal($s.chars, +@l), 'codes' => alike($s.ords.List, @l.map(-> ($l, $v, $t) { 0xAC00 + ($l * 21 + $v) * 28 + $t }).List)) };

# long-uni.t and many-threads.t
law 'a long Uni has the characters of its parts', pairs-of(@seqs.grep({ gcb(@$_[0]) eq 'Other' && !pict(@$_[0]) && incb(@$_[0]) eq 'None' && gcb(@$_[*-1]) ne 'Prepend' }).list, (10, 100, 500), :n(40)), -> @c, $n {
    equal(text((@c xx $n).map({ |$_ })).chars, text(@c).chars * $n) };
law 'strings made on several threads are the strings made on one', (^6).map({ [ (^20).map({ one-of(@all).item }) ].item }).list, -> @l {
    my @p = (^4).map({ start { @l.map({ text($_) }).join('|') } });
    await Promise.anyof(Promise.allof(@p), Promise.in(10));
    my $want = @l.map({ text($_) }).join('|');
    so @p.map({ .status === Kept && .result eq $want }).all };

table 'chars',     @all.head(400), -> @c { text(@c).chars };
table 'graphemes', @long, -> @c { text(@c).comb.map(*.ords.List.raku).join(' ') };

# ---- long strings ----
my @composing = (^40).map({ [ one-of((0x44, 0x64, 0x41, 0x6F, 0x53, 0x75)), |(^(1 + rnd(3))).map({ one-of((0x307, 0x323, 0x301, 0x302, 0x308, 0x327)) }).eager ] }).map(*.item).List;
law 'n times a letter with its marks is n characters, and in NFC n times what one of them is', (|((10, 100, 1000, 10000).map({ ([0x44, 0x307, 0x323], $_) })), |pairs-of(@composing, (1, 2, 10, 100, 1000, 4000).List, :n(40))).List, -> @c, $n { my $s = Uni.new(|(@c.list xx $n).flat).Str; my @one = Uni.new(|@c).NFC.list; my $nfc = $s.NFC;
    ('chars' => equal($s.chars, $n), 'codes' => equal($nfc.codes, $n * @one), 'first' => $nfc[^@one].List eqv @one.List, 'last' => $nfc[* - @one .. *].List eqv @one.List, 'all' => $nfc.list.rotor(+@one).map(*.join(' ')).unique.List eqv (@one.join(' '),)) };

# ---- character classes ----
# A letter with a mark that composes and one that does not: two code points in NFC, the first of them a letter by itself.
my @half = (<D d L l T t N n>.list X (0x323, 0x331) X (0x30D, 0x310, 0x35C)).map(-> ($l, $m, $o) { [$l.ord, $m, $o] }).grep({ my @n = Uni.new(|$_).NFC.list; @n == 2 && @n[0] != .[0] }).map(*.item).List;
law 'a character class with the first NFC code point of a marked letter does not match the letter, alone, in a range or with :i', @half, -> @c { my $x = text(@c); my $f = Uni.new(|@c).NFC.list[0]; my ($h, $g, $b) = ($f, $f + 1, @c[0]).map(*.base(16)); my $alone = $f.chr;
    ('class' => !EVAL("\$x ~~ /<[\\x$h\\x$g]>/"), 'range' => !EVAL("\$x ~~ /<[\\x$h..\\x$g]>/"), ':i' => !EVAL("\$x ~~ /:i <[\\x$h..\\x$g]>/"), 'letter' => !EVAL("\$x ~~ /<[\\x$b]>/"), 'by itself it does' => EVAL("\$alone ~~ /^<[\\x$h\\x$g]>\$/ && \$alone ~~ /^<[\\x$h..\\x$g]>\$/ && \$alone ~~ /^:i <[\\x$h..\\x$g]>\$/").so) };

done-laws;
