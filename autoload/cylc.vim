" Cylc auto-completion script.
"
" This was adapted from the VSCodeCylc "snippet" approach and uses the same
" JSON source for ease of maintenance.


" load snippets from the JSON file
let s:snippet_file = expand('<sfile>:p:h:h') . '/snippets/cylc.json'
let s:snippets = json_decode(join(readfile(s:snippet_file), "\n"))

" list of tokens (see syntax/cylc.vim) that we do NOT want to provide
" auto-completions for
let s:cylc_exclude_tokens = [
  \'cylcMultiString',
  \'cylcString',
  \'cylcComment',
  \'jinja2Block',
  \'jinja2Print',
  \'jinja2Comment'
  \]


" return the tokens of the text at the given line / column
function! s:get_tokens(line, col) abort
  return map(
    \ synstack(a:line, max([1, a:col])),
    \ 'synIDattr(v:val, "name")'
    \ )
endfunction


function! cylc#complete(findstart, base) abort
  if a:findstart
    " we are here
    let l:line = getline('.')
    let l:start = col('.') - 1

    " determine the syntax tokens of the code under the cursor
    let l:checkcol = min([
      \ max([1, l:start + 1]),
      \ max([1, strlen(l:line)])
      \ ])
    let b:tokens = s:get_tokens(line('.'), l:checkcol)

    " determine where the configuration that is being completed begins
    " (we start at the cursor position - l:start - and work backwards)
    while l:start > 0
      if l:line[l:start - 1] == ' '
        " prev character is a space
        if l:start > 1 && l:line[l:start - 2] =~ '\k'
          " jump over the space to the previous word
          let l:start -= 2
        else
          " there is no previous word - this is the start of the completion
          break
        endif
      elseif l:line[l:start - 1] =~ '\k'
        " we are within a word
        let l:start -= 1
      elseif l:line[l:start - 1] ==# '['
        " opening brackets of a parsec section
        let l:start -= 1
      else
        break
      endif
    endwhile

    " complete from this position onward
    return l:start
  endif

  " check if the code tokens overlap with the blacklisted ones
  if !empty(filter(copy(b:tokens), 'index(s:cylc_exclude_tokens, v:val) >= 0'))
    " don't attempt to provide completions here
    unlet! b:tokens
    return []
  endif
  unlet! b:tokens

  " Return candidates whose word begins with the text typed so far.
  let l:matches = []
  for l:snippet in values(s:snippets)
    " NOTE: The body in the snippets file may have "${...}" placeholders used
    " by the vscode extension which we don't want here.
    let l:body = substitute(get(l:snippet, 'body', ''), '\$.*', '', '')

    if stridx(l:body, a:base) == 0
      " see https://neovim.io/doc/user/insert/#complete-functions
      call add(l:matches, {
        \ 'word': l:body,
        \ 'menu': 'Cylc',
        \ 'info': get(l:snippet, 'description', ''),
        \ 'kind': 'm',
        \ })
    endif
  endfor
  return l:matches
endfunction
