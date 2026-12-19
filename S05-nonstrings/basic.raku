# Laws behind roast/S05-nonstrings/basic.t
# Not covered: matching against a stream of lines and <.isa(Dog)> against the elements of an array, which no implementation has.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

sub span($m) { $m ?? ($m.from, $m.to, ~$m) !! () }
my @reals = finite-reals(:n(30));

law 'a number matches as its string does',   @reals, -> $x {
    ('digits' => alike(span($x ~~ / \d+ /), span(~$x ~~ / \d+ /)), 'point' => alike(span($x ~~ / '.' \d+ /), span(~$x ~~ / '.' \d+ /)),
     'all' => same-str(~($x ~~ / ^ .* $ /), ~$x), '.match' => alike(span($x.match(/ \d+ $ /)), span((~$x).match(/ \d+ $ /)))) };
law 'so do other things that have a string', (True, False, 1 .. 5, 3+4i, <a b c>, 2/3, Date.new(2026, 12, 19)), -> $v {
    ('match' => alike(span($v.Str.match(/ \w+ /)), span($v ~~ Positional ?? $v.Str ~~ / \w+ / !! $v ~~ / \w+ /)), 'the whole' => $v ~~ Positional || same-str(~($v ~~ / .* /), ~$v)) };
law 'the operators on numbers see strings',  @reals, -> $x {
    ('.subst' => same-str($x.subst(/ \d /, '#', :g), (~$x).subst(/ \d /, '#', :g)), '.comb' => alike($x.comb(/ \d /).List, (~$x).comb(/ \d /).List),
     '.split' => alike($x.split(/ \D /).List, (~$x).split(/ \D /).List)) };
law 'a hyper .match matches each element',   lists-of(words-domain(:n(40)), :n(60)), -> @l {
    ('matches' => alike(@l».match(/ <[aeiou]> . /).map(&span).List, @l.map({ span(.match(/ <[aeiou]> . /)) }).List),
     'grep' => equal(@l».match(/ <[aeiou]> . /).grep(?*).elems, @l.grep(/ <[aeiou]> . /).elems)) };
law 'joined lines match as one string',      lists-of(words-domain(:n(40)), :n(60)), -> @l {
    my $s = @l.join("\n");
    @l == 0 || ('first' => so($s ~~ / ^ $(@l[0]) $$ /), 'last' => so($s ~~ / ^^ $(@l[*-1]) $ /)) };

done-laws;
