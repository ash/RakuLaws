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
law 'several in one pair of brackets are one after the other', pairs-of(@chars.skip(7).eager, @chars.skip(7).eager, :n(25)), -> $a, $b {
    my $r = EVAL "rx/ ^ \\x[{ $a.ord.base(16) },{ $b.ord.base(16) }] \$ /"; my $n = EVAL "rx/ ^ \\c[{ $a.uniname }, { $b.uniname }] \$ /";
    ('\x' => so($a ~ $b ~~ $r), '\c' => so($a ~ $b ~~ $n), 'not turned round' => $a eq $b || !($b ~ $a ~~ $r)) };
law '\t, \n, \f, \r, \e and \0 have the codes they always had', ('\t' => 9, '\n' => 10, '\f' => 12, '\r' => 13, '\e' => 27, '\0' => 0).list, -> $p {
    my $r = EVAL "rx/ ^ { $p.key } \$ /"; my $k = EVAL "rx/ ^ <[{ $p.key }]> \$ /";
    ('alone' => so($p.value.chr ~~ $r), 'in a class' => so($p.value.chr ~~ $k), 'not x' => !('x' ~~ $r)) };

done-laws;
