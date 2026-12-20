# Laws behind roast/S06-parameters/smiley.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my @types    = <Int Str Rat Any Cool>;
sub smiles($smiley, Mu $v) { $smiley eq ':D' ?? $v.defined !! $smiley eq ':U' ?? !$v.defined !! True }
my @triples  = (@types X ('', ':_', ':D', ':U') X (42, 'a', 2.5, Int, Str, Rat)).map({ (.[0], .[1], .[2]) }).eager.List;
my @programs = @triples.grep({ rnd(2) }).eager.List;

# Accepted: what is of the type, and is as defined as the smiley says.
sub fits($type, $smiley, $v) { $v ~~ ::($type) && smiles($smiley, $v) }
law 'a parameter takes a value that fits its type and its smiley', @programs, -> $type, $smiley, $v {
    my &f = EVAL "sub ({$type}{$smiley} \$x) \{ \$x \}";
    my $e = exception-of({ f($v) });
    ('accepted' => !$e.defined === fits($type, $smiley, $v), 'unchanged' => $e.defined || f($v) === $v, 'error' => !$e.defined || $e ~~ X::TypeCheck::Binding::Parameter | X::Parameter::InvalidConcreteness) };
law 'a return type lets a value through by the same rule', @programs, -> $type, $smiley, $v {
    my &f = EVAL "sub (\$x --> {$type}{$smiley}) \{ \$x \}";
    my $e = exception-of({ f($v) });
    ('accepted' => !$e.defined === fits($type, $smiley, $v), 'error' => !$e.defined || $e ~~ X::TypeCheck::Return) };
law 'an unknown smiley is an error in a parameter and in a return type', <foo d u X DU>, -> $s {
    throws-a({ EVAL "sub (Int:$s \$x) \{ \}" }, X::InvalidTypeSmiley) && throws-a({ EVAL "sub (--> Int:$s) \{ \}" }, X::InvalidTypeSmiley) };

# use parameters sets the smiley of the parameters that have none.
law 'use parameters is the smiley of every parameter without one', (<:_ :D :U> X ('42', 'Int')).map(*.List).eager.List, -> $s, $v {
    my $e = exception-of({ EVAL "use parameters $s; sub f(Int \$x) \{ 1 \}; f($v)" });
    !$e.defined === smiles($s, EVAL $v) };
law 'a written smiley is stronger than the pragma', (<:_ :D :U> X <:_ :D :U> X ('42', 'Int')).map(*.List).eager.List, -> $pragma, $s, $v {
    my $e = exception-of({ EVAL "use parameters $pragma; sub f(Int$s \$x) \{ 1 \}; f($v)" });
    !$e.defined === smiles($s, EVAL $v) };
law 'use parameters wants exactly one known smiley', (('', 'X::Pragma::MustOneOf'), ('"bar"', 'X::Pragma::UnknownArg'), (':U, :D', 'X::Pragma::OnlyOne'), (':foo', 'X::InvalidTypeSmiley')), -> $arg, $error {
    my $e = exception-of({ EVAL "use parameters $arg; 1" });
    same-str($e.defined ?? $e.^name !! 'lives', $error) };
law 'a smiley is in the .gist and the name of the type', ((Int:D, '(Int:D)'), (Int:U, '(Int:U)'), (Str:D, '(Str:D)'), (Proc::Async:D, '(Async:D)'), (Proc::Async:U, '(Async:U)')), -> Mu $t, $text {
    same-str($t.gist, $text) && same-str($t.gist, '(' ~ $t.^name.split('::').tail ~ ')') && ?($t.^name ~~ / ':' <[DU]> $/) };

law 'use parameters is the smiley of every return type without one', (<:_ :D :U> X ('42', 'Int')).map(*.List).eager.List, -> $s, $v {
    my $e = exception-of({ EVAL "use parameters $s; sub f(--> Int) \{ $v \}; f()" });
    !$e.defined === smiles($s, EVAL $v) };
law 'no parameters is an error: the pragma cannot be taken back', (('parameters', 'no'), ('variables', 'no')), -> $name, $what {
    my $e = exception-of({ EVAL "$what $name; 1" });
    ($e ~~ X::Pragma::CannotWhat && $e.name eq $name && $e.what eq $what) || Mismatch.new(got => $e.^name, want => 'X::Pragma::CannotWhat') };

law 'use parameters lets through what fits its smiley', ((':_', '42'), (':_', 'Int'), (':D', '42'), (':U', 'Int')), -> $s, $v { !exception-of({ EVAL "use parameters $s; sub f(Int \$x) \{ 1 \}; f($v)" }).defined };

done-laws;
