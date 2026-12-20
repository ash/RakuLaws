# Laws behind roast/S12-methods/{indirect_notation,syntax}.t: a method call through a list of candidates, $o.@c, with
# its forms .?, .+ and .*, and arguments on both sides of the colon, $o.m(1): 2, 3.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my class T3 { has $.x; has $.y; has $.called is rw = 0 }
my %m = one => method { self.called++; "{self.x}|{self.y}" }, next => method { self.called++; nextsame }, call => method { self.called++; callsame }, two => method { self.called++; "{self.x}~{self.y}" };
my @lists = (<one next two>, 'p|q', 1), (<next two>, 'p~q', 2), (<call next two>, 'p~q', 3), (<call call one two>, 'p|q', 3), (<two>, 'p~q', 1);
law '$o.@c calls the first of the list, and nextsame and callsame go on to the one after it', @lists, -> @names, $want, $count { my @c = %m{@names}; my $o = T3.new(:x<p>, :y<q>); my $r = EVAL '$o.@c()'; my $n = $o.called; my $again = EVAL '$o.@c'; ('()' => alike(($r, $n), ($want, $count)), 'without ()' => alike($again, $want)) };
my sub candidates { EVAL 'my class T4 { has $.called is rw = 0; multi method m(Int $x) { $!called++; "m-Int" }; multi method m(Num(Real) $x) { $!called++; "m-Num" }; multi method n(Int $x) { $!called++; "n-Int" }; multi method n(Num(Real) $x) { $!called++; "n-Num" } }; (T4.new, (T4.^lookup("m"), T4.^lookup("n")))' }
law '.*@c and .+@c call every candidate that takes the arguments', ((('.*', '.+') X ((3.4, 'm-Num n-Num'), (3, 'm-Int m-Num n-Int n-Num'))).map({ (.[0], |.[1]) })).List, -> $how, $arg, $want { my ($o, $l) := candidates(); my @c = @$l; my $r = EVAL "\$o{$how}\@c(\$arg)"; alike(($r.sort.join(' '), $o.called), ($want, $want.words.elems)) };
law '.?@c calls the first of them', ((3.4, 'm-Num'), (3, 'm-Int')), -> $arg, $want { my ($o, $l) := candidates(); my @c = @$l; alike(((EVAL '$o.?@c($arg)'), $o.called), ($want, 1)) };
law 'when none takes them .? and .* give nothing and .+ dies', ('', '[]'), -> $args { my ($o, $l) := candidates(); my @c = @$l; ('.?' => !(EVAL "\$o.?\@c($args)").defined, '.*' => (EVAL "\$o.*\@c($args)").elems == 0, '.+' => ?(throws-a { EVAL "\$o.+\@c($args)" })) };
my class Doit { multi method doit { 'empty' }; multi method doit($a, $b, *@r) { "a:$a|b:{$b}!" ~ @r.join('!') } }
law '$o.m(1): 2, 3 is $o.m(1, 2, 3)', (('(1)', '2, 3'), ('(1, 2)', '3'), ('\\  (1, 2)', '3'), ('(1)', '2'), ('()', '1, 2, 3, 4')), -> $in, $after { my $o = Doit.new; my $all = ($in.subst(/<-[\d,\s]>/, '', :g).trim, $after).grep(*.chars).join(', '); same-str((EVAL "(\$o.doit$in: $after)"), (EVAL "\$o.doit($all)")) };

done-laws;
