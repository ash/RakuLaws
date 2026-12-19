# Laws behind roast/S05-modifier/global.t, overlapping.t, exhaustive.t, counted.t, counted-match.t, repetition.t,
# repetition-exhaustive.t, continue.t and pos.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use MONKEY-SEE-NO-EVAL;
use Test::Laws;

my @ab = (^150).map({ (^rnd(10)).map({ <a b c>[rnd(3)] }).join }).eager;
my @patterns = rx/ a /, rx/ b+ /, rx/ a . /, rx/ <[ab]>+? c /, rx/ [ ab || b ] /, rx/ . /, rx/ a* /;
my @cases = (^250).map({ my $i = rnd(+@patterns); ($i, one-of(@ab)) }).eager;
my @counted = (^250).map({ my $i = rnd(+@patterns); ($i, one-of(@ab), 1 + rnd(5)) }).eager;
sub span($m) { $m ?? ($m.from, $m.to) !! () }
sub spans(@m) { @m.map({ (.from, .to) }).List }

# :g :ov :ex
law ':g finds the matches one after the other', @cases, -> $pattern, $s {
    my $r = @patterns[$pattern];
    my @want; my $at = 0;
    while $at <= $s.chars && (my $m = $s.match($r, :c($at))) { @want.push: span($m); $at = $m.to == $m.from ?? $m.to + 1 !! $m.to }
    alike(spans($s.match($r, :g)), @want.List) };
law 'the matches of :g do not overlap',       @cases, -> $pattern, $s { [<=] $s.match(@patterns[$pattern], :g).map({ |(.from, .to) }) };
law 'the first match of :g, :ov and :ex is the match without them', @cases, -> $pattern, $s {
    my $r = @patterns[$pattern]; my $want = span($s.match($r));
    (':g' => alike(span($s.match($r, :g).head), $want), ':ov' => alike(span($s.match($r, :ov).head), $want), ':ex' => alike(span($s.match($r, :ex).head), $want)) };
law ':ov finds one match at each place where there is one', @cases, -> $pattern, $s {
    my $r = @patterns[$pattern];
    alike(spans($s.match($r, :ov)), (0 .. $s.chars).map({ my $m = $s.match($r, :pos($_)); $m ?? (span($m),).Slip !! Empty }).List) };
law ':ex has every match of :ov, and :ov one for each place of :ex', @cases, -> $pattern, $s {
    my $r = @patterns[$pattern]; my @ex = spans($s.match($r, :ex)); my @ov = spans($s.match($r, :ov));
    ('in' => !@ov.first(-> $o { !@ex.first(* eqv $o) }), 'places' => alike(@ex.map(*[0]).squish.List, @ov.map(*[0]).List)) };
law ':ov of a literal finds it wherever .indices does', pairs-of(@ab, <a b aa ab aba bb>.list), -> $s, $t {
    ('ov' => alike($s.match(/ $t /, :ov).map(*.from).List, $s.indices($t, :overlap).List), 'g' => alike($s.match(/ $t /, :g).map(*.from).List, $s.indices($t).List)) };
law ':ex of .+ finds every piece of a string', (0 .. 7).list, -> $n {
    my @m = ('abcdefg'.substr(0, $n)).match(/ .+ /, :ex);
    ('count' => equal(+@m, $n * ($n + 1) div 2), 'all different' => equal(@m.map(~*).unique.elems, +@m)) };
law 'no match at all is an empty list with :g, :ov and :ex', @ab, -> $s {
    [&&] ($s.match(/ z /, :g), $s.match(/ z /, :ov), $s.match(/ z /, :ex)).map({ $_ ~~ Positional && .elems == 0 }) };
law 'the long names are the short ones',      @cases, -> $pattern, $s {
    my $r = @patterns[$pattern];
    (':global' => alike(spans($s.match($r, :global)), spans($s.match($r, :g))), ':overlap' => alike(spans($s.match($r, :overlap)), spans($s.match($r, :ov))),
     ':exhaustive' => alike(spans($s.match($r, :exhaustive)), spans($s.match($r, :ex)))) };
law 'm: and .match take the same modifiers',  @ab, -> $s {
    (':g' => alike(spans($s ~~ m:g/ a . /), spans($s.match(/ a . /, :g))), ':ov' => alike(spans($s ~~ m:ov/ a . /), spans($s.match(/ a . /, :ov))),
     ':ex' => alike(spans($s ~~ m:ex/ a .+ /), spans($s.match(/ a .+ /, :ex)))) };

# :nth
law ':nth(n) is the nth match of :g, and no match past the last', @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my $m = $s.match($r, :nth($n)); my @all = $s.match($r, :g);
    $n <= @all ?? ($m ~~ Match && alike(span($m), span(@all[$n - 1]))) !! (!$m.defined || 'undefined' => same-str($m.raku, 'Nil')) };
law ':nth with a list or a range picks those', @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @all = $s.match($r, :g);
    ('list' => alike(spans($s.match($r, :nth($n, $n + 2))), spans(@all[$n - 1, $n + 1].grep(*.defined))), 'range' => alike(spans($s.match($r, :nth($n .. $n + 1))), spans(@all[$n - 1, $n].grep(*.defined))),
     'to the end' => alike(spans($s.match($r, :nth($n .. *))), spans(@all.skip($n - 1)))) };
law ':nth(* - k) counts from the end',        @counted.grep({ .[0] < 4 }).eager, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @all = $s.match($r, :g);
    $n > @all || alike(span($s.match($r, :nth(* - $n + 1))), span(@all[* - $n])) };
law ':st, :nd, :rd and :th are :nth',         @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my $want = span($s.match($r, :nth($n)));
    ('st' => alike(span($s.match($r, :st($n))), $want), 'nd' => alike(span($s.match($r, :nd($n))), $want),
     'rd' => alike(span($s.match($r, :rd($n))), $want), 'th' => alike(span($s.match($r, :th($n))), $want)) };
law ':nth below 1, or going back, is an error', (0, -1, -7, (2, 1), (3, 3 - 4), (2, 0, 4)), -> $n {
    throws-a({ 'abacadaeaf'.match(/ a . /, :nth($n)).map(~*).eager }) };
law 'm:Nth is :nth(N)',                       (1 .. 6).list, -> $n {
    my $s = 'f fo foo fooo foooo fooooo';
    my $want = $s.match(/ fo+ /, :nth($n)); $want = $want ?? ~$want !! 'none';
    my @got = <st nd rd th>.map({ EVAL "my \$m = \$s ~~ m:$n$_/ fo+ /; \$m ?? ~\$m !! 'none'" });
    alike(@got.List, ($want xx 4).List) };

# :x
law ':x(n) is the first n matches, or none if there are fewer', @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @all = $s.match($r, :g);
    alike(spans($s.match($r, :x($n))), $n <= @all ?? spans(@all.head($n)) !! ()) };
law ':x(a..b) is up to b matches, or none if there are fewer than a', @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @all = $s.match($r, :g);
    ('n..n+2' => alike(spans($s.match($r, :x($n .. $n + 2))), $n <= @all ?? spans(@all.head($n + 2)) !! ()), ':x(*)' => alike(spans($s.match($r, :x(*))), spans(@all))) };
law ':x with :nth takes that many of those',  @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @odd = $s.match($r, :nth(1, 3, 5, 7, 9));
    alike(spans($s.match($r, :nth(1, 3, 5, 7, 9), :x($n))), $n <= @odd ?? spans(@odd.head($n)) !! ()) };
law ':x with :ov takes that many of those',   @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @all = $s.match($r, :ov);
    alike(spans($s.match($r, :ov, :x($n))), $n <= @all ?? spans(@all.head($n)) !! ()) };
law ':x with :ex takes that many of those',   @counted, -> $pattern, $s, $n {
    my $r = @patterns[$pattern]; my @all = $s.match($r, :ex);
    alike(spans($s.match($r, :ex, :x($n))), $n <= @all ?? spans(@all.head($n)) !! ()) };

# :pos and :c
my @at = (^250).map({ my $s = one-of(@ab); (rnd(+@patterns), $s, rnd($s.chars + 1)) }).eager;
law ':pos(p) matches at p or not at all',     @at, -> $pattern, $s, $p {
    my $m = $s.match(@patterns[$pattern], :pos($p));
    ('place' => !$m || equal($m.from, $p), 'as the rest of the string' => alike($m ?? $m.to - $p !! Nil, $s.substr($p).match(@patterns[$pattern], :pos(0)).&{ $_ ?? .to !! Nil })) };
law ':c(p) is the first place from p on where :pos matches', @at, -> $pattern, $s, $p {
    my $r = @patterns[$pattern]; my $m = $s.match($r, :c($p));
    my $want = ($p .. $s.chars).map({ $s.match($r, :pos($_)) }).first(?*);
    ($m ?? $want && alike(span($m), span($want)) !! !$want) && alike(span($s.match($r, :continue($p))), span($m)) };
law ':c(p) with :g finds the matches from p on', @at, -> $pattern, $s, $p {
    my $r = @patterns[$pattern];
    alike(spans($s.match($r, :c($p), :g)), $s.substr($p).match($r, :g).map({ (.from + $p, .to + $p) }).List) };
law ':pos(p) with :g finds the matches from p on, if there is one at p', @at, -> $pattern, $s, $p {
    my $r = @patterns[$pattern];
    alike(spans($s.match($r, :pos($p), :g)), $s.match($r, :pos($p)) ?? spans($s.match($r, :c($p), :g)) !! ()) };
law 'm:c goes on from the last match',        @ab, -> $s {
    my $/ = Nil; my @found;
    while $s ~~ m:c/ a . / { @found.push: span($/) }
    alike(@found.List, spans($s.match(/ a . /, :g))) };
law 'm:p goes on only where the last match ended', @ab, -> $s {
    my $/ = Nil; my $n = 0;
    $n++ while $s ~~ m:p/ <[ab]> /;
    equal($n, $s.comb.first('c', :k) // $s.chars) };
law ':as(Str) gives the texts',               @cases, -> $pattern, $s {
    my $r = @patterns[$pattern];
    alike($s.match($r, :g, :as(Str)).List, $s.match($r, :g).map(~*).List) };
law '.comb gives them too, and .split what is between', @cases.grep({ .[0] < 6 }).eager, -> $pattern, $s {
    my $r = @patterns[$pattern]; my @m = $s.match($r, :g);
    ('comb' => alike($s.comb($r).List, @m.map(~*).List), 'split' => same-str(roundrobin($s.split($r), @m.map(~*)).flat.join, $s)) };

done-laws;
