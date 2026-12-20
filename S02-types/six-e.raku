# Laws behind roast/S02-types/subset-6e.t, the part of range.t on ranges as Bool and the one of num.t on atanh: what language version 6.e answers
use v6.e.PREVIEW;
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# ---- subsets ----

subset Even of Int where { $_ %% 2 };
law 'a subset of a 6.e program has version 6.e', [1], -> $ { my subset Inner of Str where *.chars > 2; my subset Evens of Even; same-str(~Even.^ver, '6.e') && same-str(~Inner.^ver, '6.e') && same-str(~Evens.^ver, '6.e') };

# Nil puts back the type under all the subsets. The condition holds for every value tried.
my subset MyInt  of Int    where { True };
my subset Deeper of MyInt  where { True };
my subset Word   of Str    where { !.defined || .chars < 99 };
my subset Number of Real   where { True };
my subset List3  of List   where { True };
law 'Nil assigned to a variable of a subset gives the type under it', (5, 0, -3, 42, 2 ** 70).list, -> $v { my MyInt $a = $v; my Deeper $b = $v; my Number $c = $v; my Word $d = ~$v; my List3 $e = ($v, $v);
    my $lived = !exception-of({ $a = Nil; $b = Nil; $c = Nil; $d = Nil; $e = Nil }).defined;
    ('lives' => $lived, 'a subset' => $a === Int, 'of a subset' => $b === Int, 'of Real' => $c === Real, 'of Str' => $d === Str, 'of List' => $e === List) };

# Whether a variable needs an initializer is asked of the subset, by the version of the program that declares it.
# Programs and modules of the language versions 6.c, 6.d and 6.e. The modules are written into a directory of our own; each
# program is a child process that prints one line "name: answer" for every question.
my $dir = $*TMPDIR.add("laws-six-e-S02-types-$*PID"); $dir.mkdir; END { if $dir.e { .unlink for $dir.dir(test => { .ends-with('.raku') || .ends-with('.rakumod') }); clean($dir) } }
sub clean($d) { for $d.dir { .d ?? clean($_) !! .unlink }; $d.rmdir }
my %use = c => 'use v6.c;', d => 'use v6.d;', e => 'use v6.e.PREVIEW;';
my @rev = <c d e>;
sub answers($name, $program) { my $f = $dir.add("$name.raku"); $f.spurt($program); my $p = run($*EXECUTABLE, '-I', $dir.absolute, $f.absolute, :out, :err); my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    my %a; for $out.lines.grep(*.contains(': ')) { my ($k, $v) = .split(': ', 2); %a{$k} = $v }; %a{'(errors)'} = $err.lines.head(3).join(' | '); %a }
sub asked(%a, $k, $want) { %a{$k}:exists ?? same-str(%a{$k}, ~$want) !! Mismatch.new(got => "no answer: %a<(errors)>", want => ~$want) }
$dir.add("LawsSubset$_.rakumod").spurt(%use{$_} ~ "\nsubset SSWhere$_ is export of Int where \{ .defined };\nsubset SSDefinite$_ is export of Int:D where \{ True };\nsubset SSFree$_ is export of Int where \{ True };\n") for @rev;
my @kinds = 'SSWhere', 'SSDefinite', 'SSFree';
my %asked = @rev.map(-> $main { $main => answers("subsets-$main", (%use{$main}, 'use MONKEY-SEE-NO-EVAL;', |@rev.map({ "use LawsSubset$_;" }),
    |(@rev X @kinds).map(-> ($r, $k) { "say '$k$r ver: ', $k$r.^ver;\ntry EVAL 'my $k$r \$s; 1'; say '$k$r init: ', \$! ?? \$!.message.lines[0] !! 'none needed';" }),
    # The same three declared in the program itself
    |@kinds.kv.map(-> $i, $k { 'subset Own' ~ $k ~ ' of ' ~ ('Int where { .defined }', 'Int:D where { True }', 'Int where { True }')[$i] ~ ';' }),
    |@kinds.map({ "say 'Own$_ ver: ', Own$_.^ver;\ntry EVAL 'my Own$_ \$s; 1'; say 'Own$_ init: ', \$! ?? \$!.message.lines[0] !! 'none needed';" })).join("\n")) });
law 'a subset keeps the version of the module or program that declares it, whatever program uses it', (@rev X (|@rev, 'own') X @kinds).list, -> ($main, $r, $k) {
    $r eq 'own' ?? asked(%asked{$main}, "Own$k ver", "6.$main") !! asked(%asked{$main}, "$k$r ver", "6.$r") };
law 'a variable of a subset that takes defined values only needs an initializer when the subset is one of 6.e', (@rev X (|@rev, 'own') X @kinds).list, -> ($main, $r, $k) {
    my $name = $r eq 'own' ?? "Own$k" !! "$k$r"; my $e = ($r eq 'own' ?? $main !! $r) eq 'e' && $k ne 'SSFree'; my $said = %asked{$main}{"$name init"} // '';
    $e ?? $said.contains("Variable definition of type $name") && $said.contains('needs to be given an initializer') !! same-str($said, 'none needed') };

# ---- ranges ----

# Roast's ranges first, then every small range with its ends in or out, of numbers and of letters.
my @ranges = 1..1, 1^..2, 1..^2, 1^..^3, 'a'..'a', 1..*, 1..0, 1^..1, 1..^1, 1^..^2, 'b'..'a', 1..-Inf, |((-2 .. 3) X (-2 .. 3)).map(-> ($a, $b) { |($a .. $b, $a ^.. $b, $a ..^ $b, $a ^..^ $b) }),
             |(<a b c d> X <a b c d>).map(-> ($a, $b) { |($a .. $b, $a ..^ $b) }), 0.5 .. 2, 0.5 .. 0.4, 1 .. Inf;
law 'a range is true when it has an element', @ranges, -> $r { my $first = $r.max === Inf || $r.min === -Inf ?? !($r.max === -Inf) !! so $r.list.head(1).elems; ('Bool' => $r.Bool === $first, 'so' => (so $r) === $first, 'not' => (not $r) === !$first) };

# ---- atanh ----

my @outside = |(e, 1e1, pi, tau, 1e20, 1e100, 1e200, 1e1000, Inf, 1.5e0, 1.0001e0, 2e0), |finite-nums(:n(100)).map(*.abs).grep(* > 1);
law 'atanh of a number outside -1 .. 1 is the Complex log((1 + x) / (1 - x)) / 2', @outside.map({ |($_, -$_) }).list, -> $x { my $z = atanh($x); my $want = log((1 + $x) / (1 - $x)) / 2;
    $x.abs == Inf ?? $z.isNaN && $x.atanh.isNaN !!   # the formula has no value there
    ('a Complex' => $z ~~ Complex, 'value' => $z ~~ Complex && near($z.re, $want.re) && near($z.im, $want.im), 'imaginary' => $z ~~ Complex && near($z.im.abs, pi / 2), 'method' => $x.atanh === $z) };

done-laws;
