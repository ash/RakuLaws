# Laws behind roast/S12-attributes/smiley.t: the smileys :D, :U and :_ on the type of an attribute, and the pragma
# `use attributes` that gives one to the types written without.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# The type, a value of it as it is written, and that value.
my @kinds    = ('Int', '42', 42), ('Str', '"x"', 'x'), ('Rat', '1.5', 1.5);
my @smileys  = '', ':_', ':U', ':D';
my @defaults = <none type value>;
# Every pragma with every smiley and every sort of default: 48 programs for each type.
my @cases = (@smileys X @smileys X @defaults X @kinds).map(-> ($pragma, $own, $default, $kind) { ($pragma, $own, $default, $kind) }).List;
my %types = Int => Int, Str => Str, Rat => Rat;

sub program($pragma, $own, $default, $kind, $name) {
    ($pragma ?? "use attributes $pragma; " !! '') ~ "class \{ has $kind[0]$own $name" ~ ($default eq 'none' ?? '' !! ' = ' ~ ($default eq 'type' ?? $kind[0] !! $kind[1])) ~ ' }.new'
}
# Its own smiley counts; without one, that of the pragma; without either, anything goes.
sub in-force($pragma, $own) { $own || $pragma || ':_' }
# What such a program gives: a value, or the type of the error.
sub outcome($pragma, $own, $default, $kind) {
    my $smiley = in-force($pragma, $own);
    $smiley eq ':D' && $default eq 'none'  ?? X::Syntax::Variable::MissingInitializer
    !! $smiley eq ':D' && $default eq 'type'  ?? X::TypeCheck::Attribute::Default
    !! $smiley eq ':U' && $default eq 'value' ?? X::TypeCheck::Attribute::Default
    !! $default eq 'value' ?? $kind[2] !! %types{$kind[0]}
}

law 'an attribute takes the defaults its smiley allows: its own, else that of the pragma', @cases, -> ($pragma, $own, $default, $kind) {
    my $want = outcome($pragma, $own, $default, $kind); my $code = program($pragma, $own, $default, $kind, '$.a') ~ '.a';
    $want ~~ Exception ?? throws-a({ EVAL $code }, $want) !! same(EVAL($code), $want) };
law 'the error of a default that is missing or wrong names the type or the attribute', @cases.grep({ outcome(|$_) ~~ Exception }).List, -> ($pragma, $own, $default, $kind) {
    my $e = exception-of({ EVAL program($pragma, $own, $default, $kind, '$.a') });
    $default eq 'none' ?? ('type' => same-str($e.?type // '', "$kind[0]:D"), 'implicit' => ($own ne '' || same-str($e.?implicit // '', ':D by pragma')))
                       !! ('name' => same-str($e.?name // '', '$!a'),) };
law 'an attribute written without a twigil is checked the same way', @cases.grep(*[3][0] eq 'Int').List, -> ($pragma, $own, $default, $kind) {
    my $want = outcome($pragma, $own, $default, $kind); my $code = program($pragma, $own, $default, $kind, '$a');
    $want ~~ Exception ?? throws-a({ EVAL $code }, $want) !! ?EVAL($code).defined };
law 'the pragma holds in its own block and not after it', @cases.grep({ .[0] && !.[1] && .[3][0] eq 'Int' }).List, -> ($pragma, $own, $default, $kind) {
    my $code = "\{ use attributes $pragma; \}; " ~ program('', $own, $default, $kind, '$.a') ~ '.a'; same(EVAL($code), outcome('', $own, $default, $kind)) };

done-laws;
