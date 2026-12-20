# Laws behind roast/S06-other/anon-hashes-vs-blocks.t, introspection.t, misc.t and roast/S06-parameters/smiley.t:
# the cases of those files with their answers
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# ---- blocks and hashes ----

law 'braces with two placeholders, or one as the key, are a block', ('$^a => $^b', '$^a => "b"', 'a => $^x', 'b => 3, a => $^x, 4 => 5'), -> $text {
    same-str((EVAL 'my $r = { ' ~ $text ~ ' }; $r').^name, 'Block') };
law 'a block after the word map, with a state variable or the topic, is called for every element', (<a b>, <x y z>, (7,)), -> @l {
    my @foo = @l;
    my %hash = map { (state $counter)++ => $_ }, @foo;
    ('state' => alike((^@l).map({ %hash{$_} }).List, @l.List) && equal(%hash.elems, @l.elems),
     'topic' => alike((map { $_ => $_ * $_ }, 1..3).hash, { 1 => 1, 2 => 4, 3 => 9 }.hash)) };
law 'a hash of subs: the key is worked out, the sub is called', <A B>, -> $name {
    my sub fa() { 'FA' }
    my sub fb() { 'FB' }
    my %fs = a => &fa, b => &fb;
    my $fname = lc($name);
    same-str(%fs{ $fname }(), "F$name") && same-str(%fs{ lc($name) }(), "F$name") };

# ---- candidates ----

only sub only-sub($a, $b) { "only $a $b" }
law 'an only sub, its candidates and its signature', ((1, 2), ('x', 'y'), (0, Any)), -> $a, $b {
    my $c = \($a, $b);
    quietly ('candidates' => equal(+&only-sub.candidates, 1) && same-str(&only-sub.candidates[0].($a, $b), "only $a $b"),
     'cando' => equal(&only-sub.cando($c).elems, 1) && same-str(&only-sub.cando($c).[0].($a, $b), "only $a $b"), 'signature' => ?($c ~~ &only-sub.signature), 'another' => !(\($a) ~~ &only-sub.signature)) };
my multi sub multi-sub(1, 2) { 'm1' }
my multi sub multi-sub(1) { 'm2' }
my multi sub multi-sub() { 'm3' }
law 'candidates with literals, found by cando', ((\(1, 2), 'm1'), (\(1), 'm2'), (\(), 'm3')), -> $c, $want { same-str(&multi-sub.cando($c).[0].(|$c), $want) && equal(&multi-sub.candidates.elems, 3) };
law 'cando of a WhateverCode and of a pointy block', ((\(), 0), (\(666), 1), (\(666, 42), 0)), -> $c, $n {
    my &star = * == 42;
    ('WhateverCode' => equal(&star.cando($c).elems, $n), 'in place' => equal(&(* == 42).cando($c).elems, $n), 'pointy' => equal((-> $ { }).cando($c).elems, $n)) };

# ---- what is refused, and what must compile ----

sub inner($e) { $e.defined && $e.^name eq 'X::Comp::Group' ?? (|($e.panic // Empty), |$e.sorrows).List !! ($e,) }
law 'the constants take no argument', <e("wtz") pi("wtz")>, -> $call {
    my $e = exception-of({ EVAL $call });
    inner($e).first({ $_ ~~ X::Undeclared }).defined || Mismatch.new(got => $e.^name, want => 'X::Undeclared') };
law 'where clauses before the arrow, before a comma and with &&, and only after my', ('sub foo($ where 1 --> Int) { return 42 }; foo(1)', 'sub foo($ where 1, $y  --> Int) { return 42 }; foo(1, 5)', 'sub ndr($r where ($r ||= 10) > 0 && 1) { 42 }; 42', 'my only sub f() { 42 }; f()'), -> $program {
    alike((try EVAL $program) // $!.^name, 42) };
law 'a Sub made by hand cannot be shown, and the type object not called', ('my $s = Sub.new; $s.gist', 'my $s = Sub.bless; $s.gist', 'Sub(0)'), -> $program { throws-a({ EVAL $program }) };
law 'a Whatever beside another expression in a block is malformed', ('* < 5 or $a > 9', '* < 5 or * > 9', '* < 5 and * > 9', '* < 5 and * > 9 and *.char == 2'), -> $clause {
    my $e = exception-of({ EVAL "sub foo(\$a where \{$clause\}) \{ say \$a \}" });
    my $m = inner($e).first({ $_ ~~ X::Syntax::Malformed });
    $m.defined && ~$m.what ~~ /closure/ ?? True !! Mismatch.new(got => $e.^name, want => 'X::Syntax::Malformed about a closure') };

# ---- smileys (S06-parameters) ----

my @smileys = ('Int', True, True), ('Int:_', True, True), ('Int:U', True, False), ('Int:D', False, True);
law 'Int with every smiley, as a parameter and as a return type, for Int and for 42', @smileys, -> $type, $takes-type, $takes-value {
    my &in = EVAL "sub a($type \$a) \{ \$a \}; &a";
    my &out = EVAL "sub b(Mu \$v --> $type) \{ \$v \}; &b";
    my sub tried(&f, Mu $v) { my $r; my $e = exception-of({ $r := f($v) }); $e.defined ?? $e !! $r }
    ('parameter, type' => $takes-type ?? tried(&in, Int) === Int !! tried(&in, Int) ~~ Exception, 'parameter, value' => $takes-value ?? tried(&in, 42) === 42 !! tried(&in, 42) ~~ Exception,
     'return, type' => $takes-type ?? tried(&out, Int) === Int !! tried(&out, Int) ~~ X::TypeCheck::Return, 'return, value' => $takes-value ?? tried(&out, 42) === 42 !! tried(&out, 42) ~~ X::TypeCheck::Return) };

law 'cando of a WhateverCode in a variable and of a pointy block', ((\(), 0), (\(666), 1), (\(666, 42), 0)), -> $c, $n { my &star = * == 42; ('WhateverCode' => equal(&star.cando($c).elems, $n), 'pointy' => equal((-> $ { }).cando($c).elems, $n)) };

done-laws;
