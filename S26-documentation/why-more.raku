# Laws behind roast/S26-documentation/block-leading.t, block-trailing.t, wacky.t, why-both.t, why-leading.t and why-trailing.t:
# where a declarator comment may stand, and what it belongs to then (why.raku has one declaration of each kind under plain comments).
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub text { (^(1 + rnd(4))).map({ (^(2 + rnd(6))).map({ one-of(['a' .. 'z']) }).join }).join(' ') }
my @two = (^6).map({ (text(), text()).List }).List;

# A case is a piece of code that gives things with a WHY; AAA and BBB in it stand for two comments, N for a name of its own.
# All the cases are one program, run once; of each WHY it prints leading, trailing and the string, or nothing when there is none.
my @cases;
sub case(Str $code, $a = '', $b = '') { @cases.push($code.subst('AAA', $a, :g).subst('BBB', $b, :g).subst('NNN', "N{+@cases}x", :g)); @cases.end }
sub with-two(Str $code) { @two.map({ (case($code, .[0], .[1]), .[0], .[1]).List }).List }

my @spaced = flat(Q[#| AAA   ~sub f { }~#=    BBB~&f], Q[#|    AAA~sub f { }~#=       BBB  ~&f], Q[#|{AAA }~sub f { }~#={     BBB}~&f], Q[#|{~  AAA~}~sub f { }~#={~~   BBB~~}~&f]).map({ |with-two($_) }).List;
my @brackets = (('(', ')'), ('[', ']'), ('{', '}'), ('<', '>'), ('«', '»')).map(-> ($o, $c) { (case("#|{$o}one two$c~sub f \{ \}~#={$o}three$c~(\&f, (class \{~ has \$.sound = 'baa'; #={$o}quiet$c~\}).^attributes[0])"),) }).List;
my @empty = (0 .. 3).map(-> $n { (case("#| foo~{'#| ~' x $n}#| bar~sub f \{ \}~\&f"),) }).List;
my %things =
    'regex'          => 'my grammar G {~#| AAA~regex X { a }~#= BBB~}~G.^lookup("X")',
    'regex, braces'  => 'my grammar G {~#|{AAA}~regex X { a }~#={BBB}~}~G.^find_method("X")',
    'only'           => '#| AAA~only f { }~#= BBB~&f',
    'only, braces'   => '#|{AAA}~only f { }~#={BBB}~&f',
    'anon sub'       => 'my $s = #| AAA~  anon Str sub { };~#= BBB~$s',
    'anon, braces'   => 'my $s = #|{AAA}~  anon Str sub { };~#={BBB}~$s',
    'block'          => 'my $b = #| AAA~{;~#= BBB~};~$b',
    'where'          => '#| AAA~sub f~#= BBB~(Int $n where * > 10) { }~&f',
    'where, on line' => '#| AAA~sub f(Int $n where * > 10) { }~#= BBB~&f',
    'candidate'      => '#| AAA~multi sub f(Int) { }~#= BBB~multi sub f(Str) { }~&f.candidates[0]',
    'role with type' => 'my role R { }~#| AAA~my role R[::T] {~#= BBB~}~R.^candidates[1]';
my @things   = %things.keys.sort.map(-> $k { |with-two(%things{$k}).map({ ($k, |$_).List }) }).List;
my @inside   = (<module package role grammar class> X ('#= BBB', '#={BBB}', '#={~BBB~}')).map(-> ($kind, $form) { |with-two("#| AAA~$kind NNN \{~$form~  my \$x = 1;~\}~" ~ ($kind eq 'role' ?? 'NNN.^candidates[0]' !! 'NNN')).map({ ($kind, |$_).List }) }).List;
my @nested   = with-two('module NNN {~#= AAA~  package bar {~  #= BBB~    class baz {~    #= AAA BBB~    }~  }~}~(NNN, NNN::bar, NNN::bar::baz)');
my @groups   = with-two('#| AAA~my role Box { }~#| BBB~my role Box[::T] { }~(Box, Box.^candidates[0], Box.^candidates[1], Box.WHY =:= Box.^candidates[0].WHY)');
my @anon     = with-two('(#| AAA~sub {~}, sub {~#= BBB~})');
my @subs     = with-two('#| AAA~sub one { } ; sub two { }~#= BBB~(&one, &two)');
my @attrs    = with-two('(class {~  has $.first; has $.second; #= BBB~}).^attributes.List');
my @initial  = with-two('(class {~  has $.attribute #= AAA~  #= BBB~  = 17;~}).^attributes[0]');
my @on-line  = with-two('sub six(Str $param1, Str $param2) {~#= AAA~}~(&six, |&six.signature.params)');
my @after    = with-two('sub seven(~  Str $param~)~#= AAA~{~}~&seven.signature.params[0]');
my @multis   = ('#| AAA~multi sub f { }~', '#|{AAA}~multi sub f { }~', 'multi sub f { }~#= AAA~', 'multi sub f { }~#={AAA}~').map({ |with-two("$_\(\&f, \&f.candidates[0])").map(-> $t { ($_.starts-with('#|'), |$t).List }) }).List;

my $program = 'sub said(+@w) { say "\x[1]", @w.map(-> $t { $t ~~ Bool ?? $t !! do { my $w = $t.WHY; $w.defined ?? (~($w.leading // ""), ~($w.trailing // ""), ~$w).List !! () } }).List.raku }' ~ "\n" ~ @cases.map({ "said(do \{\n{.trans('~' => "\n")}\n\});\n" }).join;
my $dir = $*TMPDIR.add("laws-why-more-$*PID"); $dir.mkdir; my $file = $dir.add('program.raku'); $file.spurt($program);
my $proc = run $*EXECUTABLE, $file.Str, :out, :err; my @said = $proc.out.slurp(:close).split("\x[1]").skip; my $errors = $proc.err.slurp(:close); note $errors.lines.head(6).join("\n") if @said != @cases; $file.unlink; $dir.rmdir;
use MONKEY-SEE-NO-EVAL;
my @whys = (^@cases).map(-> $i { my $s = @said[$i]; $s.defined ?? (EVAL $s) !! () }).List;
sub whys($i) { @whys[$i].List }
sub lead($w) { $w ~~ List && $w.elems ?? $w[0] !! '' }
sub trail($w) { $w ~~ List && $w.elems ?? $w[1] !! '' }
sub none($w) { $w ~~ List && !$w.elems }

law 'white space around the text of a comment is not part of it', @spaced, -> $i, $a, $b { my $w = whys($i)[0]; ('leading' => same-str(lead($w), $a), 'trailing' => same-str(trail($w), $b)) };
law 'any pair of brackets can hold a comment',     @brackets, -> $i { my @w = whys($i[0]); ('leading' => same-str(lead(@w[0]), 'one two'), 'trailing' => same-str(trail(@w[0]), 'three'), 'attribute' => same-str(trail(@w[1]), 'quiet')) };
law 'an empty line in a comment does no harm',     @empty, -> $i { alike(lead(whys($i[0])[0]).words.List, <foo bar>) };
law 'regexes, only subs, anonymous subs, blocks and candidates have their comments', @things, -> $k, $i, $a, $b { my $w = whys($i)[0]; ('leading' => same-str(lead($w), $a), 'trailing' => same-str(trail($w), $b), 'Str' => same-str($w ~~ List ?? $w[2] // '' !! '', "$a\n$b")) };
law 'an anonymous sub in a list, with the comment before it or inside it', @anon, -> $i, $a, $b { my @w = whys($i); ('before' => same-str(lead(@w[0]), $a), 'inside' => same-str(trail(@w[1]), $b)) };
law 'the first comment in the body of a package of any kind is its trailing one', @inside, -> $kind, $i, $a, $b { my $w = whys($i)[0]; ('leading' => same-str(lead($w), $a), 'trailing' => same-str(trail($w), $b)) };
law 'packages inside one another keep their own comments', @nested, -> $i, $a, $b { alike(whys($i).map(&trail).List, ($a, $b, "$a $b")) };
law 'a role group has the WHY of its plain role, and each role its own', @groups, -> $i, $a, $b { my @w = whys($i); ('the same' => @w[3] === True, 'group' => same-str(lead(@w[0]), $a) && same-str(lead(@w[1]), $a), 'the other' => same-str(lead(@w[2]), $b)) };
law 'of two subs on a line the leading comment is of the first, the trailing one of the last', @subs, -> $i, $a, $b { my @w = whys($i); ('first' => same-str(lead(@w[0]), $a) && trail(@w[0]) eq '', 'last' => same-str(trail(@w[1]), $b) && lead(@w[1]) eq '') };
law 'of two attributes on a line the last has the trailing comment', @attrs, -> $i, $a, $b { my @w = whys($i); ('last' => same-str(trail(@w[1]), $b), 'first' => none(@w[0])) };
law 'comments around the initialiser of an attribute are both of the attribute', @initial, -> $i, $a, $b { same-str(trail(whys($i)[0]), "$a $b") };
law 'a comment after the parameters, on their line, is of the last parameter and not of the sub', @on-line, -> $i, $a, $b { my @w = whys($i); ('sub' => none(@w[0]), 'first' => none(@w[1]), 'last' => same-str(trail(@w[2]), $a)) };
law 'a comment after the closing ) on a line of its own is not of the parameter', @after, -> $i, $a, $b { none(whys($i)[0]) };
law 'a multi has no WHY of its own, its candidate has', @multis, -> $leading, $i, $a, $b { my @w = whys($i); ('the multi' => none(@w[0]), 'the candidate' => same-str($leading ?? lead(@w[1]) !! trail(@w[1]), $a)) };

done-laws;
