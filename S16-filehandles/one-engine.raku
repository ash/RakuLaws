# Laws behind roast/S16-filehandles/filetest.t: the file tests :M, :C and :A, how old a file is, in days: since its content
# was modified, since it was changed, since it was read. Counted from the start of the program, as in the test.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;

my $file = $*TMPDIR.add("laws-S16-age-$*PID"); $file.spurt('x'); END { $file.unlink }
my %ask = M => { $^p ~~ :M }, C => { $^p ~~ :C }, A => { $^p ~~ :A };
my %time = M => { $^p.modified }, C => { $^p.changed }, A => { $^p.accessed };
law 'a file that is younger than the program has an age below 0', <M C A>, -> $t { my $age = %ask{$t}($file); $age ~~ Real && $age !~~ Bool && $age < 0 };
law 'one that was there before has the age that its time gives, in days', (<M C A> X ($*EXECUTABLE, $*PROGRAM.absolute.IO)).map(*.List).List, -> $t, $p { my $age = %ask{$t}($p); $age ~~ Real && $age !~~ Bool && ($t eq 'A' || $age > 0) && near($age, ($*INIT-INSTANT - %time{$t}($p)) / 86400, :tol(0.001)) };
law 'a file that is not there has none', <M C A>, -> $t { !%ask{$t}($*TMPDIR.add("laws-S16-none-$*PID")) };

done-laws;
