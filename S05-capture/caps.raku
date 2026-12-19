# Laws behind roast/S05-capture/caps.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

# Things joined by separators, and the matches that take them apart.
my @lists = lists-of(<a b c xy zz>.list, :n(120), :max(6));
my @filled = @lists.grep(*.elems).eager;
sub show-caps(@pairs) { @pairs.map({ .key ~ ':' ~ .value }).join('|') }

law '.caps of a separated list: items and separators in turn', @filled, -> @l {
    my $m = @l.join(',') ~~ / ^ (\w+)+ % (',') $ /;
    same-str(show-caps($m.caps), @l.map({ "0:$_" }).join('|1:,|')) };
law '.caps with %% has the last separator too', @filled, -> @l {
    my $m = @l.map(* ~ ',').join ~~ / ^ (\w+)+ %% (',') $ /;
    same-str(show-caps($m.caps), @l.map({ "0:$_|1:," }).join('|')) };
law '.chunks joined is the match', @lists, -> @l {
    my $m = '<' ~ @l.join(', ') ~ '>' ~~ / '<' [ (\w) <alpha>? ]* % ', ' '>' /;
    same-str($m.chunks.map(*.value).join, ~$m) };
law '.chunks without the ~ ones is .caps', @lists, -> @l {
    my $m = '<' ~ @l.join(', ') ~ '>' ~~ / '<' [ (\w) <alpha>? ]* % ', ' '>' /;
    same-str(show-caps($m.chunks.grep(*.key ne '~').eager), show-caps($m.caps)) };
law '.caps and .chunks come in the order of the text', @lists, -> @l {
    my $m = '<' ~ @l.join(', ') ~ '>' ~~ / '<' [ (\w) <alpha>? ]* % ', ' '>' /;
    ('caps' => [<=]($m.caps.map(*.value.from)), 'no two overlap' => [<=]($m.caps.map({ |(.value.from, .value.to) })),
     'chunks' => alike($m.chunks.grep(*.key ne '~').map(*.value.from).List, $m.caps.map(*.value.from).List)) };
law '.caps holds each capture of .list and .hash', @filled, -> @l {
    my $m = @l.join(' ') ~~ / ^ [ (\w) <alpha>? ]+ % ' ' $ /;
    ('numbered' => equal($m.caps.grep(*.key eq '0').elems, $m[0].elems), 'named' => equal($m.caps.grep(*.key eq 'alpha').elems, $m<alpha>.elems),
     'no more' => equal($m.caps.elems, $m[0].elems + $m<alpha>.elems)) };
law '.caps and .chunks hold pairs of a name and a match', @filled, -> @l {
    my $m = @l.join(' ') ~~ / ^ [ (\w) <alpha>? ]+ % ' ' $ /;
    ('pairs' => so($m.caps.all ~~ Pair), 'matches' => so($m.caps.map(*.value).all ~~ Match), 'chunks' => so($m.chunks.all ~~ Pair)) };
law 'a match without captures has no .caps and one chunk', words-domain(:n(40)), -> $w {
    my $m = $w ~~ / .+ /;
    ('caps' => equal($m.caps.elems, 0), 'chunks' => same-str(show-caps($m.chunks), "~:$w")) };

# A block inside a pattern sees only the captures that are left after backtracking.
law 'a block sees the repetitions count down as they are given back', (1 .. 9).list, -> $n {
    my @seen; my @named; my @caps;
    'a' x $n ~~ / ^ (a)+ { @seen.push: $0.elems } $<l>=(a)* <!> /;
    'a' x $n ~~ / ^ $<l>=(a)+ { @named.push: $<l>.elems } b /;
    'a' x $n ~~ / ^ (a)+ { @caps.push: $/.caps.elems } b /;
    ('numbered' => alike(@seen.unique.List, (1 .. $n).reverse.List), 'named' => alike(@named.List, (1 .. $n).reverse.List),
     '.caps' => alike(@caps.List, (1 .. $n).reverse.List)) };
law 'an assertion can ask for a number of repetitions', pairs-of((1 .. 9).list, (1 .. 9).list, :n(60)), -> $n, $k {
    my $m = 'a' x $n ~~ / ^ (a)+ <?{ $0.elems == $k }> /;
    $k <= $n ?? ($m && equal($m.chars, $k)) !! !$m };

done-laws;
