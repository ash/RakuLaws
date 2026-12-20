# Laws behind roast/S26-documentation/why-leading.t, why-trailing.t, why-both.t, block-leading.t, block-trailing.t,
# multiline-leading.t, multiline-trailing.t, module-comment.t and wacky.t
# Not covered: block-leading-user-format.t (an environment variable of Rakudo's)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

# One program is generated with a declaration of every kind under comments made from words, and run
# once as a file; it prints what .WHY says of each, and the laws compare that with the model.
sub word { (^(1 + rnd(6))).map({ one-of(['a' .. 'z']) }).join }
sub words($n) { (^(1 + rnd($n))).map({ word }).join(' ') }
sub remark { (^(1 + rnd(3))).map({ words(4) }).eager.List }            # one line or several

# kind => (the declaration with its name for NAME, how to get at the thing)
my @kinds =
    ('sub',       'sub NAME { }',                  '&NAME'),
    ('our sub',   'our sub NAME { }',              '&NAME'),
    ('class',     'class NAME { }',                'NAME'),
    ('module',    'module NAME { }',               'NAME'),
    ('package',   'package NAME { }',              'NAME'),
    ('grammar',   'grammar NAME { }',              'NAME'),
    ('role',      'role NAME { }',                 'NAME.^candidates[0]'),
    ('enum',      'enum NAME <NAMEa NAMEb>;',      'NAME'),
    ('subset',    'subset NAME of Int where * > 0;', 'NAME'),
    ('method',    'method NAME { }',               'Holder.^lookup("NAME")'),
    ('submethod', 'submethod NAME { }',            'Holder.^lookup("NAME")'),
    ('attribute', 'has $.NAME;',                   'Holder.^attributes.first(*.name eq q[$!NAME])'),
    ('token',     'token NAME { a }',              'Holder.^lookup("NAME")'),
    ('rule',      'rule NAME { a }',               'Holder.^lookup("NAME")'),
    ('proto',     'proto sub NAME(|) {*}',         '&NAME');

# (kind, name, leading lines, trailing lines, whether in brackets, source, accessor)
my $serial = 0;
sub declared($kind, $lead, $trail, $bracket) {
    my $name = 'n' ~ $serial++ ~ 'x';
    my $source = $bracket
        ?? ($lead ?? "#|\{{$lead.join("\n  ")}\}\n" !! '') ~ $kind[1] ~ "\n" ~ ($trail ?? "#=\{{$trail.join("\n  ")}\}\n" !! '')
        !! $lead.map({ "#| $_\n" }).join ~ $kind[1] ~ "\n" ~ $trail.map({ "#= $_\n" }).join;
    ($kind[0], $name, $lead.join(' '), $trail.join(' '), $bracket, $source.subst('NAME', $name, :g), $kind[2].subst('NAME', $name, :g)).List
}
my @all = (^12).map({ |@kinds.map(-> $k { my $which = rnd(3); declared($k, $which == 1 ?? () !! remark(), $which == 0 ?? () !! remark(), ?rnd(3) == 0) }) }).List;

my $inside = set <method submethod attribute token rule>;
sub program(@d) {
    "class Holder \{\n" ~ @d.grep({ .[0] (elem) $inside }).map({ .[5] ~ "\n" }).join ~ "}\n"
    ~ @d.grep({ .[0] !(elem) $inside }).map({ .[5] ~ "\n" }).join
    ~ 'sub shown($w, $it) { ($w.leading // "", $w.trailing // "", $w.Str, $w.contents.join, $w.^name, $w.WHEREFORE =:= $it || $w.WHEREFORE === $it).join("\t").subst("\n", "~", :g) }' ~ "\n"
    ~ @d.map({ "say qq[\\x[1]{.[1]}\\t] ~ ((try \{ my \$it := {.[6]}; my \$w = \$it.WHY; \$w.defined ?? shown(\$w, \$it) !! 'none' }) // 'died');\n" }).join
    ~ "say qq[\\x[1]pods\\t] ~ \$=pod.grep(Pod::Block::Declarator).elems;\n"
}
my $dir = $*TMPDIR.add("laws-why-$*PID"); $dir.mkdir;
sub output-of(Str $program) {
    my $file = $dir.add('program.raku'); $file.spurt($program);
    my $p = run $*EXECUTABLE, $file.Str, :out, :err; my $out = $p.out.slurp(:close); $p.err.slurp(:close); $file.unlink; $out
}
my %said = output-of(program(@all)).split("\x[1]").skip.map({ my ($n, $rest) = .chomp.split("\t", 2); $n => $rest.split("\t").List });
sub model($lead, $trail) { ($lead, $trail).grep(* ne '').join("\n") }
sub line($s) { $s.subst("\n", '~', :g) }
sub said($name) { %said{$name} // ('no output',) }

law 'WHY has the comment before a declaration as .leading, the one after it as .trailing', @all, -> $kind, $name, $lead, $trail, $b, $source, $at { my $w = said($name);
    ('leading' => same-str($w[0] // '', $lead), 'trailing' => same-str($w[1] // '', $trail)) };
law 'as a string WHY is the two, one under the other', @all, -> $kind, $name, $lead, $trail, $b, $source, $at { my $w = said($name);
    ('Str' => same-str($w[2] // '', line(model($lead, $trail))), 'contents' => same-str($w[3] // '', line(model($lead, $trail)))) };
law 'WHY is a Pod::Block::Declarator, and its WHEREFORE is the thing declared', @all, -> $kind, $name, $lead, $trail, $b, $source, $at { my $w = said($name);
    ('class' => same-str($w[4] // '', 'Pod::Block::Declarator'), 'WHEREFORE' => same-str($w[5] // '', 'True')) };
law 'each declaration that has a comment has one block in $=pod', [1], -> $ { equal(+said('pods')[0], @all.elems) };

# In EVALed code, where a law sees one declaration at a time.
my @plain = (^40).map({ (remark().join(' '), remark().join(' ')).List }).List;
law 'EVALed code has its declarator comments too', @plain, -> $lead, $trail { my $w = EVAL "#| $lead\nsub noted \{ }\n#= $trail\n&noted.WHY";
    ('leading' => same-str($w.?leading // '', $lead), 'trailing' => same-str($w.?trailing // '', $trail)) };
law 'a comment on the line of the declaration, or in its block, trails it', @plain.head(25).List, -> $a, $b {
    ('same line' => same-str((EVAL "sub noted \{ } #= $a\n&noted.WHY").?trailing // '', $a), 'in the block' => same-str((EVAL "my class Noted \{\n#= $a\n}\nNoted.WHY").?trailing // '', $a),
     'both lines' => same-str((EVAL "my class Noted \{ #= $a\n#= $b\n}\nNoted.WHY").?trailing // '', "$a $b")) };
law 'comments of two declarations in a row do not mix', @plain.head(25).List, -> $a, $b { my ($p, $q) = EVAL "sub one \{ }\n#= $a\n#| $b\nsub two \{ }\n(&one.WHY, &two.WHY)";
    ('first' => same-str($p.?trailing // '', $a) && !($p.?leading).defined, 'second' => same-str($q.?leading // '', $b) && !($q.?trailing).defined) };
law 'blank lines between a leading comment and its declaration do not matter', (0 .. 4), -> $n { same-str((EVAL "#| text\n{"\n" x $n}sub noted \{ }\n&noted.WHY").?leading // '', 'text') };
law 'a declaration without such a comment has no WHY', ('sub noted { }; &noted', 'my class Noted { }; Noted', "# plain\nsub noted \{ }\n&noted", "#\\| no\nsub noted \{ }\n&noted", "#`(x)\nsub noted \{ }\n&noted"), -> $s { !(EVAL($s)).WHY.defined };

# Parameters and candidates: written here, as their comments are found by the compiler of this file.
sub commented(
    #| before a
    $a,   #= after a
    #| before b
    Int $b,
    $c,
    :$d   #= after d
) { }
law 'a parameter has the comments around it',       ((0, 'before a', 'after a'), (1, 'before b', ''), (2, '', ''), (3, '', 'after d')), -> $i, $lead, $trail { my $w = &commented.signature.params[$i].WHY;
    ('leading' => same-str($w.?leading // '', $lead), 'trailing' => same-str($w.?trailing // '', $trail)) };
#| of Int
multi sub many(Int) { }
multi sub many(Str) { }
#= of Str
#| of two
multi sub many($, $) { }
multi sub many() { }
law 'each candidate of a multi has its own',        ((0, 'of Int'), (1, 'of Str'), (2, 'of two'), (3, '')), -> $i, $text { my $w = &many.candidates[$i].WHY; same-str($w.defined ?? ~$w !! '', $text) };
law 'the comments of a multi are not those of the routine', [1], -> $ { !&many.WHY.defined };

$dir.rmdir;
done-laws;
