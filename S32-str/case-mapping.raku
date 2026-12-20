# Laws behind roast/S32-str/uc.t, lc.t, tc.t, tclc.t, fc.t, capitalize.t, samecase.t, samemark.t, flip.t, comb.t and words.t:
# the case mappings against tables of Unicode, the final sigma, marks in canonical order, and the routines called on $_ and by .=
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @s = strings(:n(80));
my @w = words-domain(:n(80));

# Letters whose two cases are a fixed distance apart, so that the answer is known from the code point alone:
# Latin-1, Latin Extended-A, Greek, Cyrillic, Armenian, and Deseret outside the BMP. Each is (upper, lower).
my @letters = (|(0x41 .. 0x5A).map({ ($_, $_ + 32) }), |(0xC0 .. 0xDE).grep(* != 0xD7).map({ ($_, $_ + 32) }), |(0x100, 0x102 ... 0x12E).map({ ($_, $_ + 1) }),
    |(0x139, 0x13B ... 0x147).map({ ($_, $_ + 1) }), |(0x14A, 0x14C ... 0x176).map({ ($_, $_ + 1) }), |(0x391 .. 0x3A9).grep({ $_ != 0x3A2 && $_ != 0x3A3 }).map({ ($_, $_ + 32) }),
    |(0x410 .. 0x42F).map({ ($_, $_ + 32) }), |(0x400 .. 0x40F).map({ ($_, $_ + 80) }), |(0x531 .. 0x556).map({ ($_, $_ + 48) }), |(0x10400 .. 0x10427).map({ ($_, $_ + 40) })).List;
# Words of them: the same letters in upper and in lower case.
my @cased = (|@letters.map({ ([.[0]], [.[1]]) }), |(^150).map({ my @l = (^(1 + rnd(9))).map({ one-of(@letters) }); ([@l.map(*[0])], [@l.map(*[1])]) })).List;
my @known = ('ÅÄÖ' => 'åäö', 'ÄÖÜ' => 'äöü', 'ÓÒÚÙ' => 'óòúù', 'ÁÉÍÖÜÓŰŐÚ' => 'áéíöüóűőú', 'ÜÜÜÜ' => 'üüüü', 'ÓÓÓÓ' => 'óóóó', 'ÝØÛ SMĚŁŁ' => 'ýøû směłł', 'ÅNGSTROM' => 'ångstrom',
    'HELLO WORLD' => 'hello world', 'ABCD' => 'abcd', "\x[10426] TEST" => "\x[1044E] test", "\x[10426]\x[10427]" => "\x[1044E]\x[1044F]").List;
my @both = (|@cased.map(-> ($u, $l) { (chrs(|$u), chrs(|$l)) }), |@known.map({ (.key, .value) })).List;

law 'letters a fixed distance apart: uc, lc and fc of a word, by method and sub', @both, -> $U, $l {
    ('uc' => same-str($l.uc, $U), 'lc' => same-str($U.lc, $l), 'fc' => same-str($U.fc, $l) && same-str($l.fc, $l), 'still' => same-str($U.uc, $U) && same-str($l.lc, $l),
     'subs' => same-str(uc($l), $U) && same-str(lc($U), $l)) };
law 'tc takes the first letter only, tclc the first up and the rest down', @both, -> $U, $l { my $first = $U.substr(0, 1);
    ('tc of lower' => same-str($l.tc, $first ~ $l.substr(1)), 'tc of upper' => same-str($U.tc, $U), 'tclc of upper' => same-str($U.tclc, $first ~ $l.substr(1)), 'tclc of lower' => same-str($l.tclc, $first ~ $l.substr(1)),
     'again' => same-str(($first ~ $l.substr(1)).tclc, $first ~ $l.substr(1)), 'subs' => same-str(tc($l), $first ~ $l.substr(1)) && same-str(tclc($U), $first ~ $l.substr(1)),
     'mixed' => same-str(($l ~ $U).tc, $first ~ $l.substr(1) ~ $U) && same-str(($l ~ $U).tclc, $first ~ $l.substr(1) ~ $l)) };

# From SpecialCasing.txt and CaseFolding.txt: one character, and its uc, tc, lc and fc in code points.
my @special = (0xDF, (0x53, 0x53), (0x53, 0x73), (0xDF,), (0x73, 0x73)), (0x149, (0x2BC, 0x4E), (0x2BC, 0x4E), (0x149,), (0x2BC, 0x6E)),
    (0xFB00, (0x46, 0x46), (0x46, 0x66), (0xFB00,), (0x66, 0x66)), (0xFB01, (0x46, 0x49), (0x46, 0x69), (0xFB01,), (0x66, 0x69)), (0xFB02, (0x46, 0x4C), (0x46, 0x6C), (0xFB02,), (0x66, 0x6C)),
    (0xFB03, (0x46, 0x46, 0x49), (0x46, 0x66, 0x69), (0xFB03,), (0x66, 0x66, 0x69)), (0xFB04, (0x46, 0x46, 0x4C), (0x46, 0x66, 0x6C), (0xFB04,), (0x66, 0x66, 0x6C)),
    (0xFB06, (0x53, 0x54), (0x53, 0x74), (0xFB06,), (0x73, 0x74)), (0x587, (0x535, 0x552), (0x535, 0x582), (0x587,), (0x565, 0x582)),
    (0x1F0, (0x4A, 0x30C), (0x4A, 0x30C), (0x1F0,), (0x6A, 0x30C)), (0x390, (0x399, 0x308, 0x301), (0x399, 0x308, 0x301), (0x390,), (0x3B9, 0x308, 0x301)),
    (0x3B0, (0x3A5, 0x308, 0x301), (0x3A5, 0x308, 0x301), (0x3B0,), (0x3C5, 0x308, 0x301)), (0x1F88, (0x1F08, 0x399), (0x1F88,), (0x1F80,), (0x1F00, 0x3B9)),
    (0x1FB3, (0x391, 0x399), (0x1FBC,), (0x1FB3,), (0x3B1, 0x3B9)), (0x1FF7, (0x3A9, 0x342, 0x399), (0x3A9, 0x342, 0x345), (0x1FF7,), (0x3C9, 0x342, 0x3B9)),
    (0x1C9, (0x1C7,), (0x1C8,), (0x1C9,), (0x1C9,)), (0x1C8, (0x1C7,), (0x1C8,), (0x1C9,), (0x1C9,)), (0x1C7, (0x1C7,), (0x1C8,), (0x1C9,), (0x1C9,)), (0x1F3, (0x1F1,), (0x1F2,), (0x1F3,), (0x1F3,)),
    (0x17F, (0x53,), (0x53,), (0x17F,), (0x73,)), (0xFF, (0x178,), (0x178,), (0xFF,), (0xFF,)), (0xB5, (0x39C,), (0x39C,), (0xB5,), (0x3BC,));
law 'characters with a mapping of their own: ß, ŉ, the ligatures, ǆ, Greek with marks or iota', @special, -> $c, @uc, @tc, @lc, @fc { my $x = $c.chr; my ($u, $t, $l, $f) = (@uc, @tc, @lc, @fc).map({ chrs(|$_) });
    ('uc' => same-str($x.uc, $u) && same-str(uc("a{$x}b"), "A{$u}B"), 'tc' => same-str($x.tc, $t) && same-str(tc("{$x}b"), "{$t}b"), 'tclc' => same-str("{$x}B".tclc, "{$t}b") && same-str(tclc($x ~ $x), $t ~ $l),
     'lc' => same-str($x.lc, $l) && same-str("A{$x}B".lc, "a{$l}b"), 'fc' => same-str($x.fc, $f) && same-str("A{$x}b!".fc, "a{$f}b!"), 'rest' => same-str(($x ~ $x).tc, $t ~ $x)) };
law 'the number of characters after a mapping is that of the mapped text: marks that do not compose stay one character', @special, -> $c, @uc, @tc, @lc, @fc { my $x = $c.chr; my &clusters = { .grep({ !(0x300 <= $_ <= 0x345) }).elems };
    ('uc' => equal($x.uc.chars, clusters(@uc)), 'tc' => equal($x.tc.chars, clusters(@tc)), 'fc' => equal($x.fc.chars, clusters(@fc)), 'inside' => equal("B{$x}R".fc.chars, 2 + clusters(@fc))) };
law 'a letter behind a Prepend character changes case as it does alone', (|(("\x600", 'a'),), |pairs-of((0x600 .. 0x605, 0x6DD, 0x70F, 0x110BD).flat.map(*.chr).List, ('a' .. 'z'), :n(100))).List, -> $p, $c { my $C = ($c.ord - 32).chr;
    ('uc' => same-str(($p ~ $c).uc, $p ~ $C), 'lc' => same-str(($p ~ $C).lc, $p ~ $c), 'fc' => same-str(($p ~ $C).fc, $p ~ $c), 'one' => equal(($p ~ $c).chars, 1)) };

# A capital sigma is ς at the end of a word of more than one letter, and σ anywhere else.
my %greek = 'Σ' => 'σ', 'Α' => 'α', 'Λ' => 'λ', 'Ο' => 'ο', 'T' => 't', 'Ж' => 'ж';
my @capitals = ('Σ', 'Σ', 'Σ', 'Α', 'Λ', 'Ο', 'T', 'Ж').List;
my @texts = (|(['ΣΣΣ'], ['Σ'], ['ΣΣ'], ['ΑΣ'], ['ΣΑ'], ['T', 'Σ', 'ΑΣ']).map({ $_, '' }), |(['ΣΣΣ'], ['Σ'], ['T', 'Σ']).map({ $_, '.' }), |(['ΣΣΣ'],).map({ $_, ' ' }),
    |(^150).map({ [(^(1 + rnd(4))).map({ (^(1 + rnd(5))).map({ one-of(@capitals) }).join })], one-of(('', '.', ' ', '!', ' 1')) })).List;
law 'lc of a capital sigma: the final form at the end of a word, unless it is the whole word', @texts, -> @words, $end {
    my $want = @words.map(-> $w { my @l = $w.comb.map({ %greek{$_} }); @l[*-1] = 'ς' if $w.chars > 1 && $w.ends-with('Σ'); @l.join }).join(' ') ~ $end; same-str((@words.join(' ') ~ $end).lc, $want) && same-str(lc(@words.join(' ') ~ $end), $want) };

# samecase and samemark
law 'samecase and samemark leave their invocant alone, and .= changes it', pairs-of(@w, ('X', 'ä', 'xX', 'é̂', 'XXXXXXXXXXXXXXXXXXXX')), -> $x, $p { my $y = $x; my $before = $x.ords.List; my $c = $y.samecase($p); my $m = $y.samemark($p);
    my $still = $y.ords.List; my $z = $x; $z .= samecase($p); my $v = $x; $v .= samemark($p);
    ('alone' => alike($still, $before), '.= samecase' => same-str($z, $c), '.= samemark' => same-str($v, $m)) };
my @marks = ((), (0x301,), (0x306,), (0x302,), (0x308,), (0x323,), (0x326,), (0x20DD,), (0x20E5,), (0x301, 0x323), (0x308, 0x20DD)).List;
sub marked(@l) { @l.map({ chrs(.[0].ord, |.[1]) }).join }
my @zoo = (^250).map({ [(^(1 + rnd(5))).map({ (one-of(<z o t e x>), one-of(@marks)) })], [(^(1 + rnd(5))).map({ (one-of(<o a u>), one-of(@marks)) })] }).List;
law 'samemark gives each character the marks of the pattern in place of its own, the last one going on', @zoo, -> @x, @p {
    same-str(marked(@x).samemark(marked(@p)), marked((^@x).map({ (@x[$_][0], @p[$_ min @p.end][1]) }).List)) };

# Marks of different classes come out in canonical order: below before above.
law 'string routines give their text with marks in canonical order', pairs-of(<a q x m>, ((0x307, 0x323), (0x323, 0x307), (0x301, 0x327), (0x302, 0x331, 0x327), (0x308, 0x323))), -> $c, @m {
    my %class = 0x307 => 230, 0x301 => 230, 0x302 => 230, 0x308 => 230, 0x323 => 220, 0x331 => 220, 0x327 => 202; my @sorted = @m.sort({ %class{$_} }); my $x = chrs($c.ord, |@m);
    my &inside = { .NFD.list.List }; my $want = ($c.ord, |@sorted).List;
    ('wordcase' => alike(inside("$x bc".wordcase.substr(0, 1)), ($c.ord - 32, |@sorted).List), 'comb' => alike(inside("{$x}b".comb[0]), $want) && equal("{$x}b".comb.elems, 2), 'words' => alike(inside("$x bc d".words[0]), $want),
     'substr' => alike(inside("b$x".substr(1)), $want), 'split' => alike(inside("$x,b".split(',')[0]), $want)) };

# The routine is written without an invocant, or before an =.
my @plain = (wordcase => ({ .wordcase }, -> $v is copy { $v .= wordcase; $v }), uc => ({ .uc }, -> $v is copy { $v .= uc; $v }), lc => ({ .lc }, -> $v is copy { $v .= lc; $v }), tc => ({ .tc }, -> $v is copy { $v .= tc; $v }),
    tclc => ({ .tclc }, -> $v is copy { $v .= tclc; $v }), fc => ({ .fc }, -> $v is copy { $v .= fc; $v }), flip => ({ .flip }, -> $v is copy { $v .= flip; $v }), trim => ({ .trim }, -> $v is copy { $v .= trim; $v }),
    trim-leading => ({ .trim-leading }, -> $v is copy { $v .= trim-leading; $v }), trim-trailing => ({ .trim-trailing }, -> $v is copy { $v .= trim-trailing; $v }), chop => ({ .chop }, -> $v is copy { $v .= chop; $v }),
    chomp => ({ .chomp }, -> $v is copy { $v .= chomp; $v }), chars => ({ .chars }, -> $v is copy { $v .= chars; $v })).List;
law 'a routine called on nothing is called on $_, and .= puts its answer in the variable', (|(|@plain.map({ |(($_, 'puGS Is cOOl!'), ($_, 'Hello World'), ($_, 'Hello World !'), ($_, 'hello world'), ($_, 'abc')) })), |pairs-of(@plain, (|@s, 'puGS Is cOOl!', 'Hello World', 'Hello World !'))).List, -> $p, $x { my $name = $p.key; my $want = $x."$name"(); my $topic; { $_ = $x; $topic = $p.value[0].($_) };
    ('topic' => same($topic, $want), 'given' => same((given $x { when * { $p.value[0].($_) } }), $want), '.=' => same($p.value[1].($x), $want)) };

done-laws;
