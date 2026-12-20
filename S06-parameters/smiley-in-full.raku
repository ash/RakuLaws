# Laws behind roast/S06-parameters/smiley.t: every smiley of that file, under every pragma, for 42 and for Int
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

sub smiles($smiley, $defined) { $smiley eq ':D' ?? $defined !! $smiley eq ':U' ?? !$defined !! True }
my @cases = ('' , '_', 'D', 'U').map({ $_ ?? ":$_" !! '' }).eager.List;

law 'a parameter Int, with every smiley and without one', @cases, -> $s {
    my &f = EVAL "sub a(Int$s \$a) \{ \$a \}; &a";
    my sub got(Mu $v) { my $r := Any; my $e = exception-of({ $r := f($v) }); $e.defined ?? ($e ~~ X::Parameter::InvalidConcreteness | X::TypeCheck::Binding::Parameter ?? 'refused' !! $e.^name) !! $r === $v }
    ('type object' => alike(got(Int), smiles($s, False) || 'refused'), 'value' => alike(got(42), smiles($s, True) || 'refused')) };
law 'a return type Int, with every smiley and without one', @cases, -> $s {
    my &f = EVAL "sub b(Mu \$v --> Int$s) \{ \$v \}; &b";
    my sub got(Mu $v) { my $r := Any; my $e = exception-of({ $r := f($v) }); $e.defined ?? ($e ~~ X::TypeCheck::Return ?? 'refused' !! $e.^name) !! $r === $v }
    ('type object' => alike(got(Int), smiles($s, False) || 'refused'), 'value' => alike(got(42), smiles($s, True) || 'refused')) };
law 'the exceptions about the pragma say what is wrong', (
    ('use parameters', 'X::Pragma::MustOneOf', (name => 'parameters',)), ('use parameters "bar"', 'X::Pragma::UnknownArg', (name => 'parameters', arg => 'bar')),
    ('use parameters :U, :D', 'X::Pragma::OnlyOne', (name => 'parameters',)), ('use parameters :foo', 'X::InvalidTypeSmiley', (name => 'foo',)),
    ('no parameters', 'X::Pragma::CannotWhat', (what => 'no', name => 'parameters'))), -> $program, $type, @attributes {
    my $e = exception-of({ EVAL "$program; 1" });
    ('type' => same-str($e.defined ?? $e.^name !! 'lives', $type), |@attributes.map(-> $p { $p.key => same-str(~(($e.?"$p.key()"()) // ''), $p.value) })) };

done-laws;
