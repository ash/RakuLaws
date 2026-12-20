# Laws behind roast/S05-mass/named-chars.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

# Characters that stay themselves as a string: no marks, which would join the one before.
my @chars = flat "\t", "\n", "\r", "\x[85]", "\x[2028]", "\x[A0]", ' ', <a Z 0 é ß λ Ж 日 € ½ « → ☃>, "\x[1D11E]",
    (^25).map({ (0x100 + rnd(0x150)).chr }), (^10).map({ (0x400 + rnd(0x80)).chr });
my @others = @chars.map({ $_ eq 'x' ?? 'y' !! 'x' }).eager;

# Every form of one character, positive ones first.
sub forms($c) {
    my $hex = $c.ord.base(16); my $oct = $c.ord.base(8); my $name = $c.uniname;
    ("\\x[$hex]", "\\o[$oct]", $name.contains('<') ?? "\\c[{ $c.ord }]" !! "\\c[$name]", "\\c[{ $c.ord }]")
}
my @patterns = EVAL '[' ~ @chars.map({ '[' ~ forms($_).map({ "rx/ ^ $_ \$ /, rx/ ^ <[$_]> \$ /, rx/ ^ { $_.subst(/ ^ '\\' (.) /, { '\\' ~ $0.uc }) } \$ /, rx/ ^ <-[$_]> \$ /" }).join(', ') ~ ']' }).join(', ') ~ ']';

law '\x[ ], \o[ ] and \c[ ] match the character they name', (^@chars).list, -> $i {
    my $c = @chars[$i];
    <\x \o \c[name] \c[number]>.kv.map(-> $k, $form { |("$form" => so($c ~~ @patterns[$i][4 * $k]), "$form in a class" => so($c ~~ @patterns[$i][4 * $k + 1]),
        "$form, other" => !('x' ~~ @patterns[$i][4 * $k]), "$form in a class, other" => !('x' ~~ @patterns[$i][4 * $k + 1])) }).List };
law '\X[ ], \O[ ], \C[ ] and <-[ ]> match every other one',  (^@chars).list, -> $i {
    my $c = @chars[$i];
    <\X \O \C[name] \C[number]>.kv.map(-> $k, $form { |("$form" => !($c ~~ @patterns[$i][4 * $k + 2]), "$form, other" => so('x' ~~ @patterns[$i][4 * $k + 2]),
        "not in a class $k" => !($c ~~ @patterns[$i][4 * $k + 3]), "not in a class $k, other" => so('x' ~~ @patterns[$i][4 * $k + 3])) }).List };
law 'several in one pair of brackets are one after the other', ((<0>, '€'), |pairs-of(@chars.skip(7).eager, @chars.skip(7).eager, :n(25))).List, -> $a, $b {
    my $r = EVAL "rx/ ^ \\x[{ $a.ord.base(16) },{ $b.ord.base(16) }] \$ /"; my $n = EVAL "rx/ ^ \\c[{ $a.uniname }, { $b.uniname }] \$ /";
    ('\x' => so($a ~ $b ~~ $r), '\c' => so($a ~ $b ~~ $n), 'not turned round' => $a eq $b || !($b ~ $a ~~ $r)) };
law '\t, \n, \f, \r, \e and \0 have the codes they always had', ('\t' => 9, '\n' => 10, '\f' => 12, '\r' => 13, '\e' => 27, '\0' => 0).list, -> $p {
    my $r = EVAL "rx/ ^ { $p.key } \$ /"; my $k = EVAL "rx/ ^ <[{ $p.key }]> \$ /";
    ('alone' => so($p.value.chr ~~ $r), 'in a class' => so($p.value.chr ~~ $k), 'not x' => !('x' ~~ $r)) };


# Control characters have no name of their own in Unicode, but an alias or two.
my %controls = 'LINE FEED' => 0x0A, 'LF' => 0x0A, 'FORM FEED' => 0x0C, 'FF' => 0x0C, 'CARRIAGE RETURN' => 0x0D, 'CR' => 0x0D, 'NEXT LINE' => 0x85, 'NEL' => 0x85;
my @control-pairs = (%controls.keys.sort X %controls.keys.sort).grep({ %controls{.[0]} != %controls{.[1]} && !(%controls{.[0]} == 0x0D && %controls{.[1]} == 0x0A) }).map(*.List).eager;
my %control-rx = %controls.keys.sort Z=> (EVAL '[' ~ %controls.keys.sort.map({ "[rx/ \\c[$_] /, rx/ ^ abc \\c[$_] def \$ /, rx/ ^ \\C[$_] /, rx/ ^ <[\\C[$_]]> /, rx/ ^ <[\\c[$_]]> /, rx/ ^ <-[\\c[$_]]> /, \"\\c[$_]\"]" }).join(', ') ~ ']').list;
law 'a control character has its name and its short name', %controls.keys.sort.eager, -> $name { my $c = %controls{$name}.chr; my @rx = %control-rx{$name}.list; my @others = %controls.values.unique.map(*.chr).grep(* ne $c);
    ('in a string' => same-str(@rx[6], $c), '\c[ ]' => so("abc{$c}def" ~~ @rx[0]) && so("abc{$c}def" ~~ @rx[1]) && !("abc{@others[0]}def" ~~ @rx[0]), '\C[ ]' => !($c ~~ @rx[2]) && so(@others.map({ so $_ ~~ @rx[2] }).all),
     '<[\C[ ]]>' => !($c ~~ @rx[3]) && so(@others.map({ so $_ ~~ @rx[3] }).all), '<[\c[ ]]>' => so($c ~~ @rx[4]) && !so(@others.map({ so $_ ~~ @rx[4] }).any), '<-[\c[ ]]>' => !($c ~~ @rx[5]) && so(@others.map({ so $_ ~~ @rx[5] }).all),
     '\x[ ] and \o[ ]' => so("abc{@rx[6]}def" ~~ ($c eq "\x[A]" ?? / ^ abc \x[A] def $ / !! $c eq "\x[C]" ?? / ^ abc \x[C] def $ / !! $c eq "\x[D]" ?? / ^ abc \x[D] def $ / !! / ^ abc \x[85] def $ /))
         && so("abc{@rx[6]}def" ~~ ($c eq "\x[A]" ?? / \o[12] / !! $c eq "\x[C]" ?? / \o[14] / !! $c eq "\x[D]" ?? / \o[15] / !! / \o[205] /))) };
my @pair-rx = (EVAL '[' ~ @control-pairs.map(-> ($a, $b) { "[rx/ \\c[$a, $b] /, rx/ \\c[$a,$b] /, rx/ <[\\c[$a, $b]]> /, rx/ ^ <-[\\c[$a,$b]]> /, \"\\c[$a,$b]\"]" }).join(', ') ~ ']').list;
# (Whether a class of two counts each of them alone or the two in turn is not said, so nothing is asked of one alone.)
law 'two names in one pair of brackets are two characters, and a class of them does not match what it leaves out', (^@control-pairs).map({ ($_, |@control-pairs[$_]) }).eager, -> $n, $a, $b { my ($x, $y) = %controls{$a, $b}.map(*.chr); my @rx = @pair-rx[$n].list; my $other = %controls.values.map(*.chr).first({ $_ ne $x && $_ ne $y });
    ('in a string' => same-str(@rx[4], $x ~ $y), 'one after the other' => so(('abc' ~ $x ~ $y ~ 'def') ~~ @rx[0]) && so(('abc' ~ $x ~ $y ~ 'def') ~~ @rx[1]), 'not turned round' => !(('abc' ~ $y ~ $x ~ 'def') ~~ @rx[0]),
     'in a class' => so($x ~ $y ~~ @rx[2]) && !($other ~~ @rx[2]), 'not in a class' => !($x ~ $y ~~ @rx[3]) && so($other ~ $other ~~ @rx[3])) };
law 'a ligature and a control character in one pair of brackets', (0x85, 0x0A), -> $code { my $s = "\x[FD55]" ~ $code.chr; my $r = $code == 0x85 ?? / ^ \c[ARABIC LIGATURE TEH WITH MEEM WITH JEEM INITIAL FORM,NEL] $ / !! / ^ \c[ARABIC LIGATURE TEH WITH MEEM WITH JEEM INITIAL FORM,LF] $ /;
    my $k = $code == 0x85 ?? / ^ <[\c[ARABIC LIGATURE TEH WITH MEEM WITH JEEM INITIAL FORM,NEL]]>+ $ / !! / ^ <[\c[ARABIC LIGATURE TEH WITH MEEM WITH JEEM INITIAL FORM,LF]]>+ $ /; ('both' => so($s ~~ $r), 'class' => so($s ~~ $k), 'not the first alone' => !($s.substr(0, 1) ~~ $r)) };
law 'a hyphen in a name tells two characters apart', (('TIBETAN LETTER A', 0x0F68, 'TIBETAN LETTER -A', 0x0F60), ('TIBETAN SUBJOINED LETTER A', 0x0FB8, 'TIBETAN SUBJOINED LETTER -A', 0x0FB0), ('HANGUL JUNGSEONG OE', 0x116C, 'HANGUL JUNGSEONG O-E', 0x1180)), -> $a, $m, $b, $n {
    my ($p, $q, $x, $y) = EVAL("[rx/ \\c[$a] /, rx/ \\c[$b] /, \"\\c[$a]\", \"\\c[$b]\"]").list;
    ('codes' => alike(($x.ord, $y.ord), ($m, $n)), 'the first' => so($m.chr ~~ $p) && !($n.chr ~~ $p) && !($y ~~ $p), 'the second' => so($n.chr ~~ $q) && !($m.chr ~~ $q) && !($x ~~ $q)) };

done-laws;
