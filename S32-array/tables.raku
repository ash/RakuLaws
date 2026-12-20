# Laws behind roast/S32-array/adverbs.t, exists-adverb.t, push.t, unshift.t and kv.t
# (a list in a scalar as an index, an index below 0, several values at once, kv in a method added to List; the general
# laws are in adverb-model.raku, push-pop.raku and keys-kv-pairs.raku)
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-TYPING;

# ---- one index ----

law 'a list or an array in a scalar is one index, the number of its elements', ((7, 8, 9), (0,), (5, 5), [3, 1, 4, 1]).List, -> $l { my @a; my $n = $l.elems; @a[$l] = 101; my $long = @a.elems; my $there = @a[$l]:exists; my $value = @a[$n]; @a[$l]:delete;
    ('length' => equal($long, $n + 1), 'element' => $value === 101, 'exists' => $there === True, 'deleted' => !(@a[$n]:exists) && !(@a[$l]:exists)) };
law 'an index below 0 is an X::OutOfRange, also where :exists asks further down', (-1, -2, -10).list, -> $neg { my @a; my @b = 1, 2, 3; my &it = { my $e = exception-of($_); ('type' => $e ~~ X::OutOfRange, 'what' => same-str($e.?what // '', 'Index'), 'got' => same-str(~($e.?got // ''), ~$neg)) };
    (|it({ @a[$neg] }), |it({ @b[$neg] }), |it({ @a[$neg][0]:exists }), |it({ @b[$neg][0] })) };
law 'what is pushed to an array in a hash is there, also an assignment', <bar x 0>, -> $v { my %h = foo => []; push %h<foo>, my $x = $v; my %g = foo => []; %g<foo>.push: my $y = $v; my %n; push %n<foo>, $v; ('sub' => alike(%h<foo>, [$v]), 'method' => alike(%g<foo>, [$v]), 'a key that was not there' => alike(%n<foo>, [$v]), 'the variable' => $x eq $v && $y eq $v) };

law 'append and prepend of several values add each of them, in order', ((6, 7, 8), (1, 'a'), (2.5, 'b c', 0, Int)), -> *@v { my @a = 4, 5; my @b = 4, 5; my @c = 4, 5; my @d = 4, 5; append @a, |@v; @b.append(|@v); prepend @c, |@v; @d.prepend(|@v); my @e = 4, 5; append @e, @v[0], @v[1]; my @f = 4, 5; prepend @f, @v[0], @v[1];
    ('append' => alike(@a, [4, 5, |@v]), 'method' => alike(@b, [4, 5, |@v]), 'prepend' => alike(@c, [|@v, 4, 5]), 'its method' => alike(@d, [|@v, 4, 5]), 'two' => alike(@e, [4, 5, @v[0], @v[1]]) && alike(@f, [@v[0], @v[1], 4, 5])) };
augment class List { method laws-kv(@what) { my @a; for @what.kv -> $x { @a.push($x) }; @a.join('|') } }
law 'kv works in a method that is added to List', (<a b c>, (7,), ()), -> @l { same-str((1, 2).laws-kv(@l), (^@l).map({ "$_|@l[$_]" }).join('|')) };

done-laws;
