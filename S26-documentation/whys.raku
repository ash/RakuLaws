# Laws behind roast/S26-documentation/why-leading.t, why-trailing.t, why-both.t, block-leading.t, block-trailing.t,
# multiline-leading.t, multiline-trailing.t, module-comment.t and wacky.t: every kind of thing that can have a declarator
# comment, with one before it, one after it and both, written as lines and in brackets. (why.raku draws its cases at random
# and why-more.raku looks at the odd places; here is the whole table.)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# What is declared: its name in the laws, the code, and the expression for the thing. LEAD and TRAIL stand where the comments
# go, NNN for a name of its own, ~ for a line end.
my @things =
    ('class',                      'LEADclass NNN {~TRAIL}~', 'NNN'),
    ('class, after it',            'LEADclass NNN { }~TRAIL', 'NNN'),
    ('module',                     'LEADmodule NNN {~TRAIL}~', 'NNN'),
    ('package in a module',        'module NNN {~    LEADpackage bar {~    TRAIL}~}~', 'NNN::bar'),
    ('class in a package',         'module NNN {~  package bar {~    LEADclass baz {~    TRAIL}~  }~}~', 'NNN::bar::baz'),
    ('class in a class',           'class NNN {~    LEADclass Inner {~    TRAIL}~}~', 'NNN::Inner'),
    ('grammar',                    'LEADgrammar NNN {~TRAIL    token T { <?> }~}~', 'NNN'),
    ('role',                       'LEADrole NNN {~TRAIL    method actor { }~}~', 'NNN.^candidates[0]'),
    ('sub',                        'LEADsub NNN {}~TRAIL', '&NNN'),
    ('sub, on its line',           'LEADsub NNN {} TRAIL', '&NNN'),
    ('our sub',                    'LEADour sub NNN {}~TRAIL', '&NNN'),
    ('only sub',                   'LEADonly NNN {}~TRAIL', '&NNN'),
    ('sub with where',             'LEADsub NNN~TRAIL(Int $n where * > 10) {}~', '&NNN'),
    ('attribute',                  'class NNN {~    LEADhas $.wool; TRAIL}~', 'NNN.^attributes[0]'),
    ('attribute with a value',     'class NNN {~    has $.wool;~    LEADhas $.sound is rw = "baa"; TRAIL}~', 'NNN.^attributes[1]'),
    ('method',                     'class NNN {~    LEADmethod roar { "roar!" }~    TRAIL}~', 'NNN.^lookup("roar")'),
    ('method, on its line',        'class NNN {~    LEADmethod roar { "roar!" } TRAIL}~', 'NNN.^find_method("roar")'),
    ('method of a role',           'role NNN {~    LEADmethod actor { }~    TRAIL}~', 'NNN.^lookup("actor")'),
    ('submethod',                  'class NNN {~    LEADsubmethod BUILD~    TRAIL{ }~}~', 'NNN.^lookup("BUILD")'),
    ('proto method',               'class NNN {~    LEADproto method meth~    TRAIL($) {}~}~', 'NNN.^lookup("meth")'),
    ('first multi method',         'class NNN {~    proto method meth($) {}~    LEADmulti method meth~    TRAIL(Int $i) {}~    multi method meth(Str $s) {}~}~', 'NNN.^lookup("meth").candidates[0]'),
    ('second multi method',        'class NNN {~    proto method meth($) {}~    multi method meth(Int $i) {}~    LEADmulti method meth~    TRAIL(Str $s) {}~}~', 'NNN.^find_method("meth").candidates[1]'),
    ('rule',                       'grammar NNN {~    LEADrule R { <?> }~    TRAIL}~', 'NNN.^lookup("R")'),
    ('token',                      'grammar NNN {~    LEADtoken T { <?> }~    TRAIL}~', 'NNN.^lookup("T")'),
    ('regex',                      'grammar NNN {~    LEADregex X { <?> }~    TRAIL}~', 'NNN.^find_method("X")'),
    ('proto',                      'LEADproto sub NNN() { }~TRAIL', '&NNN'),
    ('proto with candidates',      'LEADproto sub NNN {*}~TRAILmulti sub NNN(Int) { }~multi sub NNN(Str) { }~', '&NNN'),
    ('multi without a proto',      'LEADmulti sub NNN() { }~TRAIL', '&NNN.candidates[0]'),
    ('first candidate',            'LEADmulti sub NNN() { }~TRAILmulti sub NNN(Int) { }~', '&NNN.candidates[0]'),
    ('second candidate',           'multi sub NNN() { }~LEADmulti sub NNN(Int) { }~TRAIL', '&NNN.candidates[1]'),
    ('first after a proto',        'proto sub NNN {*}~LEADmulti sub NNN(Int) { }~TRAILmulti sub NNN(Str) { }~', '&NNN.candidates[0]'),
    ('second after a proto',       'proto sub NNN {*}~multi sub NNN(Int) { }~LEADmulti sub NNN(Str) { }~TRAIL', '&NNN.candidates[1]'),
    ('anonymous sub',              'my $NNN = LEAD    anon Str sub {};~TRAIL', '$NNN'),
    ('block',                      'my $NNN = LEAD{;~TRAIL};~', '$NNN'),
    ('enum',                       'LEADenum NNN < NNNr NNNg NNNb >;~TRAIL', 'NNN'),
    ('subset',                     'LEADsubset NNN of Num where { $^n % 2 == 0 };~TRAIL', 'NNN'),
    ('parameter',                  'sub NNN(~    LEADStr $param~    TRAIL) {}~', '&NNN.signature.params[0]'),
    ('parameter, on its line',     'sub NNN(~    LEADStr $param TRAIL) {}~', '&NNN.signature.params[0]'),
    ('first parameter',            'sub NNN(~    LEADStr $param, TRAIL    Int $second~) {}~', '&NNN.signature.params[0]'),
    ('second parameter',           'sub NNN(~    Str $param,~    LEADInt $second TRAIL) {}~', '&NNN.signature.params[1]'),
    ('parameter of a method',      'class NNN { method do-stuff(~    LEADStr $param1, TRAIL    Str $param2~) {} }~', 'NNN.^find_method("do-stuff").signature.params[1]'),
    ('anonymous parameter',        'sub NNN(~    LEADStr $~    TRAIL) {}~', '&NNN.signature.params[0]'),
    ('invocant',                   'class NNN { method m(~    LEAD::?CLASS $this:~    TRAIL    $arg~) {} }~', 'NNN.^lookup("m").signature.params[0]');

# How a comment of two words or more can be written.
my %style = 'line' => -> $m, @w { "#$m @w[]\n" }, 'lines' => -> $m, @w { @w.map({ "#$m $_\n" }).join },
    'brackets' => -> $m, @w { "#$m\{@w[]}\n" }, 'brackets over lines' => -> $m, @w { "#$m\{\n\n    @w.join("\n  ")\n\n}\n" };
my @lead = <simple case>, <a module I think>; my @trail = <not so simple now!>, <usually quiet>;
# (thing, style, leading text, trailing text, its number)
my @cases; my @source;
for @things.kv -> $t, $thing { for %style.keys.sort.kv -> $s, $style { for (1, 0), (0, 1), (1, 1) -> ($l, $r) {
    my @l = $l ?? @lead[($t + $s) % 2].list !! (); my @r = $r ?? @trail[($t + $s) % 2].list !! (); my $n = "N{+@cases}x";
    @source.push: ($thing[1].trans('~' => "\n").subst('LEAD', $l ?? %style{$style}('|', @l) !! '').subst('TRAIL', $r ?? %style{$style}('=', @r) !! ($thing[1] ~~ / 'TRAIL}' | 'TRAIL)' | ' TRAIL' / ?? "\n" !! '')).subst('NNN', $n, :g), $thing[2].subst('NNN', $n, :g)).List;
    @cases.push: ($thing[0], $style, @l.join(' '), @r.join(' '), +@cases).List } } }
my $dir = $*TMPDIR.add("laws-whys-$*PID"); $dir.mkdir;
sub ran($text) { my $f = $dir.add('program.raku'); $f.spurt($text); my $p = run $*EXECUTABLE, $f.Str, :out, :err; my $o = $p.out.slurp(:close); my $e = $p.err.slurp(:close); $f.unlink; note $e.lines.head(4).join("\n") if $p.exitcode; $o }
# One program for the comments on lines, one for those in brackets, and one for things with two of these.
my &group = -> $case { $case[1] !~~ /brackets/ ?? 'on lines' !! $case[2] && $case[3] ?? 'in brackets, two' !! 'in brackets, one' };
my @groups = 'on lines', 'in brackets, one', 'in brackets, two'; my %told; my %blocks;
for @groups -> $g { my @is = (^@cases).grep({ group(@cases[$_]) eq $g });
my $text = @is.map({ @source[$_][0] }).join ~ 'sub told($i, Mu $it, $block) { my $w = $it.WHY; my &s = { .defined ?? ~$_ !! "-" }; say ($i, $w.^name, s($w.?leading), s($w.?trailing), ~$w, ~$w.?contents, $it.^name, $w.?WHEREFORE.^name, $w.?WHEREFORE =:= $it || $w.?WHEREFORE === $it, $block.?WHEREFORE.^name, ~$block).map(*.Str.subst("\n", "~", :g)).join("\t") }' ~ "\nmy \@pod = \$=pod.grep(Pod::Block::Declarator);\n"
    ~ @is.kv.map(-> $at, $i { "told($i, @source[$i][1], \@pod[$at]);\n" }).join ~ "say \"blocks\\t\{+\@pod}\";\n";
for ran($text).lines { my @f = .split("\t"); if @f[0] eq 'blocks' { %blocks{$g} = +@f[1] } else { %told{@f[0]} = @f.skip.List } } }
sub told($i, $n) { (%told{$i} // ())[$n] // 'nothing' }
sub both($l, $r, $between = '~') { ($l, $r).grep(* ne '').join($between) }

# The trailing comment of a parameter on two lines is in a law of its own.
my &apart = { .[0] ~~ /parameter|invocant/ && .[1] eq 'lines' && .[3] };
my @usual = @cases.grep({ !apart($_) }).List;

law 'the comment before a thing is the .leading of its WHY, the one after it the .trailing', @usual, -> $thing, $style, $l, $r, $i { ('leading' => same-str(told($i, 1), $l || '-'), 'trailing' => same-str(told($i, 2), $r || '-')) };
law 'the WHY is a Pod::Block::Declarator, and as a string it is its comments, one under the other', @usual, -> $thing, $style, $l, $r, $i { ('class' => same-str(told($i, 0), 'Pod::Block::Declarator'), 'Str' => same-str(told($i, 3), both($l, $r)), 'contents' => same-str(told($i, 4), both($l, $r))) };
law 'the WHEREFORE of a WHY is the thing',  @usual, -> $thing, $style, $l, $r, $i { ('type' => same-str(told($i, 6), told($i, 5)), 'itself' => same-str(told($i, 7), 'True')) };
law 'a comment on two lines after a parameter is one text', @cases.grep(&apart).List, -> $thing, $style, $l, $r, $i { ('leading' => same-str(told($i, 1), $l || '-'), 'trailing' => same-str(told($i, 2), $r), 'Str' => same-str(told($i, 3), both($l, $r))) };
my %on-line = @things.grep({ .[1] ~~ / <[;}m,d]> ' TRAIL' / }).map({ .[0] => True });         # the trailing comment is on the line of the thing
for @groups -> $g { for False, True -> $on { my @these = @usual.grep({ group($_) eq $g && ($on === ?((%on-line{$_[0]} || $_[0].contains('param')) && $_[3])) }).List;
    law $g ~ ($on ?? ', after a thing on its line or a parameter' !! '') ~ ": the blocks in \$=pod are in the order of the things, with the same text and WHEREFORE", @these, -> $thing, $style, $l, $r, $i { ('type' => same-str(told($i, 8), told($i, 5)), 'text' => same-str(told($i, 9), both($l, $r))) } }
    law "$g: \$=pod has one block for each thing with a comment", [1], -> $ { equal(%blocks{$g} // 0, +@cases.grep({ group($_) eq $g })) } }

# Things that have no WHY, next to ones that do: (code, what its things are, the WHY of each or nothing).
my @none = ('sub routine {}~', '&routine', ('-',)), ('#| no proto~multi sub bar() { }~', '&bar, &bar.candidates[0]', ('-', 'no proto')), ('multi sub bar() { }~#= no proto~', '&bar, &bar.candidates[0]', ('-', 'no proto')),
    ('sub f(~  #| documented~  Str $param,~  Int $second~) {}~', '|&f.signature.params', ('documented', '-')), ('sub f(~  #|{documented}~  Str $param,~  Int $second~) {}~', '|&f.signature.params', ('documented', '-')),
    ('sub f(~  Str $param, #= first param~  Str $foo, #= second param~  Int $other-param~) {}~', '|&f.signature.params', ('first param', 'second param', '-')), ('sub f(~  Str $param, #={first param}~  Int $other-param~) {}~', '|&f.signature.params', ('first param', '-')),
    ('sub f(~  #| next param~  Str $param, #= first param~  Int $other-param~) {}~', '|&f.signature.params', ('next param/first param', '-')), ('sub f(~  #| documented~  Str $param,~  #| I too, am documented~  Int $second~) {}~', '|&f.signature.params', ('documented', 'I too, am documented')),
    ('sub f(~  #|{documented}~  Str $param,~  #|{I too, am documented}~  Int $second~) {}~', '|&f.signature.params', ('documented', 'I too, am documented')), ('#| one~sub a {}~~#| two~sub b {}~', '&a, &b', ('one', 'two')), ('sub a {}~#= one~~sub b {}~#= two~', '&a, &b', ('one', 'two')), ('#|{one}~sub a {}~~#|{two}~sub b {}~', '&a, &b', ('one', 'two')), ('sub a {}~#={one}~~sub b {}~#={two}~', '&a, &b', ('one', 'two')),
    ('#| that will break~sub a {}~~#| that will break~sub b {}~', '&a, &b', ('that will break', 'that will break')), ('sub a {}~#= after four~#| before five~sub b {}~', '&a, &b', ('after four', 'before five')),
    ('sub a { #= first~#= second~}~', '&a', ('first second',)), ('sub a() {}~#= attached~', '&a', ('attached',)), ('sub a {~#= yet another comment~}~', '&a', ('yet another comment',)),
    ('my class A {~    has $.first; has $.second; #= comment~}~', '|A.^attributes', ('-', 'comment')), ('sub f(~    Str $param~)~#= trailing comment~{~}~', '|&f.signature.params', ('-',)),
    ('sub f( #| leading for param~    Str $param~) {}~', '&f, |&f.signature.params', ('-', 'leading for param')), ('sub f( #= sub comment~    Str $param~) {}~', '&f, |&f.signature.params', ('sub comment', '-')),
    ('#| leading comment for eleven~~~~sub f {}~#= trailing comment for eleven~', '&f', ('leading comment for eleven/trailing comment for eleven',)), ('#| More~#| Than~#| One~#| Line~my class App {~    #| Does~    #| Stuff~    method do-stuff(~        #| Param~        #| One~        Str $param1,~~        #| Param~        #| Two~        Str $param2~    ) {}~}~', 'App, App.^find_method("do-stuff"), |App.^find_method("do-stuff").signature.params[1, 2]', ('More Than One Line', 'Does Stuff', 'Param One', 'Param Two')),
    ('my class App {~#= More~#= Than~#= One~#= Line~    method do-stuff() {}~    #= Does~    #= Stuff~}~', 'App, App.^find_method("do-stuff")', ('More Than One Line', 'Does Stuff')), ('my $a = #| hello~sub {~};~my $b = sub {~#= hello~};~', '$a, $b', ('hello', 'hello'));
my $many = @none.kv.map(-> $i, $n { "\{\n" ~ $n[0].trans('~' => "\n") ~ "say \"$i\\t\" ~ ($n[1],).map(-> \$t \{ my \$w = \$t.WHY; \$w.defined ?? ~\$w !! '-' }).join(\"\\t\").subst(\"\\n\", '/', :g);\n}\n" }).join;
my %many = ran($many).lines.map({ my @f = .split("\t"); @f[0] => @f.skip.List });
law 'each of several things has its own comment, or none', @none.kv.map(-> $i, $n { ($i, $n[0], $n[2]).List }).List, -> $i, $code, $want { alike(%many{$i} // 'nothing', $want.List) };

law 'of two subs on a line the first has the comment before them and the last the one after them', (('hi', 'there'),), -> $a, $b { my ($p, $q) = EVAL "#| $a\nsub foo \{} ; sub bar \{}\n#= $b\n(&foo.WHY, &bar.WHY)"; ('first' => same-str($p.defined ?? ~$p !! '-', $a), 'last' => same-str($q.defined ?? ~$q !! '-', $b)) };
law 'a unit module has the comments before and after its line', (('before', 'after'), ('a b', 'c')), -> $a, $b { same-str(ran("#| $a\nunit module M;\n#= $b\n\nprint M.WHY;\n"), "$a\n$b") };
law 'an empty line in a comment, and a bracketed comment on a role with a method to be given, compile', ("#| foo\n#| \n#| bar", "#|\{\nBase role for Antennas\n}\nmy role Antenna\n\{\n    method connect() \{...}\n}\n"), -> $t { exception-of({ EVAL $t }) === Nil };

$dir.rmdir;
done-laws;
