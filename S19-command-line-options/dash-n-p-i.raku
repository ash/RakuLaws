# Laws behind roast/S19-command-line-options/01-dash-uppercase-i.t, 02-dash-n.t, 03-dash-p.t and 04-negation.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub ran(*@args, :$in = '') {
    my $p = run $*EXECUTABLE, |@args, :out, :err, :in;
    $p.in.print($in); my $closed = $p.in.close;
    my $out = $p.out.slurp(:close); my $err = $p.err.slurp(:close);
    ($out, $err, $p.exitcode)
}
sub text(@l) { @l.map({ "$_\n" }).join }
my @inputs = (^6).map({ (^(2 + rnd(6))).map({ one-of(['foo', 'bar', '', '5 breads and 2 fishes', 'o', 'Zoé', '  x  ', 'a:b:c', '日本', '{', '0']) }).eager.List.item }).List;

# (the program, what it does to the lines)
my @per-line = ('.say', -> @l { @l }), ('.flip.say', -> @l { @l.map(*.flip) }), ('say .chars', -> @l { @l.map(*.chars) }), ('.uc.say if .chars > 2', -> @l { @l.grep(*.chars > 2).map(*.uc) }),
    ('my $n = .words.elems; say $n', -> @l { @l.map(*.words.elems) }), ('', -> @l { () });
law '-n runs the program once for each line, the line in $_', (|(^6).map({ (@inputs[$_], |@per-line[$_]).List }), |(0, 5).map({ (('foo', 'bar'), |@per-line[$_]).List })).List, -> $l, $text, &f { my $r = ran('-n', '-e', $text, :in(text($l)));
    ('output' => same-str($r[0], text(f($l))), 'errors' => same-str($r[1], ''), 'exit' => equal($r[2], 0)) };
my @edits = ('1', -> @l { @l }), ('s:g/o/a/', -> @l { @l.map(*.subst('o', 'a', :g)) }), ('$_ = .uc', -> @l { @l.map(*.uc) }), ('s[(\d)] = "{$0 * 10}"', -> @l { @l.map({ .subst(/(\d)/, { $0 * 10 }) }) });
law '-p does that too, and writes $_ after each',  (|(^4).map({ (@inputs[$_], |@edits[$_]).List }), (('foo', 'bar'), |@edits[1]), (('5 breads and 2 fishes',), |@edits[3])).List, -> $l, $text, &f { same-str(ran('-p', '-e', $text, :in(text($l)))[0], text(f($l))) };
law '-ne and -pe are -n -e and -p -e',             (('foo', 'bar'), |@inputs.head(2)), -> $l { same-str(ran('-ne', '.say', :in(text($l)))[0], text($l)) && same-str(ran('-pe', '1', :in(text($l)))[0], text($l)) };
law 'FIRST and LAST in a -n program run once, NEXT for every line', (('foo', 'bar'), |@inputs.head(2)), -> $l {
    ('FIRST' => same-str(ran('-ne', 'FIRST .say', :in(text($l)))[0], text($l.head(1))), 'LAST' => same-str(ran('-ne', 'LAST .say', :in(text($l)))[0], text($l.tail(1))),
     'NEXT' => same-str(ran('-ne', 'NEXT .say', :in(text($l)))[0], text($l))) };
law 'last ends a -n program, and its LAST still runs', ((1, 2, 3, 4),), -> $l { same-str(ran('-ne', 'last if /2/; .say; LAST { say "end" }', :in(text($l)))[0], "1\nend\n") };

# -I: the directories are where modules are looked for, the first of them first.
my $dir = $*TMPDIR.add("laws-inc-$*PID"); $dir.mkdir;
my @dirs = 'one', 'two words', 'three';
for @dirs { $dir.add($_).mkdir; $dir.add($_).add('LawsWhere.rakumod').spurt("unit module LawsWhere; our \$place = '$_';\n") }
law 'of several -I directories the first that has a module gives it', ((0, 1), (1, 0), (2, 1, 0), (1,)), -> $order { my @d = $order.map({ $dir.add(@dirs[$_]).Str }); my $text = 'use LawsWhere; print $LawsWhere::place';
    ('-Idir' => same-str(ran(|@d.map({ "-I$_" }), '-e', $text)[0], @dirs[$order[0]]), '-I dir' => same-str(ran(|@d.map({ |('-I', $_) }), '-e', $text)[0], @dirs[$order[0]])) };
sub removed($d) { for $d.dir { .d ?? removed($_) !! .unlink }; $d.rmdir }
removed($dir);

law 'options that cannot be negated or do not exist are refused', ('-/hv', '--/target'), -> $o { my $r = ran($o, '-e', 'say "ran"'); !$r[0].lines.grep('ran') && ($r[0] ~ $r[1]).chars > 0 };

# Roast has this as todo for Rakudo.
law 'an option that can be negated is off then, and the program runs', [1], -> $ { my $r = ran('-/h', '-e', 'say q[hi]'); ('output' => same-str($r[0], "hi\n"), 'errors' => same-str($r[1], ''), 'exit' => equal($r[2], 0)) };

done-laws;
