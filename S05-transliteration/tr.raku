# Laws behind roast/S05-transliteration/trans-tr-lowercase-operator.t and trans-TR-operator.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @ab = (^150).map({ (^rnd(12)).map({ <a b c d e>[rnd(5)] }).join }).eager;
my @texts = strings(:n(80));

# One for each combination of adverbs: the operator, and .trans with the same.
my @forms =
    ('plain', -> $_ is rw { tr/a..c/x..z/ }, -> $_ { TR/a..c/x..z/ }, -> $_ { .trans('a..c' => 'x..z') }), ('short', -> $_ is rw { tr/abcd/xy/ }, -> $_ { TR/abcd/xy/ }, -> $_ { .trans('abcd' => 'xy') }),
    (':d', -> $_ is rw { tr:d/abc/x/ }, -> $_ { TR:d/abc/x/ }, -> $_ { .trans('abc' => 'x', :d) }), (':c', -> $_ is rw { tr:c/ab/x/ }, -> $_ { TR:c/ab/x/ }, -> $_ { .trans('ab' => 'x', :c) }),
    (':s', -> $_ is rw { tr:s/abc/x/ }, -> $_ { TR:s/abc/x/ }, -> $_ { .trans('abc' => 'x', :s) }), (':d:c', -> $_ is rw { tr:d:c/ab// }, -> $_ { TR:d:c/ab// }, -> $_ { .trans('ab' => '', :d, :c) }),
    (':c:s', -> $_ is rw { tr:c:s/ab/x/ }, -> $_ { TR:c:s/ab/x/ }, -> $_ { .trans('ab' => 'x', :c, :s) }), (':delete', -> $_ is rw { tr:delete/abc/x/ }, -> $_ { TR:delete/abc/x/ }, -> $_ { .trans('abc' => 'x', :d) }),
    (':complement', -> $_ is rw { tr:complement/ab/x/ }, -> $_ { TR:complement/ab/x/ }, -> $_ { .trans('ab' => 'x', :c) }), (':squash', -> $_ is rw { tr:squash/abc/x/ }, -> $_ { TR:squash/abc/x/ }, -> $_ { .trans('abc' => 'x', :s) });
my @cases = (^400).map({ (rnd(+@forms), rnd(4) ?? one-of(@ab) !! one-of(@texts)) }).eager;

law 'tr/// changes $_ as .trans does',          @cases, -> $form, $s {
    my ($name, $tr, $TR, $trans) = @forms[$form].list;
    my $v = $s;
    $tr($v);
    ($name => same-str($v, $trans($s)),) };
law 'TR/// gives what .trans does and leaves $_ alone', @cases, -> $form, $s {
    my ($name, $tr, $TR, $trans) = @forms[$form].list;
    my $v = $s;
    my $got = $TR($v);
    (($name => same-str($got, $trans($s))), ('left alone' => same-str($v, $s))) };

# What tr/// returns.
law 'tr/// returns the string before and after', @ab, -> $s {
    my $v = $s; my $d = $v ~~ tr/abc/xyz/;
    ('before' => same-str($d.before, $s), 'after' => same-str($d.after, $v), 'Str' => same-str(~$d, $v), 'changed' => same-str($v, $s.trans('abc' => 'xyz')),
     'type' => $d ~~ StrDistance) };
law 'and as a number how many characters it changed', @ab, -> $s {
    my $v = $s; my $d = $v ~~ tr/abc/xyz/;
    ('number' => equal(+$d, $s.comb(/ <[abc]> /).elems), 'an Int' => +$d ~~ Int) };
law 'TR/// works where $_ cannot change, tr/// does not', @ab.grep(*.contains('a')).head(30).eager, -> $s {
    ('TR' => same-str(do { my sub f($_) { TR/a/b/ }; f($s) }, $s.trans('a' => 'b')), 'tr' => throws-a({ my sub f($_) { tr/a/b/ }; f($s) })) };
law 'tr[][] and tr||| are tr///',               @texts, -> $s {
    my ($a, $b, $c) = $s xx 3;
    $a ~~ tr/a..z/A..Z/; $b ~~ tr[a..z][A..Z]; $c ~~ tr|a..z|A..Z|;
    ('[ ]' => same-str($b, $a), '| |' => same-str($c, $a)) };
law 'an escape in tr/// is the character',      (^60).map({ (^rnd(8)).map({ ('a', '\\', '/', "\t", ' ', '$')[rnd(6)] }).join }).eager, -> $s {
    my ($a, $b, $c) = $s xx 3;
    $a ~~ tr/\\/x/; $b ~~ tr/\//x/; $c ~~ tr/\t/x/;
    ('\\\\' => same-str($a, $s.comb.map({ $_ eq '\\' ?? 'x' !! $_ }).join), '\/' => same-str($b, $s.comb.map({ $_ eq '/' ?? 'x' !! $_ }).join), '\t' => same-str($c, $s.comb.map({ $_ eq "\t" ?? 'x' !! $_ }).join)) };

# The operators with every adverb, against a model of them.
sub modelled($s, $from, $to, :$d, :$c, :$s1) {
    my @from = $from.comb; my @to = $to.comb; my @out; my $last;
    for $s.comb -> $x {
        my $i = @from.first($x, :k); my $hit = $c ?? !$i.defined !! $i.defined;
        my $new = !$hit ?? $x !! $c ?? (@to[0] // '') !! $i < @to ?? @to[$i] !! $d || !@to ?? '' !! @to[$i % @to];
        next if $hit && $s1 && $last.defined && $last eq $new;
        @out.push: $new; $last = $hit ?? $new !! Str;
    }
    @out.join
}
my @every = (':d', -> $_ is rw { tr:d/eox/E/ }, -> $_ { TR:d/eox/E/ }, 'eox', 'E', { :d }), (':delete', -> $_ is rw { tr:delete/eow/EO/ }, -> $_ { TR:delete/eow/EO/ }, 'eow', 'EO', { :d }), (':c', -> $_ is rw { tr:c/ew/E/ }, -> $_ { TR:c/ew/E/ }, 'ew', 'E', { :c }), (':complement', -> $_ is rw { tr:complement/ew/E/ }, -> $_ { TR:complement/ew/E/ }, 'ew', 'E', { :c }),
    (':s', -> $_ is rw { tr:s/ew/E/ }, -> $_ { TR:s/ew/E/ }, 'ew', 'E', { :s1 }), (':squash', -> $_ is rw { tr:squash/ewZ/EWXY/ }, -> $_ { TR:squash/ewZ/EWXY/ }, 'ewZ', 'EWXY', { :s1 }), (':d:c', -> $_ is rw { tr:d:c/ewZ// }, -> $_ { TR:d:c/ewZ// }, 'ewZ', '', { :d, :c }),
    (':d:s', -> $_ is rw { tr:d:s/ewZ/EWXY/ }, -> $_ { TR:d:s/ewZ/EWXY/ }, 'ewZ', 'EWXY', { :d, :s1 }), (':c:s', -> $_ is rw { tr:c:s/owZ/E/ }, -> $_ { TR:c:s/owZ/E/ }, 'owZ', 'E', { :c, :s1 }), (':d:c:s', -> $_ is rw { tr:d:c:s/ewZ// }, -> $_ { TR:d:c:s/ewZ// }, 'ewZ', '', { :d, :c, :s1 }), ('no adverb', -> $_ is rw { tr/ewo/EW/ }, -> $_ { TR/ewo/EW/ }, 'ewo', 'EW', {}), ('tr/eox/EOX/', -> $_ is rw { tr/eox/EOX/ }, -> $_ { TR/eox/EOX/ }, 'eox', 'EOX', {});
my @meows = (|<meows meeeeooowwweeees>, '', |(^30).map({ (^rnd(9)).map({ <m e o w s E>[rnd(6)] x 1 + rnd(3) }).join })).eager;
law 'with every adverb tr/// returns the string before and after, and TR/// the string after', (|pairs-of((^@every).list, @meows, :n(250)), |((^@every).list X @meows.head(2)).map(*.List)).List, -> $k, $s { my ($name, $tr, $TR, $from, $to, %adverbs) := @every[$k].list; my $want = modelled($s, $from, $to, |%adverbs); my $v = $s; my $r = $tr($v); my $w = $s; my $t = $TR($w);
    ($name => same-str($v, $want), 'returned' => alike($r, StrDistance.new(:before($s), :after($want))), 'TR' => same-str($t, $want), 'TR leaves it alone' => same-str($w, $s), 'TR on a $_ that could change' => (-> $_ is copy { my $x = TR/eox/EOX/; same-str($x, modelled($s, 'eox', 'EOX')) && same-str($_, $s) })($s)) };
law 'y/// is refused by name', ('$_ = "axbycz"; y/abc/def/', 'my $s = "a"; $s ~~ y/a/b/', 'y/a..z/b..y/'), -> $code { use MONKEY-SEE-NO-EVAL; throws-a({ EVAL $code }, X::Obsolete) };

done-laws;
