# Laws behind roast/S12-meta/exporthow.t and the TestHOW block of classhow.t: modules with an EXPORTHOW, each used by a program of its own
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my $dir = $*TMPDIR.add("laws-S12-meta-$*PID"); mkdir $dir; END { clear($dir) }
sub clear($d) { for $d.dir { .d ?? clear($_) !! .unlink }; $d.rmdir }
my %modules =
    LawTestHOW => 'class LawTestHOW is Metamodel::ClassHOW { method add_method(Mu $obj, $name, $code) { callsame } }; my package EXPORTHOW { }; EXPORTHOW::<class> = LawTestHOW;',
    LawInvalid => 'my package EXPORTHOW { class BBQ::class { } }',
    LawSup1    => q[my package EXPORTHOW { class SUPERSEDE::class is Metamodel::ClassHOW { method tryit($) { 'pony' } } }],
    LawSup2    => 'my package EXPORTHOW { class SUPERSEDE::class is Metamodel::ClassHOW { } }',
    LawSupAttr => 'my package EXPORTHOW { class SUPERSEDE::class is Metamodel::ClassHOW { has $.foo } }',
    LawSupBad  => 'my package EXPORTHOW { class SUPERSEDE::nobody-will-add-this-declarator is Metamodel::ClassHOW { } }',
    LawDecl    => 'role Controller is export { }; my package EXPORTHOW { class DECLARE::controller is Metamodel::ClassHOW { method compose(Mu $type) { self.add_role($type, Controller); callsame } } }',
    LawDeclBad => 'my package EXPORTHOW { class DECLARE::class is Metamodel::ClassHOW { } }',
    LawMulti   => 'package EXPORTHOW { package DECLARE { class pokemon is Metamodel::ClassHOW { }; class digimon is Metamodel::ClassHOW { } } }';
for %modules.kv -> $n, $text { $dir.add("$n.rakumod").spurt($text) }
sub program($text) { my $p = run $*EXECUTABLE, '-I', $dir.Str, '-e', $text, :out, :err; my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close); ($out, $err, $p.exitcode) }

law 'a module that changes what class, or a new word, declares', (
    ('use LawTestHOW; class T { method one { 1 }; method two { 2 }; method three { 3 } }; my $t = T.new; print ?$t.can("one"), ?$t.can("two"), ?$t.can("three"), $t.two', 'TrueTrueTrue2'),
    ('{ use LawSup1; class Act { }; print Act.^tryit, Act.new.defined }; class Usual { }; print (try { Usual.^tryit; 1 }) // " dies"', 'ponyTrue dies'),
    ('use LawSupAttr; class Bar { has $.x }; print Bar.new(x => 5).x, "pass"', '5pass'),
    ('{ use LawDecl; controller Home { method m { 5 } }; print Home ~~ Controller, Home.m, " " }; print (try { EVAL q[controller Fat { }]; 1 }) // "dies"', 'True5 dies'),
    ('use LawMulti; pokemon Pikachu { method m { 1 } }; digimon Augmon { has $.a }; print Pikachu.m, Augmon.new(a => 2).a, Pikachu.^name', '12Pikachu')), -> $program, $want { my ($out, $err, $code) = program('use MONKEY-SEE-NO-EVAL; ' ~ $program).list; ('out' => same-str($out, $want), 'err' => same-str($err, ''), 'exit' => equal($code, 0)) };
law 'what is refused in an EXPORTHOW, by type and by what it says', (
    ('use LawInvalid', 'InvalidDirective', 'directive', 'BBQ'), ('use LawSupBad', 'NothingToSupersede', 'declarator', 'nobody-will-add-this-declarator'), ('use LawSup1; use LawSup2', 'Conflict', 'declarator', 'class'), ('use LawSup1; use LawSup2', 'Conflict', 'directive', 'SUPERSEDE'),
    ('use LawDeclBad', 'Conflict', 'declarator', 'class'), ('use LawDeclBad', 'Conflict', 'directive', 'DECLARE')), -> $program, $type, $attribute, $value { my ($out, $err) = program("use MONKEY-SEE-NO-EVAL; try EVAL '$program'; my \$e = \$!; \$e = \$e.panic if \$e ~~ X::Comp::Group; print \$e.^name, ' ', \$e.{$attribute}").list;
    my @w = $out.words; ('type' => (@w[0] // '').contains("X::EXPORTHOW::$type"), $attribute => same-str(@w[1] // $err, $value)) };

done-laws;
