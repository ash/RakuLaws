# Laws behind roast/S03-smartmatch/any-callable.t, any-sub.t and any-method.t
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my @i = (-30 .. 30).list;
my @s = strings(:n(60));
my @any = 0, 1, -1, 2.5, 'a', '', '0', Int, True, False, (1, 2), [], 'abc';
sub is-even($n) { $n %% 2 }
sub length($s)  { $s.chars }
sub always      { True }
my @tests = (* > 3, * %% 2, *.is-prime, { $_ < 0 }, -> $x { $x * $x == 16 }, &is-even, *.abs, { 0 }, { 'yes' }, { '' });

law 'x ~~ &f is the truth of f(x)',          pairs-of(@i, @tests), -> $x, &f { same($x ~~ &f, ?f($x)) };
law 'x ~~ { block } is the truth of the block with x as its topic', @i, -> $x { same($x ~~ { $_ > 3 }, $x > 3) && same($x ~~ { .abs == 5 }, $x.abs == 5) && same($x ~~ { $^n %% 3 }, $x %% 3) };
law 'x ~~ a Whatever expression is the expression of x', @i, -> $x { my &w = * > 3; my &v = * * 2 == 10; my &u = *.is-prime; same($x ~~ &w, $x > 3) && same($x ~~ &v, $x * 2 == 10) && same($x ~~ &u, $x.is-prime) };
law 'the answer is a Bool, whatever the function returns', pairs-of(@any, ({ 1 }, { 0 }, { 'a' }, { '' }, { Int }, { [] }, { [0] }, { $_ })), -> $x, &f { ($x ~~ &f) ~~ Bool && same($x ~~ &f, ?f($x)) };
law 'x !~~ &f is the negation',              pairs-of(@i, @tests), -> $x, &f { same($x !~~ &f, !f($x)) };
law 'a named sub of one argument is called with the value', pairs-of(@i, @s), -> $x, $s { same($x ~~ &is-even, $x %% 2) && same($s ~~ &length, $s.chars > 0) && same($s ~~ &uc, $s.chars > 0) && same($x ~~ &abs, $x != 0) };
law 'a sub of no arguments is called with none', @any, -> $x { my $n = 0; my &none = sub () { $n++; True }; my &no = sub () { False }; same($x ~~ &none, True) && same($x ~~ &no, False) && $n == 1 && same($x ~~ &always, True) };
law 'grep, first and when use the same test', lists-of(@i, :n(60)), -> @l { my &f = * %% 3; alike(@l.grep(&f).List, @l.grep({ $_ ~~ &f }).List) && same(@l.first(&f), @l.first({ $_ %% 3 }))
    && alike(@l.map({ do given $_ { when &f { 1 }; default { 0 } } }).List, @l.map({ $_ %% 3 ?? 1 !! 0 }).List) };
law 'a Callable matches the Callable types, not what it would return', @tests, -> &f { &f ~~ Callable && &f ~~ Code && same(&f ~~ Sub, ?&f.^isa(Sub)) && same(&f ~~ Block, ?&f.^isa(Block)) };

# x ~~ .method
law 'x ~~ .method with a Bool method is the method', @i, -> $x { same($x ~~ .is-prime, $x.is-prime) && same($x ~~ .so, ?$x) && same($x ~~ .defined, True) && same($x ~~ .not, !$x) && same($x ~~ .Bool, ?$x) };
law 'x ~~ .method with another result matches x against the result', pairs-of(@i, @s), -> $x, $s { same($x ~~ .abs, $x >= 0) && same($x ~~ .Str, True) && same($s ~~ .uc, $s eq $s.uc) && same($s ~~ .chars, $s ~~ $s.chars) && same($x ~~ .succ, False) };
law 'x ~~ .method chains and takes arguments', @s, -> $s { same($s ~~ .uc.lc, $s eq $s.uc.lc) && same($s ~~ .starts-with('a'), $s.starts-with('a')) && same($s ~~ .contains(' '), $s.contains(' ')) && same($s ~~ .chars.is-prime, $s.chars.is-prime) };
law 'x ~~ :method is the truth of the method, :!method its negation', @i, -> $x { same($x ~~ :is-prime, $x.is-prime) && same($x ~~ :!is-prime, !$x.is-prime) && same($x ~~ :so, ?$x) && same($x ~~ :!so, !$x) };
law 'x ~~ (method => value) compares the truth of the result with the truth of the value', pairs-of(@i, (0, 1, 5, '', 'a', Int, True, False)), -> $x, $v {
    same($x ~~ (abs => $v), ?$x.abs === ?$v) && same($x ~~ (is-prime => $v), $x.is-prime === ?$v) && same($x ~~ (Str => $v), ?$v) && same($x !~~ (abs => $v), ?$x.abs !=== ?$v) };
law 'a Pair with a key that is no method of the value throws', @i, -> $x { !defined(try { $x ~~ (no-such-method => 1) }) && $! ~~ X::Method::NotFound };

done-laws;
