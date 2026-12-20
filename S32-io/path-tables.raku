# Laws behind the tables of roast/S32-io/io-spec-unix.t, io-spec-win.t, io-spec-cygwin.t, io-spec-qnx.t, and of io-path-unix.t, io-path-win.t, io-path-cygwin.t.
# The other files of this section say what holds of any path; here are the very paths Roast asks about, each with its answer.
use lib $*PROGRAM.parent(2).add('lib').Str;
use Test::Laws;
use MONKEY-SEE-NO-EVAL;

my (\SU, \SW, \SC, \SQ) = IO::Spec::Unix, IO::Spec::Win32, IO::Spec::Cygwin, IO::Spec::QNX;
# Roast's tables are lists of an argument (or a list of arguments) and an answer, or of pairs.
sub rows-of(*@t is raw) { my @l = @t.map({ $_ ~~ Pair ?? (.key, .value).Slip !! $_ }); @l.rotor(2).map({ (.[0], .[1]) }).List }
sub ask($spec, $how, $in) { $in ~~ Capture ?? $spec."$how"(|$in) !! $spec."$how"(|@($in)) }

# ---- Unix ----

law 'Unix canonpath', rows-of('a/b/c' => 'a/b/c', '//a//b//' => '/a/b', 'a/../../b/c' => 'a/../../b/c', '/.' => '/', '/./' => '/', '/a/./' => '/a', '/a/.' => '/a', '/../../' => '/',
    '/../..' => '/', '/..' => '/', 'a\\\\b' => 'a\\\\b', '' => '', '0' => '0', '///../../..//./././a//b/.././c/././' => '/a/b/../c'),
    -> $in, $out { same-str(~ask(SU, 'canonpath', $in), ~$out) };
law 'Unix canonpath(:parent)', rows-of("foo/bar/.." => "foo", "foo/bar/baz/../.." => "foo", "/foo/.." => "/", "foo/.." => '.', "foo/../bar/../baz" => "baz",
    "foo/../../bar" => "../bar", "../../.." => "../../..", "/../../.." => "/", "/foo/../.." => "/", "0" => "0", '' => '', "//../..usr/bin/../foo/.///ef" => "/..usr/foo/ef",
    '///../../..//./././a//b/.././c/././' => '/a/c'),
    -> $in, $out { same-str(SU.canonpath($in, :parent), $out) };
law 'Unix catdir', rows-of(\(), '', \(''), '/', \('/'), '/', \('','d1','d2','d3',''), '/d1/d2/d3', \('d1','d2','d3',''), 'd1/d2/d3', \('','d1','d2','d3'), '/d1/d2/d3',
    \('d1','d2','d3'), 'd1/d2/d3', \('/','d2/d3'), '/d2/d3'),
    -> $in, $out { same-str(~ask(SU, 'catdir', $in), ~$out) };
law 'Unix catfile', rows-of(\('a','b','c'), 'a/b/c', \('a','b','./c'), 'a/b/c', \('./a','b','c'), 'a/b/c', \('c'), 'c', \('./c'), 'c'),
    -> $in, $out { same-str(~ask(SU, 'catfile', $in), ~$out) };
law 'Unix catpath', rows-of(\('','','file'), 'file', \('','/d1/d2/d3/',''), '/d1/d2/d3/', \('','d1/d2/d3/',''), 'd1/d2/d3/', \('','/d1/d2/d3/.',''), '/d1/d2/d3/.',
    \('','/d1/d2/d3/..',''), '/d1/d2/d3/..', \('','/d1/d2/d3/','.file'), '/d1/d2/d3/.file', \('','d1/d2/d3/','file'), 'd1/d2/d3/file', \('','/../../d1/',''), '/../../d1/',
    \('','/././d1/',''), '/././d1/', \('d1','d2/d3/',''), 'd2/d3/', \('d1','d2','d3/'), 'd2/d3/'),
    -> $in, $out { same-str(~ask(SU, 'catpath', $in), ~$out) };
law 'Unix abs2rel', rows-of(\('/t1/t2/t3','/t1/t2/t3'), '.', \('/t1/t2/t4','/t1/t2/t3'), '../t4', \('/t1/t2','/t1/t2/t3'), '..', \('/t1/t2/t3/t4','/t1/t2/t3'), 't4',
    \('/t4/t5/t6','/t1/t2/t3'), '../../../t4/t5/t6', \('/','/t1/t2/t3'), '../../..', \('///','/t1/t2/t3'), '../../..', \('/.','/t1/t2/t3'), '../../..', \('/./','/t1/t2/t3'),
    '../../..', \('/t1/t2/t3', '/'), 't1/t2/t3', \('/t1/t2/t3', '/t1'), 't2/t3', \('t1/t2/t3', 't1'), 't2/t3', \('t1/t2/t3', 't4'), '../t1/t2/t3'),
    -> $in, $out { same-str(~ask(SU, 'abs2rel', $in), ~$out) };
law 'Unix rel2abs', rows-of(\('t4','/t1/t2/t3'), '/t1/t2/t3/t4', \('t4/t5','/t1/t2/t3'), '/t1/t2/t3/t4/t5', \('.','/t1/t2/t3'), '/t1/t2/t3', \('..','/t1/t2/t3'), '/t1/t2/t3/..',
    \('../t4','/t1/t2/t3'), '/t1/t2/t3/../t4', \('/t1','/t1/t2/t3'), '/t1'),
    -> $in, $out { same-str(~ask(SU, 'rel2abs', $in), ~$out) };
law 'Unix splitdir', rows-of('' => '', '/d1/d2/d3/' => ('', 'd1', 'd2', 'd3', ''), 'd1/d2/d3/' => ('d1', 'd2', 'd3', ''), '/d1/d2/d3' => ('', 'd1', 'd2', 'd3'), 'd1/d2/d3' => ('d1', 'd2', 'd3')),
    -> $in, $out { same-str(~ask(SU, 'splitdir', $in), ~$out) };
law 'Unix splitpath', rows-of('file' => ('', '', 'file'), '/d1/d2/d3/' => ('', '/d1/d2/d3/', ''), 'd1/d2/d3/' => ('', 'd1/d2/d3/', ''), '/d1/d2/d3/.' => ('', '/d1/d2/d3/.', ''),
    '/d1/d2/d3/..' => ('', '/d1/d2/d3/..', ''), '/d1/d2/d3/.file' => ('', '/d1/d2/d3/', '.file'), 'd1/d2/d3/file' => ('', 'd1/d2/d3/', 'file'), '/../../d1/' => ('', '/../../d1/', ''),
    '/././d1/' => ('', '/././d1/', '')),
    -> $in, $out { alike(SU.splitpath($in).List, $out.List) };
law 'Unix split', rows-of('/' => ('', '/', '/'), '.' => ('', '.', '.'), 'file' => ('', '.', 'file'), 'dir/' => ('', '.', 'dir'), '/dir/' => ('', '/', 'dir'), '/d1/d2/d3/' => ('',
    '/d1/d2', 'd3'), 'd1/d2/d3/' => ('', 'd1/d2', 'd3'), '/d1/d2/d3/.' => ('', '/d1/d2/d3', '.'), '/d1/d2/d3/..' => ('', '/d1/d2/d3', '..'), '/d1/d2/d3/.file' => ('', '/d1/d2/d3',
    '.file'), 'd1/d2/d3/file' => ('', 'd1/d2/d3', 'file'), '/../../d1/' => ('', '/../..', 'd1'), '/././d1/' => ('', '/./.', 'd1')),
    -> $in, $out { alike(SU.split($in).hash<volume dirname basename>, $out.List) };
law 'Unix join', rows-of($('','.','.'), '.', $('','/','/'), '/', $('','.','file'), 'file', $('','','file'), 'file', $('','dir','.'), 'dir/.', $('','/d1/d2/d3/',''), '/d1/d2/d3/',
    $('','d1/d2/d3/',''), 'd1/d2/d3/', $('','/d1/d2/d3/.',''), '/d1/d2/d3/.', $('','/d1/d2/d3/..',''), '/d1/d2/d3/..', $('','/d1/d2/d3/','.file'), '/d1/d2/d3/.file',
    $('','d1/d2/d3/','file'), 'd1/d2/d3/file', $('','/../../d1/',''), '/../../d1/', $('','/././d1/',''), '/././d1/', $('d1','d2/d3/',''), 'd2/d3/', $('d1','d2','d3/'), 'd2/d3/'),
    -> $in, $out { same-str(~ask(SU, 'join', $in), ~$out) };

# ---- Win32 ----

law 'Win32 canonpath', rows-of('', '', 'a:', 'A:', 'A:f', 'A:f', 'A:/', 'A:\\', 'a\\..\\..\\b\\c','a\\..\\..\\b\\c', '//a\\b//c', '\\\\a\\b\\c', '/a/..../c', '\\a\\....\\c',
    '//a/b\\c', '\\\\a\\b\\c', '////', '\\', '//', '\\', '/.', '\\', '//a/b/../../c', '\\\\a\\b\\c', '\\../temp\\', '\\temp', '\\../', '\\', '\\..\\', '\\', '/../', '\\', '/..\\',
    '\\', 'd1/../foo', 'd1\\..\\foo'),
    -> $in, $out { same-str(~ask(SW, 'canonpath', $in), ~$out) };
law 'Win32 canonpath(:parent)', rows-of("foo\\bar\\..", "foo", "foo/bar/baz/../..", "foo", "/foo/..", "\\", "foo/..", '.', "foo/../bar/../baz", "baz", "foo/../../bar", "..\\bar",
    "foo/bar/baz/../..", "foo", "../../..", "..\\..\\..", "\\..\\..\\..", "\\", "/foo/../..", "\\", "C:\\..\\foo", "C:\\foo", "C:..", "C:..", "\\\\server\\share\\..",
    "\\\\server\\share", "0", "0", "/..//..usr/bin/../foo/.///ef", "\\..usr\\foo\\ef"),
    -> $in, $out { same-str(SW.canonpath($in, :parent), $out) };
law 'Win32 catdir', rows-of(('/').item, '\\', ('/', '../').item, '\\', ('/', '..\\').item, '\\', ('\\', '../').item, '\\', ('\\', '..\\').item, '\\', ('//d1','d2').item, '\\\\d1\\d2',
    ('\\d1\\','d2').item, '\\d1\\d2', ('\\d1','d2').item, '\\d1\\d2', ('\\d1','\\d2').item, '\\d1\\d2', ('\\d1','\\d2\\').item, '\\d1\\d2', ('','/d1','d2').item, '\\d1\\d2',
    ('','','/d1','d2').item, '\\d1\\d2', ('','//d1','d2').item, '\\d1\\d2', ('','','//d1','d2').item, '\\d1\\d2', ('','d1','','d2','').item, '\\d1\\d2', ('','d1','d2','d3','').item,
    '\\d1\\d2\\d3', ('d1','d2','d3','').item, 'd1\\d2\\d3', ('','d1','d2','d3').item, '\\d1\\d2\\d3', ('d1','d2','d3').item, 'd1\\d2\\d3', ('A:/d1','d2','d3').item, 'A:\\d1\\d2\\d3',
    ('A:/d1','d2','d3','').item, 'A:\\d1\\d2\\d3', ('A:/d1','B:/d2','d3','').item, 'A:\\d1\\B:\\d2\\d3', ('A:/').item, 'A:\\', ('\\', 'foo').item, '\\foo', ('','','..').item, '\\',
    ('A:', 'foo').item, 'A:foo'),
    -> $in, $out { same-str(~ask(SW, 'catdir', $in), ~$out) };
law 'Win32 catfile', rows-of(('a','b','c').item, 'a\\b\\c', ('a','b','.\\c').item, 'a\\b\\c' , ('.\\a','b','c').item, 'a\\b\\c' , ('c').item, 'c', ('.\\c').item, 'c',
    ('a/..','../b').item, 'a\\..\\..\\b', ('A:', 'foo').item, 'A:foo'),
    -> $in, $out { same-str(~ask(SW, 'catfile', $in), ~$out) };
law 'Win32 catpath', rows-of(('','','file').item, 'file', ('','\\d1/d2\\d3/','').item, '\\d1/d2\\d3/', ('','d1/d2\\d3/','').item, 'd1/d2\\d3/', ('','\\d1/d2\\d3/.','').item,
    '\\d1/d2\\d3/.', ('','\\d1/d2\\d3/..','').item, '\\d1/d2\\d3/..', ('','\\d1/d2\\d3/','.file').item, '\\d1/d2\\d3/.file', ('','\\d1/d2\\d3/','file').item, '\\d1/d2\\d3/file',
    ('','d1/d2\\d3/','file').item, 'd1/d2\\d3/file', ('C:','\\d1/d2\\d3/','').item, 'C:\\d1/d2\\d3/', ('C:','d1/d2\\d3/','').item, 'C:d1/d2\\d3/', ('C:','\\d1/d2\\d3/','file').item,
    'C:\\d1/d2\\d3/file', ('C:','d1/d2\\d3/','file').item, 'C:d1/d2\\d3/file', ('C:','\\../d2\\d3/','file').item, 'C:\\../d2\\d3/file', ('C:','../d2\\d3/','file').item,
    'C:../d2\\d3/file', ('','\\../..\\d1/','').item, '\\../..\\d1/', ('','\\./.\\d1/','').item, '\\./.\\d1/', ('C:','foo','bar').item, 'C:foo\\bar',
    ('\\\\node\\share','\\d1/d2\\d3/','').item, '\\\\node\\share\\d1/d2\\d3/', ('\\\\node\\share','\\d1/d2\\d3/','file').item, '\\\\node\\share\\d1/d2\\d3/file',
    ('\\\\node\\share','\\d1/d2\\','file').item, '\\\\node\\share\\d1/d2\\file'),
    -> $in, $out { same-str(~ask(SW, 'catpath', $in), ~$out) };
law 'Win32 abs2rel', rows-of(('/t1/t2/t3','/t1/t2/t3').item, '.', ('/t1/t2/t4','/t1/t2/t3').item, '..\\t4', ('/t1/t2','/t1/t2/t3').item, '..', ('/t1/t2/t3/t4','/t1/t2/t3').item, 't4',
    ('/t4/t5/t6','/t1/t2/t3').item, '..\\..\\..\\t4\\t5\\t6', ('/','/t1/t2/t3').item, '..\\..\\..', ('///','/t1/t2/t3').item, '..\\..\\..', ('/.','/t1/t2/t3').item, '..\\..\\..',
    ('/./','/t1/t2/t3').item, '..\\..\\..', ('\\\\a/t1/t2/t4','/t2/t3').item, '\\\\a\\t1\\t2\\t4', ('//a/t1/t2/t4','/t2/t3').item, '\\\\a\\t1\\t2\\t4',
    ('A:/t1/t2/t3','A:/t1/t2/t3').item, '.', ('A:/t1/t2/t3/t4','A:/t1/t2/t3').item, 't4', ('A:/t1/t2/t3','A:/t1/t2/t3/t4').item, '..', ('A:/t1/t2/t3','B:/t1/t2/t3').item,
    'A:\\t1\\t2\\t3', ('A:/t1/t2/t3/t4','B:/t1/t2/t3').item, 'A:\\t1\\t2\\t3\\t4', ('E:/foo/bar/baz').item, 'E:\\foo\\bar\\baz', ('C:\\Windows\\System32', 'C:\\').item,
    'Windows\System32', ('\\\\computer2\\share3\\foo.txt', '\\\\computer2\\share3').item, 'foo.txt'),
    -> $in, $out { same-str(~ask(SW, 'abs2rel', $in), ~$out) };
law 'Win32 rel2abs', rows-of($('temp','C:/'), 'C:\\temp', $('temp','C:/a'), 'C:\\a\\temp', $('temp','C:/a/'), 'C:\\a\\temp', $('../','C:/'), 'C:\\', $('../','C:/a'), 'C:\\a\\..',
    $('\\foo','C:/a'), 'C:\\foo', $('temp','//prague_main/work/'), '\\\\prague_main\\work\\temp', $('../temp','//prague_main/work/'), '\\\\prague_main\\work\\temp',
    $('temp','//prague_main/work'), '\\\\prague_main\\work\\temp', $('../','//prague_main/work'), '\\\\prague_main\\work'),
    -> $in, $out { same-str(~ask(SW, 'rel2abs', $in), ~$out) };
law 'Win32 splitdir', rows-of('', '', '\\d1/d2\\d3/', ',d1,d2,d3,', 'd1/d2\\d3/', 'd1,d2,d3,', '\\d1/d2\\d3', ',d1,d2,d3', 'd1/d2\\d3', 'd1,d2,d3'),
    -> $in, $out { same-str(SW.splitdir($in).join(','), $out) };
law 'Win32 splitpath', rows-of('file', ',,file', '\\d1/d2\\d3/', ',\\d1/d2\\d3/,', 'd1/d2\\d3/', ',d1/d2\\d3/,', '\\d1/d2\\d3/.', ',\\d1/d2\\d3/.,', '\\d1/d2\\d3/..',
    ',\\d1/d2\\d3/..,', '\\d1/d2\\d3/.file', ',\\d1/d2\\d3/,.file', '\\d1/d2\\d3/file', ',\\d1/d2\\d3/,file', 'd1/d2\\d3/file', ',d1/d2\\d3/,file', 'C:\\d1/d2\\d3/',
    'C:,\\d1/d2\\d3/,', 'C:d1/d2\\d3/', 'C:,d1/d2\\d3/,', 'C:\\d1/d2\\d3/file', 'C:,\\d1/d2\\d3/,file', 'C:d1/d2\\d3/file', 'C:,d1/d2\\d3/,file', 'C:\\../d2\\d3/file',
    'C:,\\../d2\\d3/,file', 'C:../d2\\d3/file', 'C:,../d2\\d3/,file', '\\../..\\d1/', ',\\../..\\d1/,', '\\./.\\d1/', ',\\./.\\d1/,', '\\\\node\\share\\d1/d2\\d3/',
    '\\\\node\\share,\\d1/d2\\d3/,', '\\\\node\\share\\d1/d2\\d3/file', '\\\\node\\share,\\d1/d2\\d3/,file', '\\\\node\\share\\d1/d2\\file', '\\\\node\\share,\\d1/d2\\,file',
    \('file', :nofile), ',file,', \('\\d1/d2\\d3/', :nofile), ',\\d1/d2\\d3/,', \('d1/d2\\d3/', :nofile), ',d1/d2\\d3/,', \('\\\\node\\share\\d1/d2\\d3/', :nofile),
    '\\\\node\\share,\\d1/d2\\d3/,'),
    -> $in, $out { same-str(ask(SW, 'splitpath', $in).join(','), $out) };
law 'Win32 split', rows-of('\\', ',\\,\\', '.', ',.,.', 'file', ',.,file', '\\d1/d2\\d3/', ',\\d1/d2,d3', 'd1/d2\\d3/', ',d1/d2,d3', '\\d1/d2\\d3/.', ',\\d1/d2\\d3,.',
    '\\d1/d2\\d3/..', ',\\d1/d2\\d3,..', '\\d1/d2\\d3/.file', ',\\d1/d2\\d3,.file', '\\d1/d2\\d3/file', ',\\d1/d2\\d3,file', 'd1/d2\\d3/file', ',d1/d2\\d3,file', 'C:\\d1/d2\\d3/',
    'C:,\\d1/d2,d3', 'C:d1/d2\\d3/', 'C:,d1/d2,d3', 'C:\\d1/d2\\d3/file', 'C:,\\d1/d2\\d3,file', 'C:d1/d2\\d3/file', 'C:,d1/d2\\d3,file', 'C:\\../d2\\d3/file', 'C:,\\../d2\\d3,file',
    'C:../d2\\d3/file', 'C:,../d2\\d3,file', '\\../..\\d1/', ',\\../..,d1', '\\./.\\d1/', ',\\./.,d1', '//unc/share', '//unc/share,\\,\\', '\\\\node\\share\\d1/d2\\d3/',
    '\\\\node\\share,\\d1/d2,d3', '\\\\node\\share\\d1/d2\\d3/file', '\\\\node\\share,\\d1/d2\\d3,file', '\\\\node\\share\\d1/d2\\file', '\\\\node\\share,\\d1/d2,file'),
    -> $in, $out { same-str(SW.split($in).hash<volume dirname basename>.join(','), $out) };
law 'Win32 join', rows-of(('','\\','\\').item, '\\', ('','/','\\').item, '/', ('','\\','/').item, '\\', ('','.','.').item, '.', ('','','file').item, 'file', ('','.','file').item,
    'file', ('','\\d1/d2\\d3/','').item, '\\d1/d2\\d3/', ('','d1/d2\\d3/','').item, 'd1/d2\\d3/', ('','\\d1/d2\\d3/.','').item, '\\d1/d2\\d3/.', ('','\\d1/d2\\d3/..','').item,
    '\\d1/d2\\d3/..', ('','\\d1/d2\\d3/','.file').item, '\\d1/d2\\d3/.file', ('','\\d1/d2\\d3/','file').item, '\\d1/d2\\d3/file', ('','d1/d2\\d3/','file').item, 'd1/d2\\d3/file',
    ('C:','\\d1/d2\\d3/','').item, 'C:\\d1/d2\\d3/', ('C:','d1/d2\\d3/','').item, 'C:d1/d2\\d3/', ('C:','\\d1/d2\\d3/','file').item, 'C:\\d1/d2\\d3/file',
    ('C:','d1/d2\\d3/','file').item, 'C:d1/d2\\d3/file', ('C:','\\../d2\\d3/','file').item, 'C:\\../d2\\d3/file', ('C:','../d2\\d3/','file').item, 'C:../d2\\d3/file',
    ('','\\../..\\d1/','').item, '\\../..\\d1/', ('','\\./.\\d1/','').item, '\\./.\\d1/', ('C:','foo','bar').item, 'C:foo\\bar', ('\\\\server\\share', '\\', '\\').item,
    '\\\\server\\share', ('\\\\node\\share','\\d1/d2\\d3/','').item, '\\\\node\\share\\d1/d2\\d3/', ('\\\\node\\share','\\d1/d2\\d3/','file').item, '\\\\node\\share\\d1/d2\\d3/file',
    ('\\\\node\\share','\\d1/d2\\','file').item, '\\\\node\\share\\d1/d2\\file'),
    -> $in, $out { same-str(~ask(SW, 'join', $in), ~$out) };

# ---- Cygwin ----

law 'Cygwin canonpath', rows-of('///../../..//./././a//b/.././c/././', '/a/b/../c', '', '', 'a/../../b/c', 'a/../../b/c', '/.', '/', '/./', '/', '/a/./', '/a', '/a/.', '/a',
    '/../../', '/', '/../..', '/', 'a:\\b\\c', 'a:/b/c', 'c:a\\.\\b', 'c:a/b'),
    -> $in, $out { same-str(~ask(SC, 'canonpath', $in), ~$out) };
law 'Cygwin canonpath(:parent)', rows-of("foo/bar/.." => "foo", "foo/bar/baz/../.." => "foo", "/foo/.." => "/", "foo/.." => '.', "foo/../bar/../baz" => "baz",
    "foo/../../bar" => "../bar", "../../.." => "../../..", "/../../.." => "/", "/foo/../.." => "/", "0" => "0", '' => '', "//../..usr/bin/../foo/.///ef" => "//../..usr/foo/ef",
    '///../../..//./././a//b/.././c/././' => '/a/c'),
    -> $in, $out { same-str(SC.canonpath($in, :parent), $out) };
law 'Cygwin catdir', rows-of($( ), '', $('/'), '/', $('','d1','d2','d3',''), '/d1/d2/d3', $('d1','d2','d3',''), 'd1/d2/d3', $('','d1','d2','d3'), '/d1/d2/d3', $('d1','d2','d3'),
    'd1/d2/d3', $('/','d2/d3'), '/d2/d3', $('/','/d1/d2'), '/d1/d2', $('//notreally','/UNC'), '/notreally/UNC'),
    -> $in, $out { same-str(~ask(SC, 'catdir', $in), ~$out) };
law 'Cygwin catfile', rows-of($('a','b','c'), 'a/b/c', $('a','b','./c'), 'a/b/c', $('./a','b','c'), 'a/b/c', $('c'), 'c', $('./c'), 'c'),
    -> $in, $out { same-str(~ask(SC, 'catfile', $in), ~$out) };
law 'Cygwin catpath', rows-of($('','','file'), 'file', $('','/d1/d2/d3/',''), '/d1/d2/d3/', $('','d1/d2/d3/',''), 'd1/d2/d3/', $('','/d1/d2/d3/.',''), '/d1/d2/d3/.',
    $('','/d1/d2/d3/..',''), '/d1/d2/d3/..', $('','/d1/d2/d3/','.file'), '/d1/d2/d3/.file', $('','d1/d2/d3/','file'), 'd1/d2/d3/file', $('','/../../d1/',''), '/../../d1/',
    $('','/././d1/',''), '/././d1/', $('d:','d2/d3/',''), 'd:d2/d3/', $('d:/','d2','d3/'), 'd:/d2/d3/'),
    -> $in, $out { same-str(~ask(SC, 'catpath', $in), ~$out) };
law 'Cygwin abs2rel', rows-of($('/t1/t2/t3','/t1/t2/t3'), '.', $('/t1/t2/t4','/t1/t2/t3'), '../t4', $('/t1/t2','/t1/t2/t3'), '..', $('/t1/t2/t3/t4','/t1/t2/t3'), 't4',
    $('/t4/t5/t6','/t1/t2/t3'), '../../../t4/t5/t6', $('/','/t1/t2/t3'), '../../..', $('///','/t1/t2/t3'), '../../..', $('/.','/t1/t2/t3'), '../../..', $('/./','/t1/t2/t3'),
    '../../..', $('/t1/t2/t3', '/'), 't1/t2/t3', $('/t1/t2/t3', '/t1'), 't2/t3', $('t1/t2/t3', 't1'), 't2/t3', $('t1/t2/t3', 't4'), '../t1/t2/t3'),
    -> $in, $out { same-str(~ask(SC, 'abs2rel', $in), ~$out) };
law 'Cygwin rel2abs', rows-of($('t4','/t1/t2/t3'), '/t1/t2/t3/t4', $('t4/t5','/t1/t2/t3'), '/t1/t2/t3/t4/t5', $('.','/t1/t2/t3'), '/t1/t2/t3', $('..','/t1/t2/t3'), '/t1/t2/t3/..',
    $('../t4','/t1/t2/t3'), '/t1/t2/t3/../t4', $('/t1','/t1/t2/t3'), '/t1', $('//t1/t2/t3','/foo'), '//t1/t2/t3'),
    -> $in, $out { same-str(~ask(SC, 'rel2abs', $in), ~$out) };
law 'Cygwin splitdir', rows-of('', '', '/d1/d2/d3/', ',d1,d2,d3,', 'd1/d2/d3/', 'd1,d2,d3,', '/d1/d2/d3', ',d1,d2,d3', 'd1/d2/d3', 'd1,d2,d3'),
    -> $in, $out { same-str(SC.splitdir($in).join(','), $out) };
law 'Cygwin splitpath', rows-of('file', ',,file', '/d1/d2/d3/', ',/d1/d2/d3/,', 'd1/d2/d3/', ',d1/d2/d3/,', '/d1/d2/d3/.', ',/d1/d2/d3/.,', '/d1/d2/d3/..', ',/d1/d2/d3/..,',
    '/d1/d2/d3/.file', ',/d1/d2/d3/,.file', 'd1/d2/d3/file', ',d1/d2/d3/,file', '/../../d1/', ',/../../d1/,', '/././d1/', ',/././d1/,'),
    -> $in, $out { same-str(ask(SC, 'splitpath', $in).join(','), $out) };
law 'Cygwin split', rows-of('/', ',/,/', '.', ',.,.', 'file', ',.,file', '/dir', ',/,dir', '/d1/d2/d3/', ',/d1/d2,d3', 'd1/d2/d3/', ',d1/d2,d3', '/d1/d2/d3/.', ',/d1/d2/d3,.',
    '/d1/d2/d3/..', ',/d1/d2/d3,..', '/d1/d2/d3/.file', ',/d1/d2/d3,.file', 'd1/d2/d3/file', ',d1/d2/d3,file', '/../../d1/', ',/../..,d1', '/././d1/', ',/./.,d1', 'c:/d1\\d2\\',
    'c:,/d1,d2', '//unc/share', '//unc/share,/,/'),
    -> $in, $out { same-str(SC.split($in).hash<volume dirname basename>.join(','), $out) };
law 'Cygwin join', rows-of($('','','file'), 'file', $('','/d1/d2/d3/',''), '/d1/d2/d3/', $('','d1/d2/d3/',''), 'd1/d2/d3/', $('','/d1/d2/d3/.',''), '/d1/d2/d3/.',
    $('','/d1/d2/d3/..',''), '/d1/d2/d3/..', $('','/d1/d2/d3/','.file'), '/d1/d2/d3/.file', $('','d1/d2/d3/','file'), 'd1/d2/d3/file', $('','/../../d1/',''), '/../../d1/',
    $('','/././d1/',''), '/././d1/', $('d:','d2/d3/',''), 'd:d2/d3/', $('d:/','d2','d3/'), 'd:/d2/d3/'),
    -> $in, $out { same-str(~ask(SC, 'join', $in), ~$out) };

# ---- QNX ----

law 'QNX canonpath', rows-of('a/b/c' => 'a/b/c', '//a//b//' => '//a/b', 'a/../../b/c' => 'a/../../b/c', '/.' => '/', '/./' => '/', '/a/./' => '/a', '/a/.' => '/a', '/../../' => '/',
    '/../..' => '/', '/..' => '/', 'a\\\\b' => 'a\\\\b', '' => '', '0' => '0', '///../../..//./././a//b/.././c/././' => '/a/b/../c'),
    -> $in, $out { same-str(~ask(SQ, 'canonpath', $in), ~$out) };
law 'QNX canonpath(:parent)', rows-of("foo/bar/.." => "foo", "foo/bar/baz/../.." => "foo", "/foo/.." => "/", "foo/.." => '.', "foo/../bar/../baz" => "baz",
    "foo/../../bar" => "../bar", "../../.." => "../../..", "/../../.." => "/", "/foo/../.." => "/", "0" => "0", '' => '', "//../..usr/bin/../foo/.///ef" => "//../..usr/foo/ef",
    '///../../..//./././a//b/.././c/././' => '/a/c'),
    -> $in, $out { same-str(SQ.canonpath($in, :parent), $out) };

# ---- the few words of every system, and what is absolute ----

law 'curdir, updir, rootdir, devnull', ((SU, '.', '..', '/', '/dev/null'), (SW, '.', '..', '\\', 'nul'), (SC, '.', '..', '/', '/dev/null')), -> $s, $cur, $up, $root, $null { ('curdir' => same-str($s.curdir, $cur), 'updir' => same-str($s.updir, $up), 'rootdir' => same-str($s.rootdir, $root), 'devnull' => same-str($s.devnull, $null)) };
law 'absolute or not', (|('/abcd/ef', '/', "/\x[308]").map({ (SU, $_, True) }), |('abcd/ef', '..').map({ (SU, $_, False) }), |('/', '\\', 'C:\\', 'C:\\foo/bar', '\\\\server\\share', "/\x[308]").map({ (SW, $_, True) }), |('foo/bar', '.', 'C:', 'C:dir\\file.txt').map({ (SW, $_, False) }), (SC, "/\x[308]", True), (SQ, "/\x[308]", True)),
    -> $s, $p, $want { $s.is-absolute($p) === $want };
law 'canonpath(:parent) of what is not defined is the empty string', (SU, SW, SQ), -> $s { same-str((quietly $s.canonpath(Any, :parent)), '') };
law 'curupdir', (('.', False), ('..', False), ('.git', True), ('file', True)), -> $n, $want { SU.curupdir.ACCEPTS($n) === $want };
my @base = '' => '', '.' => '.', '/' => '', 'foo/' => '', '/.' => '.', 'foo/.' => '.', 'foo/..' => '..', 'foo/...' => '...', 'bar/♥foo' => '♥foo', '♥foo' => '♥foo', '♥foo/..' => '..';
law 'basename of a string', (|@base.map({ (SU, .key, .value) }), (SU, ｢y/\z｣, ｢\z｣), |@base.map({ (SW, .key, .value) }), (SW, ｢y/\z｣, 'z'), (SW, '//server/share', 'share'), (SW, '//server/share/', '')), -> $s, $p, $want { alike($s.basename($p), $want) };
law 'extension of a string', ('' => '', '.' => '', '/.' => '', 'foo.bar/ber' => 'bar/ber', '.tar' => 'tar', 'foo.tar' => 'tar', 'foo.tar.gz' => 'gz', '.tar.gz' => 'gz', 'I ♥ Raku' => '', 'I ♥ Raku.♥' => '♥').map({ (.key, .value) }).List, -> $p, $want { alike(SU.extension($p), $want) };
law 'the directories of PATH', (('/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games:', </usr/local/sbin /usr/local/bin /usr/sbin /usr/bin /sbin /bin /usr/games .>), ('', ())), -> $path, @want { temp %*ENV<PATH> = $path; SU.path eqv @want.List.Seq };
law 'here: $*SPEC is that of Unix, its curdir is $*CWD, its tmpdir a directory to write to', [1], -> $ { $*DISTRO.is-win || ($*SPEC ~~ SU && same-str($*SPEC.rel2abs($*SPEC.curdir), ~$*CWD) && $*SPEC.tmpdir ~~ IO::Path && $*SPEC.tmpdir.d && $*SPEC.tmpdir.w) };
law 'a mark on a slash makes one slash of a Win32 path, not a part of the name', ("/\x[308]", "\\\x[308]"), -> $basename { my $abs := IO::Path::Win32.new(:volume<C:>, :$basename).absolute; equal($abs.ords.grep(｢\/｣.ords.any).elems, 1) };

# ---- paths as objects: the paths of the three io-path files ----

my (\PU, \PW, \PC, \PQ) = IO::Path::Unix, IO::Path::Win32, IO::Path::Cygwin, IO::Path::QNX;
law 'volume, dirname, basename, and the string itself', ((PU, '/foo/bar', '', '/foo', 'bar'), (PU, 'foo//bar//', '', 'foo', 'bar'), (PW, '\\foo\\bar', '', '\\foo', 'bar'), (PW, 'C:foo//bar//', 'C:', 'foo', 'bar'), (PW, '\\\\server\\share\\', '\\\\server\\share', '\\', '\\'), (PW, '//server/share/a', '//server/share', '/', 'a'),
        (PC, '/foo/bar', '', '/foo', 'bar'), (PC, 'C:foo\\\\bar\\', 'C:', 'foo', 'bar'), (PC, '\\\\server\\share\\', '//server/share', '/', '/'), (PC, '//server/share/a', '//server/share', '/', 'a')), -> \T, $s, $v, $d, $b { my $p = T.new($s);
    ('isa' => $p ~~ IO::Path, 'volume' => same-str($p.volume, $v), 'dirname' => same-str($p.dirname, $d), 'basename' => same-str($p.basename, $b), 'Str' => same-str($p.Str, $s), 'path' => $p.path ~~ Str && same-str($p.path, $s), 'raku' => ($p.raku.EVAL) eqv $p) };
law 'the parent', (|('foo/bar', 'foo', 'foo', '.', '.', '..', '..', '../..', '/foo', '/', '/', '/', '../foo', '..', 'foo/..', 'foo', '/foo/bar', '/foo', '/foo/..', '/foo', '/foo/../bar', '/foo/..').map(-> $a, $b { |((PU, $a, $b), (PC, $a, $b)) }), (PC, '\\', '/'),
        |('foo/bar', 'foo', 'foo', '.', '.', '..', '..', '..\\..', '\\foo', '\\', '\\', '\\', '..\\foo', '..', 'foo\\..', 'foo', 'A:\\foo\\bar', 'A:\\foo', 'A:\\foo', 'A:\\', 'A:\\foo\\..', 'A:\\foo', 'A:\\foo\\..\\bar', 'A:\\foo\\..').map(-> $a, $b { (PW, $a, $b) })), -> \T, $s, $want { my $p = T.new($s).parent; $p ~~ T && same-str($p.Str, $want) };
law 'child, succ and pred', ((PU, '/', '/foo', 'foo/'), (PC, '/', '/foo', 'foo/'), (PW, '\\', '\\foo', 'foo\\')), -> \T, $root, $child, $dir { my $f = T.new("{$dir}file01.txt");
    ('root' => same-str(T.new($root).child('foo').Str, $child), 'here' => same-str(T.new('.').child('foo').Str, 'foo'), 'succ' => same-str($f.succ.Str, "{$dir}file02.txt"), 'twice' => same-str($f.succ.succ.Str, "{$dir}file03.txt"), 'pred' => same-str($f.pred.Str, "{$dir}file00.txt"),
     'only the basename' => same-str(T.new("{$dir}()").succ.Str, "{$dir}()") && same-str((try T.new("{$dir}()").pred.Str) // "{$dir}()", "{$dir}()"), 'a minus' => T.new('-a').absolute.ends-with('-a')) };
law 'cleanup', ((PU, '/', '/'), (PU, '/usr/////local/./bin/././perl/', '/usr/local/bin/perl'), (PW, '/usr/////local/./bin/././perl/', '\\usr\\local\\bin\\perl'), (PC, '/usr/////local/./bin/.\\./perl/', '/usr/local/bin/perl')), -> \T, $s, $want { same-str(T.new($s).cleanup.Str, $want) };
law 'no path, and the empty one, are refused', (PU, PW, PC), -> \T { throws-a({ T.new }) && throws-a({ T.new('') }) };
law 'which of them are absolute', (|(PU, PC).map({ |(($_, 'foo/bar', False), ($_, '/foo/bar', True)) }), |('foo\\bar', False, '\\foo\\bar', True, '\\\\server\\share\\', True, '//server/share/a', True, '/foo', True, 'A:\\', True, 'A:b', False).map(-> $a, $b { (PW, $a, $b) }), |('\\\\server\\share\\', True, '//server/share/a', True, '\\foo', True, 'A:\\', True, 'A:b', False).map(-> $a, $b { (PC, $a, $b) })),
    -> \T, $s, $want { my $p = T.new($s); $p.is-absolute === $want && $p.is-relative === !$want };
law 'absolute and relative under the directory and the system of the moment', ((SU, PU, '/zip/loc', '/', '/'), (SW, PW, 'C:\\zip\\loc', '\\', '\\'), (SC, PC, '\\zip\\loc', '/', '/')), -> $spec, \T, $cwd, $x, $sep { my $*SPEC = $spec; my $there = T.new($cwd, :CWD($cwd)); my $*CWD = $there; my $rel = T.new("foo{$x}bar"); my $abs = T.new("{$x}foo{$x}bar");
    ('absolute' => same-str($rel.absolute, $spec.canonpath("$*CWD/foo/bar")), 'of a base' => same-str($rel.absolute("{$x}usr"), "{$x}usr{$x}foo{$x}bar"), 'relative' => same-str(T.new("{$x}usr{$x}bin").relative('/usr'), 'bin'), 'and back' => same-str($rel.absolute.IO.relative, "foo{$x}bar"), 'and back from a base' => same-str($rel.absolute('/foo').IO.relative("{$x}foo"), "foo{$x}bar")) };
my @steps = gather for 'bar', '../bar', '../../bar', '.', '..' { take ('/foo/', $_, "/foo/$_"); take ('foo/', $_, "foo/$_") };
sub same-path($a, $b) { $a.WHAT === $b.WHAT && same-str($a.cleanup.absolute, $b.cleanup.absolute) }
law 'add to a path that ends in a slash, in every system', (PU, PW, PC, PQ).map(-> \T { |@steps.map({ (T, |$_) }) }).List, -> \T, $orig, $with, $res { same-path(T.new($orig).add($with), T.new($res)) };
law 'sibling, in every system', (PU, PW, PC, PQ).map(-> \T { |('foo' => 'bar', '/foo' => '/bar', '../foo' => '../bar', 'C:/foo' => 'C:/bar', 'C:/foo/../meow' => 'C:/foo/../bar', '/' => '/bar', './' => 'bar', '/foo/' => '/bar', '/foo/.' => '/foo/bar').map({ (T, .key, .value) }) }).List, -> \T, $s, $want { same-path(T.new($s).sibling('bar'), T.new($want)) };
law 'sibling of the root of a drive', ('C:/',), -> $s { same-path(PW.new($s).sibling('bar'), PW.new('C:/bar')) };
law 'what a path accepts, as a path, a string or a number', (('foo', 'foo'.IO.absolute, True), ('/foo', '/../foo', True), ('////foo', '////.././/foo', True), (4, 4, True), ('a', 'b', False), ('/a', '/b', False), (4, 5, False), ('non-existent-blarg/../foo', 'foo', False)), -> $a, $b, $want {
    so ($a, [$a]).map(-> $x { ($b, $b.IO, [$b]).map(-> $y { ($y ~~ $x.IO) === $want && $x.IO.ACCEPTS($y) === $want }).all }).all };
law 'the path of an IO::Handle, and "-", gist as paths', ('-', 'foo', 'I ♥ Raku'), -> $s { same-str(IO::Handle.new(:path($s)).path.gist, "\"$s\".IO") && same-str($s.IO.gist, "\"$s\".IO") };
law '.raku of odd names, and of the path of another system, gives the path back', (|("/\x[308]foo|ba\"'r", "/foo|\\bar", "/foo\tbar").map(*.IO), PW.new('.', :CWD<foo>), |(IO::Path, PU, PW, PC, PQ).map(-> \T { |(T.new('/foo', :CWD<bar>), do { my $p = T.new('/foo', :CWD<bar>); $p.is-absolute; $p }) })).List, -> $p { my $q = $p.raku.EVAL; $q eqv $p && $q.WHAT === $p.WHAT && same-str($q.Str, $p.Str) && same-str(~$q.CWD, ~$p.CWD) };

# ---- extension: Roast's two names, every way to count parts, every joiner. A count says how many parts go; Nil, that nothing is there to go ----

my @parts = \() => 1, \(:1parts) => 1, \(:parts(1..1)) => 1, \(:parts(0..1)) => 1, \(:2parts) => 2, \(:parts(2..2)) => 2, \(:parts(0..2)) => 2, \(:3parts) => 3, \(:parts(3..3)) => 3, \(:parts(0..3)) => 3, \(:parts(0..9)) => 3, \(:parts(0..∞)) => 3, \(:parts(^∞)) => 3, \(:parts(1^..^3)) => 2, \(:parts(1^..*)) => 3, \(:parts(0..*)) => 3, \(:4parts) => -1, \(:parts(4..4)) => -1, \(:parts(3^..4)) => -1, \(:parts(2^..4)) => 3, \(:parts(0..4)) => 3, \(:0parts) => 0, \(:parts(0..0)) => 0;
my @all = <txt tar gz>;
law 'the extension read, by the number of parts', ('foo', '').map(-> $pre { |@parts.map({ ($pre, .key, .value) }) }).List, -> $pre, $args, $k { alike("$pre.txt.tar.gz".IO.extension(|$args), $k > 0 ?? @all.tail($k).join('.') !! '') };
my @joiners = Str, '_', "\c[BLACK HEART SUIT]\c[ROMAN NUMERAL TEN]", '';
law 'the extension put in place of as many parts, with every joiner', ('foo', '').map(-> $pre { |@parts.map(-> $p { |('', 'BAR').map(-> $new { |@joiners.map({ ($pre, $new, $p.key, $p.value, $_) }) }) }) }).List, -> $pre, $new, $args, $k, $joiner { my $p = "$pre.txt.tar.gz".IO; my $got = $joiner.defined ?? $p.extension($new, |$args, :$joiner) !! $p.extension($new, |$args);
    my $want = $k < 0 ?? "$pre.txt.tar.gz" !! ($pre, |@all.head(3 - $k)).join('.') ~ ($joiner // ($new eq '' ?? '' !! '.')) ~ $new; $got ~~ IO::Path && same-str($got.Str, $want || '.') };
law 'an extension for names of few parts and of many, of dots alone, and for counts too big', (|('foo', 'foo.doc', 'foo.txt', 'foo.doc', 'foo.tar.gz', 'foo.doc', 'foo.txt.tar.gz', 'foo.doc', 'foo.txt.tar.gz.ace', 'foo.txt.doc', '.', '.doc', '.txt', '.doc', '.tar.gz', '.doc', '.txt.tar.gz', '.doc', '.txt.tar.gz.ace', '.txt.doc', '..', '.doc', '...', '.doc', '....', '..doc').map(-> $p, $w { ($p, \('doc', :parts(0..3)), $w.IO) }),
        ('a.b.c', \(:parts(2**64-1)), ''), ('a.b.c', \(:parts(2**65)), ''), ('a.b.c', \('doc', :parts(2**64-1)), 'a.b.c'.IO), ('a.b.c', \('doc', :parts(2**65)), 'a.b.c'.IO), ('a.', \(), ''), ('a.', \('doc'), 'a.doc'.IO)), -> $p, $args, $want { my $got = $p.IO.extension(|$args); $got.WHAT === $want.WHAT && same-str(~$got, ~$want) };

# ---- what the paths of io-path.t say of themselves ----

my @five = IO::Path, PU, PW, PC, PQ;
law 'the parts of a path, as a hash and by name', (|(@five X (('foo', '.', 'foo'), ('./foo', '.', 'foo'), ('bar/foo', 'bar', 'foo'), ('/bar/foo', '/bar', 'foo'))).map({ (.[0], .[1][0], '', .[1][1], (.[1][2],)) }), |@five.map({ ($_, '/', '', '/', ('/', '\\')) }), (PW, 'C:foo', 'C:', '.', ('foo',)), (PW, 'C:./foo', 'C:', '.', ('foo',)), (PW, 'C:bar/foo', 'C:', 'bar', ('foo',)), (PW, 'C:/bar/foo', 'C:', '/bar', ('foo',)), (PW, 'C:/', 'C:', '/', ('/', '\\'))),
    -> \T, $s, $v, $d, @b { my $p = T.new($s).parts; ('Associative' => $p ~~ Associative, 'volume' => same-str($p<volume>, $v), 'dirname' => same-str($p<dirname>.subst('\\', '/'), $d), 'basename' => $p<basename> eq @b.any, 'whole' => same-str(T.new($s).volume, $p<volume>) && same-str(T.new($s).dirname, $p<dirname>) && same-str(T.new($s).basename, $p<basename>)) };
law 'parent of a number is the parent taken as often, none is itself, and less than none dies', (PU, PW, PC, PQ).map(-> \T { |('foo/bar/ber.txt', '/foo/bar/ber.txt', '.', '../', 'C:/foo/bar/ber.txt', ｢\foo\bar\ber｣).map({ (T, $_) }) }).List, -> \T, $s { my $p = T.new($s); throws-a({ $p.parent(-1) }) && so((0 .. 6).map(-> $n { my $q = $p; $q = $q.parent for ^$n; $p.parent($n) eqv $q }).all) };
law 'a path from its parts, and one from a name and a directory', (('foo:\\bar\\ber', { IO::Path.new(:volume<foo:>, :dirname<bar>, :basename<ber>, :SPEC(IO::Spec::Win32)) }), ('foo:\\bar\\ber', { IO::Path.new(:volume<foo:>, :dirname<bar>, :basename<ber>, :SPEC(IO::Spec::Win32.new)) }), ('bar.txt', { IO::Path.new(:basename<bar.txt>) }), ('/foo/bar.txt', { IO::Path.new(:dirname</foo>, :basename<bar.txt>).cleanup })), -> $want, &make { my $p = make(); $p ~~ IO::Path && same-str($p.Str, $want) && alike($p.path, $want) };
law 'two strings make no path, and the failure does not say that only names are taken', (('foo', 'bar'), ('a', 'b')), -> $a, $b { my $e = exception-of({ IO::Path.new($a, $b) }); $e.defined && $e !~~ X::Constructor::Positional };
my class Meow is IO::Spec { }
my class Foos is IO::Spec { }
law 'SPEC is that of the moment, or the one given to new', ('.', 'a/b'), -> $s { temp $*SPEC = Meow; ('new' => IO::Path.new($s).SPEC === Meow, 'IO' => $s.IO.SPEC === Meow, 'given' => IO::Path.new($s, :SPEC(Foos)).SPEC === Foos, 'IO given' => $s.IO(:SPEC(Foos)).SPEC === Meow) };
law 'the paths of every kind are what .IO of them gives', @five, -> \T { my $p = T.new('foo'); T.IO === T && $p.IO === $p && $p ~~ T };

# A tree to go about in
my $tree = $*TMPDIR.resolve.add("rakulaws-s32-tables-$*PID"); $tree.add('level1c/level2b/level3a').mkdir; $tree.add('level1b/level2a').mkdir; $tree.add('level1a').mkdir;
END { if $tree { sub wipe($d) { for $d.dir { .d && !.l ?? wipe($_) !! .unlink }; $d.rmdir }; wipe($tree) } }
my $round = 'level1a/../level1b/level2a/../../level1c/level2b/../level2b/level3a';
law 'resolve cleans a path up, there or not; :completely wants all but its last part to be there', ((('level1a/../not-there', 'not-there', True), ($round, 'level1c/level2b/level3a', True), ('level1a/../not-there/foo', 'not-there/foo', False), ('level1a', 'level1a', True), ('no/such/../path', 'no/path', False)) X (False, True)).map({ (|.[0], .[1]) }).List, -> $s, $want, $whole, $completely { my \got = $completely ?? $tree.add($s).resolve(:completely) !! $tree.add($s).resolve;
    $completely && !$whole ?? (do { my $ok = got ~~ Failure && got.exception ~~ X::IO::Resolve; got.so if got ~~ Failure; $ok }) !! got ~~ IO::Path && same-str(got.absolute, $tree.add($want).absolute) };
law 'resolve goes through a link, and gives a path whose CWD is the root', ('level1a', 'level1c/level2b'), -> $s { my $l = $tree.add('link'); $tree.add($s).symlink($l); my $r = $l.resolve; my $in = $l.add('x').resolve; $l.unlink; same-str($r.Str, $tree.add($s).Str) && same-str($in.Str, $tree.add("$s/x").Str) && same-str($r.CWD, '/') };
law 'the CWD of a resolved path is the root of its system, with the volume where there is one', (PU, PQ, IO::Path, PW, PC), -> \T { my $p = T.new('foo'); my $want = (T === PU | PQ ?? '' !! $p.CWD.IO.volume) ~ $p.SPEC.dir-sep; same-str($p.resolve.CWD, $want) };
law 'the root resolves to itself, and a path made relative, absolute and resolved is itself', ('/foo/bar', '/', '/zip/no-such'), -> $s { my $*SPEC = SU; my $*CWD = PU.new('/zip/loc', :CWD</zip/loc>); same-str('/'.IO.resolve.Str, '/') && same-str(PU.new($s).relative.IO.absolute.IO.resolve.Str, $s) };
law 'the four times of a file that was there before are before now', ($*PROGRAM,), -> $f { so <created modified accessed changed>.map({ my $t = $f."$_"(); $t ~~ Instant && $t < now }).all };
law 'a long name cannot be opened, and the failure does not speak of bad UTF-8', (975, 3000), -> $n { my \h = ('a' x $n).IO.open; my $ok = h ~~ Failure && h.exception.message !~~ /:i 'Malformed UTF-8'/; h.so; $ok };
law 'what dir gives: IO::Paths, no . and no .., and each name once', ($tree, $tree.add('level1a'), '/'.IO), -> $d { my @d = $d.dir; my @n = @d.map(*.basename); so(@d.all ~~ IO::Path) && !@n.grep('.' | '..') && !@d.map(*.relative).grep('.' | '..') && equal(@n.unique.elems, +@n) && ($d !=== $tree || alike(@n.sort.List, <level1a level1b level1c>)) };

done-laws;
