" vim-dadbod adapter for SQLite3 Multiple Ciphers (encrypted SQLite) databases.
"
" URL format:
"   sqlite3mc:/path/to/file.db?cipher=chacha20&key=secret
"
" Supported parameters: cipher, legacy, kdf_iter, fast_kdf_iter, hmac_use,
" page_size and key (a hex key can be given as x'0123...').
"
" The shell is looked up on PATH: `sqlite3mc` (built from the autoconf
" sources on Linux/macOS) or `sqlite3mc_shell_x64` (the Windows release
" binary). Set g:db_adapter_sqlite3mc_exe to use a specific executable.

function! s:exe() abort
  if exists('g:db_adapter_sqlite3mc_exe')
    return expand(g:db_adapter_sqlite3mc_exe)
  endif
  for name in ['sqlite3mc', 'sqlite3mc_shell_x64', 'sqlite3mc_shell']
    if executable(name)
      return name
    endif
  endfor
  return 'sqlite3mc'
endfunction

function! s:pragmas(url) abort
  let params = get(db#url#parse(a:url), 'params', {})
  let args = []
  " Order matters: cipher/legacy must be set before key
  for name in ['cipher', 'legacy', 'kdf_iter', 'fast_kdf_iter', 'hmac_use', 'page_size']
    if has_key(params, name)
      call add(args, '-cmd')
      call add(args, 'PRAGMA ' . name . "='" . params[name] . "';")
    endif
  endfor
  if has_key(params, 'key')
    call add(args, '-cmd')
    " Use x'...' for hex keys; otherwise quoted string
    let k = params.key
    if k =~# "^x'[0-9A-Fa-f]\\+'$"
      call add(args, "PRAGMA key=" . k . ';')
    else
      call add(args, "PRAGMA key='" . k . "';")
    endif
  endif
  if empty(args)
    return args
  endif
  " Discard the PRAGMAs' own output (e.g. 'chacha20', 'ok'), which would
  " otherwise show up as table names and at the top of every result
  let null = has('win32') ? 'NUL' : '/dev/null'
  return ['-cmd', '.output ' . null] + args + ['-cmd', '.output']
endfunction

function! s:path(url) abort
  let path = db#url#file_path(a:url)
  if path =~# '^[\/]\=$'
    if !exists('s:session')
      let s:session = tempname() . '.sqlite3mc'
    endif
    let path = s:session
  endif
  return path
endfunction

function! db#adapter#sqlite3mc#command(url) abort
  return [s:exe()] + s:pragmas(a:url) + [s:path(a:url)]
endfunction

function! db#adapter#sqlite3mc#interactive(url) abort
  return db#adapter#sqlite3mc#command(a:url) + ['-column', '-header']
endfunction

function! db#adapter#sqlite3mc#tables(url) abort
  return split(join(db#systemlist(db#adapter#sqlite3mc#command(a:url) + ['-noheader', '.tables'])))
endfunction

function! db#adapter#sqlite3mc#canonicalize(url) abort
  return db#url#canonicalize_file(a:url)
endfunction

function! db#adapter#sqlite3mc#test_file(file) abort
  if getfsize(a:file) >= 100 && readfile(a:file, '', 1)[0] =~# '^SQLite format 3\n'
    return 1
  endif
endfunction

function! db#adapter#sqlite3mc#dbext(url) abort
  return {'dbname': s:path(a:url)}
endfunction

function! db#adapter#sqlite3mc#massage(input) abort
  return a:input . "\n;"
endfunction
